vim.opt.clipboard:append('unnamedplus')

-- Rex doesn't answer OSC 52 reads. Use a local bridge for register paste and
-- keep OSC 52 for the viewing client when remote or without a working bridge.
local rex = vim.env.TERM_PROGRAM == 'rex'
local mac = vim.fn.has('mac') == 1
local wsl = vim.env.DOTFILES_PLATFORM == 'wsl' or vim.fn.has('wsl') == 1
local wayland = not wsl
  and vim.env.WAYLAND_DISPLAY
  and vim.fn.executable('wl-copy') == 1
  and vim.fn.executable('wl-paste') == 1
local x11 = vim.env.DISPLAY and (vim.fn.executable('xclip') == 1 or vim.fn.executable('xsel') == 1)

-- Leave local Mac, Wayland and X11 sessions to Neovim's native provider.
if rex or wsl or not (mac or wayland or x11) then
  local osc52 = require('vim.ui.clipboard.osc52')
  local desktop = (vim.env.XDG_CONFIG_HOME or (vim.env.HOME .. '/.config')) .. '/zsh/desktop'
  local bridge = vim.fn.executable(desktop) == 1
    and (mac or wayland or (wsl and vim.fn.executable('win32yank.exe') == 1))

  -- Clipboard text doesn't retain the register type.
  local last = { text = nil, lines = nil, regtype = 'v' }

  local function copy(reg)
    local osc = osc52.copy(reg)
    return function(lines, regtype)
      if bridge then
        local text = table.concat(lines, '\n')
        vim.fn.system({ desktop, 'copy' }, text)
        if vim.v.shell_error == 0 then
          last = { text = text, lines = vim.deepcopy(lines), regtype = regtype }
          if not rex then
            return
          end
        end
      end
      osc(lines)
    end
  end

  local function paste()
    local text = bridge and vim.fn.system({ desktop, 'paste' })
    if text and vim.v.shell_error == 0 then
      if text == last.text then
        return { last.lines, last.regtype }
      end
      -- same heuristic as nvim's builtin provider: trailing newline => linewise
      local lines = vim.split(text, '\n', { plain = true })
      return { lines, (#lines > 1 and lines[#lines] == '') and 'V' or 'v' }
    end
    return { vim.fn.split(vim.fn.getreg(''), '\n'), vim.fn.getregtype('') }
  end

  vim.g.clipboard = {
    name = 'OSC 52 + desktop',
    copy = { ['+'] = copy('+'), ['*'] = copy('*') },
    paste = { ['+'] = paste, ['*'] = paste },
  }
end
