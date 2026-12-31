local utils = require('utils.misc')

return {
  'folke/snacks.nvim',
  lazy = false,
  init = function()
    -- Rex isn't in snacks' terminal list; it speaks kitty graphics (incl. unicode placeholders)
    if vim.env.TERM_PROGRAM == 'rex' then
      vim.env.SNACKS_KITTY = '1'
    end
  end,
  -- dependencies = { 'dmtrKovalenko/fff.nvim' },
  keys = {
    {
      '<leader>nn',
      function()
        require('snacks').notifier.hide()
      end,
      { desc = '[N]o [N]otification', silent = false, noremap = true },
      mode = { 'n' },
    },
    {
      '<leader>gb',
      function()
        require('snacks').gitbrowse()
      end,
      { desc = '[G]it [B]rowse', silent = false, noremap = true },
      mode = { 'n', 'v' },
    },
    {
      '<leader>fb',
      function()
        Snacks.picker.buffers({
          -- I always want my buffers picker to start in normal mode
          on_show = function()
            vim.cmd.stopinsert()
          end,
          finder = 'buffers',
          format = 'file',
          hidden = false,
          unloaded = true,
          current = true,
          layout = 'bottom_round',
          sort_lastused = true,
          win = {
            input = {
              keys = {
                ['<leader>dd'] = { 'bufdelete', mode = { 'n' } },
              },
            },
          },
        })
      end,
      { desc = '[F]ind [B]uffers', silent = false, noremap = true },
    },
    {
      '<C-p>',
      function()
        if utils.is_git_repo() then
          Snacks.picker.git_files({
            finder = 'git_files',
            show_empty = true,
            format = 'file',
            untracked = true,
            submodules = false,
            layout = 'basic',
          })
        else
          Snacks.picker.files({
            finder = 'files',
            format = 'file',
            show_empty = true,
            hidden = false,
            ignored = false,
            follow = false,
            supports_live = true,
            layout = 'basic',
          })
        end
      end,
      { desc = 'find files filter hidden', noremap = true },
    },
    {
      '<leader>ff',
      function()
        -- require('config.snacks.fff-picker').fff()
        Snacks.picker.files({
          finder = 'files',
          format = 'file',
          show_empty = true,
          hidden = true,
          ignored = true,
          follow = false,
          supports_live = true,
          layout = 'vscode',
        })
      end,
      { desc = '[F]ind all [F]iles', noremap = true },
    },
    {
      '<leader>fp',
      function()
        Snacks.picker.recent({
          finder = 'recent_files',
          format = 'file',
          layout = 'basic',
          filter = {
            cwd = true,
          },
        })
      end,
      { desc = '[F]ind [P]ast files', noremap = true },
    },
    {
      '<leader>/',
      function()
        Snacks.picker.lines({
          layout = { layout = { height = 0.3 } },
        })
      end,
      { desc = '[/] Fuzzy Find in current buffer]' },
    },
    {
      '<leader>fg',
      function()
        Snacks.picker.grep({
          finder = 'grep',
          format = 'file',
          regex = false,
          show_empty = true,
          live = true, -- live grep by default
          supports_live = true,
          layout = 'basic',
        })
      end,
      { desc = '[F]ind [G]rep in directory', noremap = true },
    },
    {
      '<leader>ts',
      function()
        Snacks.picker.lsp_symbols({
          finder = 'lsp_symbols',
          format = 'lsp_symbol',
          tree = true,
          markdown = true,
          help = true,
        })
      end,
      {
        desc = '[T]oggle [S]ymbol',
        silent = true,
        noremap = true,
      },
    },
    {
      '<leader>pp',
      function()
        Snacks.picker.resume()
      end,
      { desc = '[P]ast [P]ickers', silent = false, noremap = true },
    },
    {
      '<leader>pc',
      function()
        Snacks.picker.command_history()
      end,
      { desc = '[P]ast [C]ommands', silent = false, noremap = true },
      mode = { 'n' },
    },
    {
      '<leader>fn',
      function()
        Snacks.picker.notifications()
      end,
      { desc = '[F]ind [N]otification', silent = false, noremap = true },
      mode = { 'n' },
    },
  },

  opts = {
    dashboard = {
      width = 60,
      row = nil, -- dashboard position. nil for center
      col = nil, -- dashboard position. nil for center
      pane_gap = 4, -- empty columns between vertical panes

      preset = {
        pick = nil,
        header = require('utils.misc').random_selector(require('config.cyberpunk.dashboard.ascii-art')),
      },
      sections = {
        { section = 'header' },
        { title = 'Recent Files', padding = 1 },
        {
          section = 'recent_files',
          padding = 1,
          limit = 9,
          cwd = true,
          filter = function(file)
            local cwd = vim.fn.getcwd()
            local rel = file
            if file:sub(1, #cwd + 1) == cwd .. '/' then
              rel = file:sub(#cwd + 2)
            end
            -- hide worktrees stored at <repo>/.worktree, but keep files when cwd is inside one
            return not rel:match('^%.worktree/')
          end,
        },
        { section = 'startup' },
      },
    },

    notifier = {
      enable = true,
      timeout = 3000, -- default timeout in ms
      icons = {
        error = ' ',
        warn = ' ',
        info = ' ',
        debug = ' ',
        trace = ' ',
      },
    },

    picker = {
      matcher = {
        fuzzy = true, -- use fuzzy matching
        smartcase = true, -- use smartcase
        ignorecase = true, -- use ignorecase
        filename_bonus = true, -- give bonus for matching file names (last part of the path)
        file_pos = true, -- support patterns like `file:line:col` and `file:line`
        sort_empty = false, -- sort results when the search string is empty

        -- the bonusses below, possibly require string concatenation and path normalization,
        -- so this can have a performance impact for large lists and increase memory usage
        frecency = true, -- frecency bonus
        cwd_bonus = false, -- give bonus for matching files in the cwd
        history_bonus = false, -- give more weight to chronological order
      },

      ui_select = true,

      formatters = {
        file = {
          filename_first = true,
          truncate = 1000000,
          icon_width = 2,
        },
      },

      win = {
        input = {
          keys = {
            -- to close the picker on ESC instead of going to normal mode,
            -- add the following keymap to your config
            ['<Esc>'] = { 'close', mode = { 'n', 'i' } },
            ['q'] = { 'close', mode = { 'n' } },
            ['<C-d>'] = { 'preview_scroll_down', mode = { 'i', 'n' } },
            ['<C-u>'] = { 'preview_scroll_up', mode = { 'i', 'n' } },
            ['<leader>rq'] = { 'qflist', mode = { 'n' } },
          },
        },
        list = {
          keys = {
            ['<Esc>'] = 'close',
            ['q'] = { 'close', mode = { 'n' } },
          },
        },
        preview = {
          keys = {
            ['<Esc>'] = 'close',
            ['q'] = { 'close', mode = { 'n' } },
          },
        },
      },

      layout = {
        cycle = true,
      },

      layouts = {
        basic = {
          reverse = true,
          cycle = true,
          layout = {
            box = 'horizontal',
            width = 0.8,
            min_width = 120,
            height = 0.8,
            {
              box = 'vertical',
              border = 'rounded',
              title = '{title}',
              { win = 'list', border = 'none' },
              { win = 'input', title = 'Input   {live} {flags}', title_pos = 'left', height = 1, border = 'top' },
            },
            { win = 'preview', title = '{preview}', border = 'rounded', width = 0.5 },
          },
        },
        bottom = {
          cycle = true,
          layout = {
            box = 'vertical',
            backdrop = false,
            row = -1,
            width = 0,
            height = 0.3,
            border = 'top',
            position = 'bottom',
            title = ' {title} {live} {flags}',
            title_pos = 'center',
            { win = 'input', height = 1, border = 'bottom' },
            {
              box = 'horizontal',
              { win = 'list', border = 'none' },
              { win = 'preview', title = '{preview}', width = 0.5, border = 'left' },
            },
          },
        },
        bottom_round = {
          layout = {
            box = 'vertical',
            backdrop = false,
            row = -1,
            width = 0,
            height = 0.3,
            border = 'none',
            title = ' {title} {live} {flags}',
            title_pos = 'left',
            {
              box = 'horizontal',
              { win = 'list', border = 'rounded', title = '{title}' },
              { win = 'preview', title = '{preview}', width = 0.6, border = 'rounded' },
            },
            { win = 'input', height = 1, border = 'top' },
          },
        },
      },
    },

    scratch = {
      name = 'Scratch',
      ft = function()
        if vim.bo.buftype == '' and vim.bo.filetype ~= '' then
          return vim.bo.filetype
        end
        return 'lua'
      end,
      ---@type string|string[]?
      icon = nil, -- `icon|{icon, icon_hl}`. defaults to the filetype icon
      root = vim.fn.stdpath('data') .. '/scratch',
      autowrite = true, -- automatically write when the buffer is hidden
      -- unique key for the scratch file is based on:
      -- * name
      -- * ft
      -- * vim.v.count1 (useful for keymaps)
      -- * cwd (optional)
      -- * branch (optional)
      filekey = {
        cwd = true, -- use current working directory
        branch = true, -- use current branch name
        count = true, -- use vim.v.count1
      },
      win = { style = 'scratch' },
      win_by_ft = {
        lua = {
          keys = {
            ['source'] = {
              '<cr>',
              function(self)
                local name = 'scratch.' .. vim.fn.fnamemodify(vim.api.nvim_buf_get_name(self.buf), ':e')
                Snacks.debug.run({ buf = self.buf, name = name })
              end,
              desc = 'Source buffer',
              mode = { 'n', 'x' },
            },
          },
        },
      },
    },

    input = {
      enable = true,
      bo = {
        filetype = 'snacks_input',
        buftype = 'prompt',
      },
      --- buffer local variables
      b = {
        completion = true, -- disable blink completions in input
      },
    },

    gh = {
      --- Keymaps for GitHub buffers
      keys = {
        select = { '<cr>', 'gh_actions', desc = 'Select Action' },
        -- edit = { 'i', 'gh_edit', desc = 'Edit' },
        -- comment = { 'a', 'gh_comment', desc = 'Add Comment' },
        -- close = { 'c', 'gh_close', desc = 'Close' },
        -- reopen = { 'o', 'gh_reopen', desc = 'Reopen' },
      },
      wo = {
        breakindent = true,
        wrap = true,
        showbreak = '',
        linebreak = true,
        number = true,
        relativenumber = true,
        foldexpr = 'v:lua.vim.treesitter.foldexpr()',
        foldmethod = 'expr',
        concealcursor = 'n',
        conceallevel = 2,
        list = true,
        -- winhighlight = Snacks.util.winhl({
        --   Normal = 'SnacksGhNormal',
        --   NormalFloat = 'SnacksGhNormalFloat',
        --   FloatBorder = 'SnacksGhBorder',
        --   FloatTitle = 'SnacksGhTitle',
        --   FloatFooter = 'SnacksGhFooter',
        -- }),
      },
      ---@type vim.bo|{}
      bo = {},
      diff = {
        min = 4, -- minimum number of lines changed to show diff
        wrap = 80, -- wrap diff lines at this length
      },
      scratch = {
        height = 15, -- height of scratch window
      },
    },

    -- Pin the format list so `svg` stays OUT of snacks.image. Neo-tree's preview hook
    -- (see nvim/lua/plugins/neotree.lua) checks `Snacks.image.supports()` first; by
    -- declining svg here, our own resvg-based handler gets to render it instead.
    image = {
      formats = {
        'png',
        'jpg',
        'jpeg',
        'gif',
        'bmp',
        'webp',
        'tiff',
        'heic',
        'avif',
        'mp4',
        'mov',
        'avi',
        'mkv',
        'webm',
        'pdf',
        'icns',
      },
    },

    big_file = {
      enable = true,
      notify = true, -- show notification when big file detected
      size = 1.5 * 1024 * 1024, -- 1.5MB
      line_length = 1000, -- average line length (useful for minified files)
    },

    styles = {
      notification = {
        border = 'rounded',
        zindex = 100,
        ft = 'markdown',
        wo = {
          winblend = 0,
          wrap = false,
          conceallevel = 2,
          colorcolumn = '',
        },
        bo = { filetype = 'snacks_notif' },
      },
      -- input = {
      --   bo = {
      --     filetype = 'snacks_input',
      --     buftype = 'prompt',
      --   },
      --   b = {
      --     completion = true,
      --   },
      -- },
    },
  },
}
