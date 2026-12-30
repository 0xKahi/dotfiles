return {
  {
    '0xKahi/noice.nvim',
    -- dir = '/Users/kahi/Desktop/code/plugins/neovim/noice.nvim',
    enabled = true,
    event = 'VeryLazy',
    dependencies = { 'MunifTanjim/nui.nvim' },
    opts = {
      routes = {
        { filter = { event = 'msg_show', kind = 'progress' }, view = 'mini' },
      },
      lsp = {
        override = {
          ['vim.lsp.util.convert_input_to_markdown_lines'] = true,
          ['vim.lsp.util.stylize_markdown'] = true,
        },
      },
      presets = {
        long_message_to_split = true,
        lsp_doc_border = true,
      },
    },
  },
  -- {
  --   'folke/noice.nvim',
  --   event = 'VeryLazy',
  --   enabled = true,
  --   dependencies = {
  --     -- if you lazy-load any plugin below, make sure to add proper `module="..."` entries
  --     'MunifTanjim/nui.nvim',
  --   },
  --
  --   opts = {
  --     routes = {
  --       { filter = { event = 'msg_show', kind = 'progress' }, view = 'mini' },
  --     },
  --     notify = {
  --       enabled = false,
  --     },
  --     lsp = {
  --       progress = {
  --         enabled = false,
  --       },
  --       -- override markdown rendering so that **cmp** and other plugins use **Treesitter**
  --       override = {
  --         ['vim.lsp.util.convert_input_to_markdown_lines'] = true,
  --         ['vim.lsp.util.stylize_markdown'] = true,
  --         ['cmp.entry.get_documentation'] = true, -- requires hrsh7th/nvim-cmp
  --       },
  --       hover = {
  --         enabled = true,
  --         silent = false, -- set to true to not show a message if hover is not available
  --         view = nil, -- when nil, use defaults from documentation
  --         opts = {}, -- merged with defaults from documentation
  --       },
  --       signature = {
  --         enabled = true,
  --         auto_open = {
  --           enabled = true,
  --           trigger = true, -- Automatically show signature help when typing a trigger character from the LSP
  --           luasnip = true, -- Will open signature help when jumping to Luasnip insert nodes
  --           throttle = 50, -- Debounce lsp signature help request by 50ms
  --         },
  --         view = nil, -- when nil, use defaults from documentation
  --         opts = {}, -- merged with defaults from documentation
  --       },
  --     },
  --     -- you can enable a preset for easier configuration
  --     presets = {
  --       bottom_search = false, -- use a classic bottom cmdline for search
  --       command_palette = false, -- position the cmdline and popupmenu together
  --       long_message_to_split = true, -- long messages will be sent to a split
  --       inc_rename = false, -- enables an input dialog for inc-rename.nvim
  --       lsp_doc_border = true, -- add a border to hover docs and signature help
  --     },
  --   },
  --   config = function(_, opts)
  --     -- HACK: nvim 0.12 emits UI events without a `group_type` name (e.g. `restart`),
  --     -- which crashes noice's handler lookup. Ignore them until fixed upstream.
  --     local ui = require('noice.ui')
  --     local get_handler = ui.get_handler -- keep the original; calling ui.get_handler here would recurse forever
  --     ui.get_handler = function(event, ...)
  --       if not event:find('_', 1, true) then
  --         return
  --       end
  --       return get_handler(event, ...)
  --     end
  --     require('noice').setup(opts)
  --   end,
  -- },
}
