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

local function press(id, ...)
  browser_call(id, 'input', { parts = { ... } })
end

--- Move the cursor to an entry of the folder on screen, using the browser's filter.
local function select_entry(id, name)
  press(id, { text = '/' }, { text = name }, { key = 'escape' })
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

local function is_selected(id, path)
  local selected = browser_call(id, 'selected')
  local item = selected and selected.items and selected.items[1]
  return item and item.path == path
end

local function wait_until(check)
  for _ = 1, 40 do
    if check() then
      return true
    end
    rex.sleep(0.05)
  end
  return false
end

--- Put the cursor on a new entry. The browser doesn't watch the disk, so leave the folder and
--- come back to list it again.
local function reveal(id, dir, entry)
  if dir == '/' then
    return
  end
  press(id, { key = 'h' })
  local left = wait_until(function()
    return get_dir(id) ~= dir
  end)
  if not left then
    return
  end

  -- A hidden folder isn't listed in its parent unless hidden files are shown
  local show_hidden = not is_selected(id, dir)
  if show_hidden then
    press(id, { text = '.' })
    select_entry(id, dir:match('[^/]+$'))
  end
  -- Enter opens whatever is selected, so only press it on the folder we just left
  if is_selected(id, dir) then
    press(id, { key = 'enter' })
    wait_until(function()
      return get_dir(id) == dir
    end)
  end
  if show_hidden then
    press(id, { text = '.' })
  end
  if get_dir(id) == dir then
    select_entry(id, entry)
  end
end

local function new_entry(ctx)
  -- Checked here too because the command palette can run this at any time
  local dir = is_browsing(ctx.block_id) and get_dir(ctx.block_id)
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
  reveal(ctx.block_id, dir, name:match('[^/]+'))
end

--- Bind a bare key that only acts in the file browser. Everywhere else the key passes through.
function M.setup(key)
  rex.action({ name = 'new_entry', title = 'New file or folder', run = new_entry })

  rex.bind(key, function(ctx)
    -- In a remote session `rex do` would need this action on that host, and the check below
    -- would add a network round trip to every press
    if ctx.server then
      return false
    end
    -- An error here would swallow the key in every pane, so treat it as "not handled"
    local ok, browsing = pcall(is_browsing, ctx.block_id)
    if not ok or not browsing then
      return false
    end

    -- Rex can't prompt from a key function or rex.invoke, only from an action run on its own.
    -- The timeout has to outlast the prompt, which waits up to 5 minutes.
    local _, err = rex.exec.start({
      JoJo.rex.rex_bin_dir .. '/rex',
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
    end
    return true
  end)
end

return M
