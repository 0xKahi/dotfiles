local M = {}
local fs = 'com.superlogical.fs'

-- `set -C` refuses to overwrite an existing file
local create_script = [[
mkdir -p -- "$(dirname -- "$1")" || exit
case $1 in
  */) mkdir -- "$1" ;;
  *) set -C && : >"$1" ;;
esac
]]

local function browser_call(id, method, args)
  args = args or {}
  args.block_id = id
  return rex.block.call(fs, method, args)
end

--- Folder the file browser is showing, or nil when the block isn't a file browser.
local function get_dir(id)
  local reported = browser_call(id, 'pwd')
  return reported and reported.pwd and JoJo.utils.url_decode((reported.pwd:gsub('^file://[^/]*', '')))
end

--- Whether the block is a file browser without its filter or rename field open.
local function is_browsing(id)
  local screen = browser_call(id, 'format', { trim = true })
  local footer = screen and screen.content:match('([^\n]*)%s*$')
  return footer and not footer:match('^Filter:') and not footer:match('^Rename:')
end

-- Reload is asynchronous. The browser rejects filter while reading the folder.
local function reveal(id, dir, entry)
  if not entry or get_dir(id) ~= dir or not browser_call(id, 'reload') then
    return
  end
  local misses = 0
  for _ = 1, 40 do
    if get_dir(id) ~= dir then
      return
    end
    local ok, filtered = pcall(browser_call, id, 'filter', { text = entry })
    if ok and filtered then
      -- Filters match substrings, so check the exact name before clearing.
      browser_call(id, 'select_first')
      local previous, found
      for _ = 1, 40 do
        local selected = browser_call(id, 'selected')
        local item = selected and selected.items and selected.items[1]
        found = item and item.name == entry
        if found or not item or item.path == previous then
          break
        end
        previous = item.path
        browser_call(id, 'select_next')
      end
      browser_call(id, 'clear_filter')
      -- A stale list can accept a filter. Retry briefly, but don't wait on hidden files.
      misses = misses + 1
      if found or misses >= 3 then
        return
      end
    end
    rex.sleep(0.05)
  end
end

local function is_browser(id)
  local view = id and rex.session.view({})
  for _, window in ipairs((view and view.windows) or {}) do
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == id then
          return block.flavor == fs .. '.browser'
        end
      end
    end
  end
  return false
end

local function new_entry(ctx)
  -- Checked here too because the command palette can run this at any time
  local dir = is_browser(ctx.block_id) and is_browsing(ctx.block_id) and get_dir(ctx.block_id)
  if not dir then
    return
  end

  local title, name = 'New file or folder', nil
  while true do
    local reason, detail
    name, reason, detail = rex.ui.input({
      title = title,
      placeholder = 'end with / for a folder',
      value = name,
      confirm = 'Create',
    })
    if not name and reason ~= 'cancelled' then
      rex.log('warn', ('new_entry: %s %s'):format(reason, detail or ''))
    end
    name = name and JoJo.utils.trim(name)
    if not name or name == '' then
      return
    end

    -- Runs on the session's host, unlike rex.fs and rex.exec
    local result, err = rex.exec.session({ 'sh', '-c', create_script, 'sh', './' .. name }, { cwd = dir })
    if result and result.ok then
      break
    end
    title = JoJo.utils.trim(result and result.output or tostring(err))
    if title == '' then
      title = result.timed_out and 'Timed out' or 'Failed with exit status ' .. result.code
    end
  end
  for entry in name:gmatch('[^/]+') do
    if entry ~= '.' then
      reveal(ctx.block_id, dir, entry)
      break
    end
  end
end

function M.setup(key)
  rex.action({ name = 'new_entry', title = 'New file or folder', run = new_entry })
  rex.bind(key, function(ctx)
    -- Pass ordinary typing through, including the browser's filter and rename fields.
    if not ctx.block_id or ctx.server then
      return false
    end
    local ok, browsing = pcall(is_browsing, ctx.block_id)
    if not ok or not browsing then
      return false
    end

    -- Only a standalone action can open rex.ui.input, not a key callback.
    local bin = JoJo.rex.rex_bin()
    if not bin then
      rex.log('error', 'new_entry: rex CLI not found')
      return false
    end
    local _, err = rex.exec.start({
      bin,
      'do',
      'new_entry',
      '-s',
      ctx.session_id,
      '-b',
      ctx.block_id,
      '--timeout',
      '6m',
    }, { detach = true })
    if err then
      rex.log('error', 'new_entry: ' .. tostring(err))
      return false
    end
    return true
  end)
end

return M
