-- Reads file paths copied in Finder (Cmd+C) from the macOS pasteboard
local finder_clipboard_script = [[
ObjC.import('AppKit');
var pb = $.NSPasteboard.generalPasteboard;
var items = pb.readObjectsForClassesOptions($.NSArray.arrayWithObject($.NSURL), $.NSDictionary.dictionary);
var out = [];
if (items) {
  for (var i = 0; i < items.count; i++) {
    var u = items.objectAtIndex(i);
    if (u.isFileURL) out.push(u.path.js);
  }
}
out.join('\n');
]]

-- MAC ONLY
-- Like oil's `actions.paste_from_system_clipboard` (which only reads the first file on macOS),
-- but supports multiple files. Entries are inserted as pending buffer lines; nothing is copied until `:w`.
-- NOTE: relies on oil internals (cache/view/util), mirroring oil/clipboard.lua `paste_paths`.
local function paste_from_finder()
  if vim.fn.has('mac') == 0 or vim.fn.executable('osascript') == 0 then
    vim.notify('Oil: Finder file paste requires macOS', vim.log.levels.WARN)
    return
  end
  local oil = require('oil')
  if not oil.get_current_dir() then
    vim.notify('Oil: paste only works in local directories', vim.log.levels.WARN)
    return
  end

  local res = vim.system({ 'osascript', '-l', 'JavaScript', '-e', finder_clipboard_script }, { text = true }):wait()
  if res.code ~= 0 then
    vim.notify('Oil: failed to read clipboard: ' .. (res.stderr or ''), vim.log.levels.ERROR)
    return
  end

  -- Resolve symlinks (e.g. /tmp -> /private/tmp) to match the paths oil caches
  local paths = vim.tbl_map(function(path)
    return vim.uv.fs_realpath(path) or path
  end, vim.split(vim.trim(res.stdout or ''), '\n', { trimempty = true }))
  if #paths == 0 then
    vim.notify('Oil: no files in clipboard', vim.log.levels.WARN)
    return
  end

  local cache = require('oil.cache')
  local util = require('oil.util')
  local view = require('oil.view')
  local scheme = 'oil://'
  local adapter = assert(require('oil.config').get_adapter_by_scheme(scheme))
  local column_defs = require('oil.columns').get_supported_columns(scheme)
  local bufnr = vim.api.nvim_get_current_buf()
  local winid = vim.api.nvim_get_current_win()
  local cursor = vim.api.nvim_win_get_cursor(winid)

  local function insert_entries()
    local row = cursor[1]
    for _, path in ipairs(paths) do
      local entry = cache.get_entry_by_url(scheme .. path)
      if entry then
        local col_width = {}
        for i in ipairs(column_defs) do
          col_width[i + 1] = 1
        end
        local cols = view.format_entry_cols(entry, column_defs, col_width, adapter, false, bufnr)
        local lines = util.render_table({ cols }, col_width)
        vim.api.nvim_buf_set_lines(bufnr, row, row, true, lines)
        row = row + #lines
      else
        vim.notify('Oil: could not find ' .. path, vim.log.levels.ERROR)
      end
    end
    if vim.api.nvim_win_is_valid(winid) then
      vim.api.nvim_win_set_cursor(winid, cursor)
    end
  end

  -- Source entries need IDs from oil's cache, so load any parent dirs oil hasn't seen yet
  local parent_urls = {}
  for _, path in ipairs(paths) do
    if not cache.get_entry_by_url(scheme .. path) then
      parent_urls[util.addslash(scheme .. vim.fs.dirname(path))] = true
    end
  end
  local pending = vim.tbl_keys(parent_urls)
  if #pending == 0 then
    insert_entries()
    return
  end

  local done = util.cb_collect(#pending, function(err)
    if err then
      vim.notify('Oil: error loading source directory: ' .. err, vim.log.levels.ERROR)
      return
    end
    insert_entries()
  end)
  for _, parent_url in ipairs(pending) do
    local parent_buf = vim.api.nvim_create_buf(false, false)
    vim.api.nvim_buf_set_name(parent_buf, parent_url)
    oil.load_oil_buffer(parent_buf)
    util.run_after_load(parent_buf, done)
  end
end

return {
  'stevearc/oil.nvim',
  keys = {
    { '<leader>oo', '<CMD>Oil --float<CR>', desc = '[O]pen [O]il', noremap = true },
  },
  dependencies = {
    -- 'nvim-tree/nvim-web-devicons',
    'echasnovski/mini.icons',
  },
  opts = {
    default_file_explorer = false,
    delete_to_trash = true,
    skip_confirm_for_simple_edits = true,
    view_options = {
      show_hidden = true,
      natural_order = true,
    },
    float = {
      padding = 2,
      max_width = 200,
      max_height = 40,
      preview_split = 'right',
      border = 'rounded',
      win_options = {
        wrap = true,
        winblend = 0,
        signcolumn = 'number',
      },
    },
    win_options = {
      wrap = true,
      winblend = 0,
      signcolumn = 'number',
    },
    keymaps = {
      ['<C-c>'] = false,
      ['q'] = 'actions.close',
      ['<C-p>'] = false,
      ['<S-p>'] = 'actions.preview',
      ['<Space>'] = 'actions.select',
      ['?'] = 'actions.show_help',
      ['<C-h>'] = false,
      ['<C-v>'] = { 'actions.select', opts = { vertical = true }, desc = 'Open the entry in a vertical split' },
      ['<C-s>'] = {
        'actions.select',
        opts = { horizontal = true, vertical = false },
        desc = 'Open the entry in a horizontal split',
      },
      ['g.'] = false,
      ['<S-h>'] = 'actions.toggle_hidden',
      ['gp'] = { callback = paste_from_finder, desc = 'Paste files copied in Finder (applied on save)' },
    },
    -- Configuration for the floating keymaps help window
    keymaps_help = {
      border = 'rounded',
    },
  },
}
