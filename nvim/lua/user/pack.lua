vim.cmd('packadd nvim.undotree')
vim.keymap.set('n', '<leader>ut', require('undotree').open, { desc = '[U]ndo [T]ree', silent = true, noremap = true })
vim.cmd('packadd nvim.difftool')
