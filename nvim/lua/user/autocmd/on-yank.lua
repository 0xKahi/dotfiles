vim.api.nvim_create_autocmd({ 'TextYankPost', 'TextPutPost' }, {
  group = vim.api.nvim_create_augroup('highlight_yank', { clear = true }),
  callback = function()
    vim.hl.hl_op({ timeout = 200, on_visual = true, higroup = 'HighlightYank' })
  end,
})
