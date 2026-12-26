local M = {}
local browser = 'com.superlogical.fs.browser'

-- This Rex version only dispatches block events to `rex do`, not init.lua.
local function watch_browser(ctx, id, bounds)
  local config = os.getenv('REX_CONFIG')
    or ((os.getenv('XDG_CONFIG_HOME') or os.getenv('HOME') .. '/.config') .. '/rex/init.lua')
  local script = config:match('^(.*)/') .. '/extensions/navigator/watch.lua'
  local argv = { JoJo.rex.rex_bin_dir .. '/rex' }
  if ctx.server then
    argv[#argv + 1] = '-S'
    argv[#argv + 1] = ctx.server
  end
  local args = rex.json.encode({ browser = id, bounds = bounds })
  for _, arg in ipairs({ 'do', '-s', ctx.session_id, script, '--args', args }) do
    argv[#argv + 1] = arg
  end
  local _, err = rex.exec.start(argv, { detach = true })
  if err then
    error(err)
  end
end

local function toggle_browser(ctx)
  local view = rex.session.view({})
  local anchor_id, tiled_id
  for _, window in ipairs(view.windows) do
    if window.window_id == view.active_window_id then
      for _, layer in ipairs(window.layers) do
        for _, block in ipairs(layer.blocks or {}) do
          if layer.kind == 'tiled' then
            tiled_id = tiled_id or block.block_id
            if block.block_id == ctx.block_id then
              anchor_id = ctx.block_id
            end
          end
          if block.flavor == browser then
            rex.block(block.block_id):close({ keep_last = true })
            return
          end
        end
      end
    end
  end

  if not tiled_id then
    return
  end
  local _, top, bottom = JoJo.float.get_padding({ 0, 0, 1, 1 }, { block_id = ctx.block_id })
  local bounds = JoJo.float.focus_bounds(top, bottom)
  local split, err = rex.session.new_split({
    anchor_id = anchor_id or tiled_id,
    direction = 'horizontal',
    side = 'before',
    ratio = 0.3,
    focus = true,
    layout = rex.layout.block({
      flavor = browser,
      options = { working_dir = JoJo.rex.get_cwd(ctx.block_id) },
    }),
  })
  if not split then
    error(err)
  end
  watch_browser(ctx, split.block_ids[1], bounds)
end

function M.setup(opts)
  rex.action({ name = 'toggle_browser', title = 'Toggle file browser', run = toggle_browser })
  rex.action({
    name = 'pick_session',
    title = 'Pick session',
    run = function(ctx)
      JoJo.float.create({ command = { 'pane-mux', 'switch-session' }, block_id = ctx.block_id })
    end,
  })
  JoJo.key.create_mode('navigator', {
    exclusive = true,
    once = true,
    enter = { opts.key },
    exit = { 'q' },
    setup = function(key)
      rex.bind(key('o'), 'pick_session')
      rex.bind(key('e'), 'toggle_browser')
      rex.bind(key('c'), 'lua_calculator')
    end,
  })
  -- Like neo-tree. Renaming is already `r` in the file browser itself.
  require('extensions.navigator.new-entry').setup('a')
end

return M
