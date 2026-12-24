-- luacheck: globals rex JoJo
-- stylua: ignore
_G.rex = rex

require('jojo')
require('keybinds')
require('actions')

require('extensions.session-pin').setup({
  key = JoJo.key.prefix('p'),
  session_name = 'scratch',
})
require('extensions.rex-thumbs').setup({
  key = JoJo.key.prefix('shift+f'),
})
require('extensions.nvim-lazy-url-open')
require('extensions.navigator').setup({ key = JoJo.key.prefix('o') })
-- from `./rex/keybinds/pane-manage.lua` mode
require('extensions.batch-commands').setup({
  key = 'panemux/u',
  commands = {
    work = {
      description = 'Pull and update repos in the workspace',
      batch = JoJo.secrets.get('workspace_cmds'),
    },
    update_tools = {
      description = 'Update tools',
      batch = {
        { 'jojo', 'refresh' },
        { 'llw', 'upgrade' },
        { 'bash', '~/.config/rex/scripts/pane-mux-update.sh' },
        { 'cd', '~/dotfiles', '&&', 'jojo', 'wt', 'pull' },
        { 'pi', 'update', '&&', 'pi', 'update', '--extensions' },
        { 'cd', '~/Desktop/code/jojo/jojo-root', '&&', 'jojo', 'wt', 'pull' },
      },
    },
    openspec = {
      description = 'Update openspec projects',
      batch = function()
        local result, err = rex.exec(
          { '/bin/sh', '-c', 'jojo get openspec-proj' },
          { env = { PATH = JoJo.rex.get_shell_path() }, stdin = '', timeout = 10 }
        )
        if not (result and result.ok) then
          error('jojo get openspec-proj: ' .. tostring(err or (result and result.stderr)))
        end
        local cmds = {}
        for dir in result.stdout:gmatch('[^\n]+') do
          cmds[#cmds + 1] = { 'cd', "'" .. dir:gsub("'", "'\\''") .. "'", '&&', 'openspec', 'update' }
        end
        return cmds
      end,
    },
  },
})
