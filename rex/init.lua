-- luacheck: globals rex
-- stylua: ignore
_G.rex = rex

require('jojo')
require('keybinds')
require('actions')
require('extensions')

rex.plugin({
  name = 'kahi.radio',
  module = 'plugins.radio',
  settings = { copy_on_quit = true, language = 'auto' },
})
