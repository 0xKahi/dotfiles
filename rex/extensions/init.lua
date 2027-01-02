-- luacheck: globals rex JoJo
return {
  require('extensions.session-pin').setup({
    key = JoJo.key.prefix('p'),
    session_name = 'scratch',
  }),

  require('extensions.rex-thumbs').setup({
    key = JoJo.key.prefix('shift+f'),
  }),

  require('extensions.nvim-lazy-url-open'),
  require('extensions.lua-calculator'),
  require('extensions.navigator').setup({ key = JoJo.key.prefix('o') }),

  require('extensions.batch-commands').setup({
    key = 'panemux/u',
    commands = {
      work = {
        description = 'Pull and update repos in the workspace',
        batch = JoJo.secrets.get('workspace_cmds'),
      },
      update_tools = {
        description = 'Update tools',
        batch = function()
          local jojo_root = JoJo.rex.get_code_home() .. '/jojo/jojo-root'
          return {
            { 'jojo', 'refresh' },
            { 'llw', 'upgrade' },
            { 'bash', '~/.config/rex/scripts/pane-mux-update.sh' },
            { 'cd', '~/dotfiles', '&&', 'jojo', 'wt', 'pull' },
            { 'pi', 'update', '&&', 'pi', 'update', '--extensions' },
            { 'cd', "'" .. jojo_root:gsub("'", "'\\''") .. "'", '&&', 'jojo', 'wt', 'pull' },
          }
        end,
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
  }),
}
