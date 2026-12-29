return {
  '0xKahi/decor.nvim',
  -- dir = '/Users/kahi/Desktop/code/plugins/neovim/decor.nvim',
  event = { 'BufReadPre', 'BufNewFile' },
  init = function()
    vim.o.winwidth = 10
    vim.o.winminwidth = 10
    vim.o.equalalways = false
  end,
  opts = {
    windows = {
      enable = true,
      keymaps = {
        maximize = '<C-w>z',
        maximize_vertically = '<C-w>_',
        maximize_horizontally = '<C-w>|',
        equalize = '<C-w>=',
      },
      autowidth = {
        enable = true,
        padding = 5,
        filetype = {
          help = 3,
        },
      },
      ignore = {
        buftype = { 'quickfix' },
        filetype = {
          'NvimTree',
          'neo-tree',
          'undotree',
          'nvim-undotree',
          'oil',
          'trouble',
          'telescope',
          'TelescopePrompt',
          'TelescopeResults',
          'TelescopePreview',
          'DiffviewFilePanel',
          'DiffviewFiles',
          'Avante',
          'AvanteSelectedFiles',
          'AvanteInput',
          'codediff-explorer',
        },
      },
      animation = {
        enable = true,
        fps = 30,
        -- duration = 300,
        -- easing = 'in_out_sine',
      },
    },
    smooth_scroll = {
      enable = true,
      ignored_events = { 'WinScrolled', 'CursorMoved' },
      hide_cursor = true,
    },
    illuminate = {
      under_cursor = false,
      ignore = {
        filetype = {
          'Outline',
          'TelescopePrompt',
          'neo-tree',
          'harpoon',
          'NeogitStatus',
          'trouble',
        },
      },
    },
    ibl = {
      enable = true,
      scope = {
        show_start = false,
        show_end = false,
        show_exact_scope = false,
      },
    },
  },
}
