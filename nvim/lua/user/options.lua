-- Make sure to setup `mapleader` and `maplocalleader` before
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

vim.opt.nu = true
vim.opt.rnu = true

vim.opt.title = true
vim.opt.showcmd = true

vim.opt.smartindent = true
vim.opt.wrap = false

vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.completeopt = 'menuone,noselect'

vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.undodir = os.getenv('HOME') .. '/.vim/undodir'
vim.opt.undofile = true

vim.opt.shell = 'zsh'
vim.opt.fileencoding = 'utf-8' -- the encoding written to a file

vim.opt.smarttab = true
vim.opt.expandtab = true
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2
vim.o.autoindent = true -- copy indent from current line when starting new one
vim.o.breakindent = true -- wrap lines with indent

vim.opt.hlsearch = false
vim.opt.incsearch = true

vim.opt.scrolloff = 8
vim.opt.signcolumn = 'yes'

vim.opt.updatetime = 250

vim.opt.splitbelow = true
vim.opt.splitright = true

vim.opt.termguicolors = true
vim.opt.colorcolumn = ''
vim.opt.cursorline = true

vim.o.winborder = 'single'
vim.o.winblend = 0

vim.opt.clipboard:append('unnamedplus')

-- Inside Rex (local or remote host) or on a host without pbcopy (SSH): copy via OSC 52 so it lands on the
-- viewing client's clipboard, and also via pbcopy when available so other nvim instances on the same host
-- can paste with `p`. Rex doesn't answer OSC 52 read requests (nvim would hang), so paste uses pbpaste, or
-- falls back to the unnamed register when pbcopy is missing; use Cmd+V for the client clipboard.
if vim.env.TERM_PROGRAM == 'rex' or vim.fn.executable('pbcopy') == 0 then
  local osc52 = require('vim.ui.clipboard.osc52')
  local has_pb = vim.fn.executable('pbcopy') == 1
  -- pbcopy drops the regtype; remember it so linewise yanks still paste linewise
  local last = { text = nil, lines = nil, regtype = 'v' }

  local function copy(reg)
    local osc = osc52.copy(reg)
    return function(lines, regtype)
      osc(lines)
      if has_pb then
        local text = table.concat(lines, '\n')
        vim.fn.system('pbcopy', text)
        last = { text = text, lines = vim.deepcopy(lines), regtype = regtype }
      end
    end
  end

  local function paste()
    if has_pb then
      local text = vim.fn.system('pbpaste')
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
    name = 'OSC 52 + pbcopy',
    copy = { ['+'] = copy('+'), ['*'] = copy('*') },
    paste = { ['+'] = paste, ['*'] = paste },
  }
end

vim.opt.conceallevel = 0

vim.opt.diffopt = 'internal,indent-heuristic,filler,closeoff,linematch:60,iwhite,context:4,vertical,inline:char'
-- Highlight settings
vim.cmd('highlight Visual cterm=NONE gui=NONE guibg=#311b92')
