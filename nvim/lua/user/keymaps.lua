----------------------------------------
---------------- core ------------------
----------------------------------------

vim.keymap.set({ 'n', 'v' }, '<Space>', '<Nop>', { silent = true }) -- set space as leader key
vim.api.nvim_set_keymap('i', 'kj', '<ESC>', { noremap = true })
vim.keymap.set('n', 'U', '<C-r>', { noremap = true, desc = 'Redo' })

vim.api.nvim_set_keymap('n', ']b', ':bnext<enter>', { desc = '[B]uffer next', noremap = false })
vim.api.nvim_set_keymap('n', '[b', ':bprev<enter>', { desc = '[B]uffer previous', noremap = false })
vim.api.nvim_set_keymap('n', '<leader>bd', ':bdelete<enter>', { desc = '[B]uffer [D]elete', noremap = false })

vim.keymap.set('x', '<leader>p', '"_dP', { desc = '[P]aste to blackhole register', noremap = true, silent = true })
-- vim.keymap.set({ 'n', 'v' }, '<leader>y', '"+y', { noremap = true, silent = true })
vim.keymap.set(
  { 'n', 'v' },
  '<leader>d',
  '"_d',
  { desc = '[D]elete to blackhole register', noremap = true, silent = true }
)

vim.keymap.set('n', '<leader>Q', function()
  vim.api.nvim_buf_clear_namespace(0, vim.api.nvim_create_namespace('nvim.multicursor'), 0, -1)
end, { desc = 'Clear multicursors' }) -- <C-l> (default clear) is taken by lazy-splits

vim.keymap.set({ 'n', 'v' }, '<leader>sr', function()
  local cursorWord = require('utils.misc').get_word_under_cursor()
  -- require('utils.misc').copy_to_clipboard(cursorWord.selectedText)
  -- Escape special characters and
  -- Set command line with search pattern, ready for user input
  local escaped_text = vim.fn.escape(cursorWord.selectedText, '/\\')
  vim.fn.feedkeys(':%s/' .. escaped_text, 'n')
end, { noremap = true, silent = true, desc = '[S]earch and [R]eplace' })

vim.keymap.set({ 'n', 'v' }, '<leader>sR', function()
  local cursorWord = require('utils.misc').get_word_under_cursor()
  JoJo.utils.copy_to_clipboard(cursorWord.selectedText)
  -- Escape special characters and
  -- Set command line with search pattern, ready for user input
  local escaped_text = vim.fn.escape(cursorWord.selectedText, '/\\')
  vim.fn.feedkeys(':%s/\\<' .. escaped_text .. '\\>', 'n')
end, { noremap = true, silent = true, desc = '[S]earch and [R]eplace Exact word' })

-- keymap to format string under cursor
vim.keymap.set({ 'n', 'v' }, '<leader>fs', function()
  local formatList = {
    ['camelCase'] = require('utils.fmt').toCamelCase,
    ['PascalCase'] = require('utils.fmt').toPascalCase,
    ['snake_case'] = require('utils.fmt').toSnakeCase,
    ['kebab-case'] = require('utils.fmt').toKebabCase,
    ['UPPER-CASE'] = require('utils.fmt').toUpperCase,
  }

  local cursorWord = require('utils.misc').get_word_under_cursor()

  vim.ui.select(vim.tbl_keys(formatList), {
    prompt = 'Choose Format Type',
  }, function(formatChoice)
    if formatChoice == nil then
      print('No choice made.')
      return
    end

    -- Replace the selected text or word under cursor with the snake_case version
    if cursorWord.cursorPos then
      vim.fn.setpos("'<", cursorWord.cursorPos.startPos)
      vim.fn.setpos("'>", cursorWord.cursorPos.endPos)
      vim.cmd('normal! gvc' .. formatList[formatChoice](cursorWord.selectedText))
    else
      vim.cmd('normal! ciw' .. formatList[formatChoice](cursorWord.selectedText))
    end
  end)
end, { noremap = true, silent = true, desc = '[F]ormat [S]tring' })

vim.keymap.set({ 'n', 'v' }, '<leader>yp', function()
  local paths = JoJo.utils.get_file_path()
  local relativePath = './' .. paths.relative
  local formattedRelative = '@' .. paths.relative

  local pathList = {
    paths.full,
    relativePath,
    formattedRelative,
  }

  local cursorPos = JoJo.utils.get_cursor_position()
  local isLineMode = JoJo.utils.in_visual_mode('line')

  vim.ui.select(pathList, {
    prompt = 'Choose Path Format',
  }, function(pathChoice)
    if pathChoice == nil then
      print('No choice made.')
      return
    end

    local function format_pos(pos)
      if pos.col == 0 or isLineMode then
        return 'L' .. pos.lnum
      end
      return 'L' .. pos.lnum .. ':C' .. pos.col
    end

    local result = pathChoice
    if cursorPos then
      result = result
        .. ':'
        .. format_pos(cursorPos.formatted.startPos)
        .. '-'
        .. format_pos(cursorPos.formatted.endPos)
    end

    JoJo.utils.copy_to_clipboard(result)
  end)

  JoJo.utils.back_to_normal_mode() -- exit visual mode if in it
end, { noremap = true, silent = true, desc = '[Y]ank [P]ath' })

----------------------------------------
------------- diagnostic ---------------
----------------------------------------

-- toggle nvim virtual lines
vim.keymap.set('n', 'dl', function()
  local new_config = not vim.diagnostic.config().virtual_lines
  vim.diagnostic.config({ virtual_lines = new_config })
end, { desc = 'Toggle [D]iagnostic virtual [L]ines' })

vim.keymap.set('n', 'gl', '<cmd>lua vim.diagnostic.open_float()<cr>')

-- toggle lsp inlay hints (global, applies to all buffers)
vim.keymap.set('n', '<leader>th', function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
end, { desc = '[T]oggle inlay [H]ints' })

----------------------------------------
--------------- format -----------------
----------------------------------------

vim.keymap.set({ 'n', 'v' }, '<leader>fm', function()
  require('utils.lsp-fmt').lsp_format(0)
end, { desc = '[F]or[M]at file' })

----------------------------------------
-------------- personal ----------------
----------------------------------------

vim.keymap.set('n', '<leader>cb', function()
  local selectors = require('config.selectors')
  selectors.git_ref(function(ref)
    JoJo.store:set('git_base', ref)
    vim.cmd('Gitsigns change_base ' .. ref)
  end)
end, { desc = '[C]hange [B]ase', silent = true, noremap = true })

-- vim.keymap.set('n', '<leader>pg', function()
--   print(Global:get('git_base'))
-- end, { desc = '[P]rint [G]lobal', silent = true, noremap = true })
