rex.action({
  name = 'lua_calculator',
  title = 'Lua Calculator',
  description = 'Open a live Lua scratchpad in Neovim',
  run = function(ctx)
    local config = os.getenv('REX_CONFIG')
      or ((os.getenv('XDG_CONFIG_HOME') or os.getenv('HOME') .. '/.config') .. '/rex/init.lua')
    local script = config:match('^(.*)/') .. '/extensions/lua-calculator/nvim.lua'
    local layer, err = JoJo.float.create({
      block_id = ctx.block_id,
      bounds = JoJo.float.layout.popup,
      command = { 'nvim', '-c', string.format('lua dofile(%q)', script) },
    })
    if not layer then
      error(err)
    end
  end,
})
