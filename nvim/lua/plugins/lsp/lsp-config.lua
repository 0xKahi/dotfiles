return {
  {
    'mason-org/mason.nvim',
    lazy = true,
    opts = {
      ui = {
        border = 'rounded',
      },
    },
  },
  {
    'mason-org/mason-lspconfig.nvim',
    lazy = true,
    dependencies = {
      'mason-org/mason.nvim',
    },
    config = function()
      require('mason-lspconfig').setup({
        automatic_enable = true,
        ensure_installed = {
          'vtsls',
          'tsc',
          'biome',
          'lua_ls',
          'stylua',
          'rust_analyzer',
          'marksman',
          'autotools_ls',
          'pyright',
          'pylsp',
          'ruff',
          'bashls',
          'vimls',
          'jsonls',
          'yamlls',
        },
        automatic_installation = false,
      })
    end,
  },
  {
    'neovim/nvim-lspconfig',
    cmd = { 'LspInfo', 'LspInstall', 'LspStart' },
    event = { 'BufReadPre', 'BufNewFile' },
    dependencies = {
      { 'mason-org/mason.nvim' },
      { 'mason-org/mason-lspconfig.nvim' },
      -- { 'nvim-telescope/telescope.nvim' },
      {
        'j-hui/fidget.nvim',
        tag = 'v1.4.5',
        opts = {
          progress = {
            display = {
              done_icon = ' ',
            },
          },
          notification = {
            window = {
              winblend = 0, -- Background color opacity in the notification window
            },
          },
        },
      },
    },
    config = function(_, opts)
      local workspace = require('config.workspace')

      -- Define default config
      vim.lsp.config('*', {
        capabilities = { textDocument = { semanticTokens = { multilineTokenSupport = true } } },
      })

      -- TypeScript config
      workspace.lsp_config('tsc', {
        root_markers = { 'package.json' },
        single_file_support = false,
        settings = {
          ['js/ts'] = {
            implementationsCodeLens = {
              enabled = true,
              showOnAllClassMethods = true,
              showOnInterfaceMethods = true,
            },
            referencesCodeLens = {
              enabled = true,
              showOnAllFunctions = true,
            },
            inlayHints = {
              parameterNames = {
                enabled = 'literals',
                suppressWhenArgumentMatchesName = true,
              },
              parameterTypes = { enabled = true },
              variableTypes = { enabled = true },
              propertyDeclarationTypes = { enabled = true },
              functionLikeReturnTypes = { enabled = true },
              enumMemberValues = { enabled = true },
            },
          },
        },
      })

      workspace.lsp_config('vtsls', {
        root_markers = { 'package.json' },
        single_file_support = false,
        ignore = true,
      })

      workspace.lsp_config('denols', {
        root_markers = { 'deno.json', 'deno.jsonc' },
        single_file_support = false,
      })

      -- ESLint config
      workspace.lsp_config('eslint', {
        root_markers = { 'eslint.config.js', 'eslint.config.mjs' },
      })

      -- Biome config
      workspace.lsp_config('biome', {
        root_markers = { 'biome.json', 'biome.jsonc' },
      })

      -- Lua config
      workspace.lsp_config('lua_ls', {
        settings = {
          Lua = {
            runtime = {
              version = 'LuaJIT',
            },
            diagnostics = {
              globals = { 'vim' },
            },
            workspace = {
              library = vim.api.nvim_get_runtime_file('', true),
              checkThirdParty = false,
            },
            telemetry = {
              enable = false,
            },
          },
        },
        root_markers = {
          '.stylua.toml',
          'stylua.toml',
          '.emmyrc.json',
          '.luarc.json',
          '.luarc.jsonc',
          '.luacheckrc',
          'selene.toml',
          'selene.yml',
          '.git',
        },
      })

      workspace.lsp_config('terraformls', {
        filetypes = { 'terraform-vars', 'terraform', 'tf' },
        settings = {
          terraformls = {
            experimentalFeatures = {
              prefillRequiredFields = true,
              -- validateOnSave = true,
            },
          },
        },
      })

      workspace.lsp_config('graphql', {
        filetypes = { 'graphql' },
      })

      workspace.lsp_config('tailwindcss', {
        filetypes = vim.tbl_filter(function(ft)
          return not vim.tbl_contains({ 'postcss', 'scss' }, ft)
        end, vim.lsp.config['tailwindcss'].filetypes),
      })

      workspace.lsp_config('cssls', {})

      workspace.lsp_config('cssmodules_ls', {
        filetypes = { 'javascriptreact', 'typescriptreact' },
      })

      workspace.lsp_config('css_variables', {})

      -- Python config
      workspace.lsp_config('pylsp', {
        avoid_root_markers = { 'ruff.toml' },
        settings = {
          pylsp = {
            configurationSources = { 'flake8' },
            plugins = {
              flake8 = {
                enabled = true,
                indentSize = 2,
                maxLineLength = 150,
                ignore = { 'E302', 'E501', 'W293' },
              },
              pycodestyle = { enabled = false },
              pyflakes = { enabled = false },
              pylint = { enabled = false },
              mccabe = { enabled = false },
            },
          },
        },
      })

      workspace.lsp_config('pyright', {
        settings = {
          pyright = {
            -- Using Ruff's import organizer
            disableOrganizeImports = true,
          },
          python = {
            analysis = {
              -- Ignore all files for analysis to exclusively use Ruff for linting
              ignore = { '*' },
            },
          },
        },
      })

      workspace.lsp_config('ruff', {
        root_markers = { 'ruff.toml' },
      })

      workspace.lsp_config('sourcekit', {
        capabilities = {
          workspace = {
            didChangeWatchedFiles = {
              dynamicRegistration = true,
            },
          },
          textDocument = {
            diagnostic = {
              dynamicRegistration = true,
              relatedDocumentSupport = true,
            },
          },
        },
      })

      workspace.lsp_config('rust_analyzer', {
        filetypes = { 'rust' },
        settings = {
          ['rust-analyzer'] = {
            diagnostics = {
              enable = true,
              experimental = {
                enable = true,
              },
            },
            lens = {
              debug = {
                enable = true,
              },
              enable = true,
              implementations = {
                enable = true,
              },
              references = {
                adt = {
                  enable = true,
                },
                enumVariant = {
                  enable = true,
                },
                method = {
                  enable = true,
                },
                trait = {
                  enable = true,
                },
              },
              run = {
                enable = true,
              },
              updateTest = {
                enable = true,
              },
            },
          },
        },
      })

      workspace.lsp_config('marksman', {
        filetypes = { 'markdown', 'markdown.mdx' },
      })

      workspace.lsp_config('harper_ls', {
        disable = true,
        filetypes = {
          'markdown',
          'toml',
          'typst',
          'text',
        },
        settings = {
          ['harper-ls'] = {
            workspaceDictPath = '~/.config/harper-ls/workspace/dictionary.txt',
            linters = {
              SpellCheck = true,
              SpelledNumbers = false,
              AnA = true,
              SentenceCapitalization = true,
              UnclosedQuotes = true,
              WrongApostrophe = false,
              LongSentences = true,
              OrthographicConsistency = false,
              SplitWords = false,
              ExpandStandardInputAndOutput = false,
              UseTitleCase = false,
              UseEllipsisCharacter = false,
            },
            codeActions = {
              ForceStable = true,
            },
            markdown = {
              IgnoreLinkTitle = true,
            },
            diagnosticSeverity = 'information',
            dialect = 'British',
            excludePatterns = {},
          },
        },
      })

      workspace.lsp_config('jsonls', {
        filetypes = { 'json', 'jsonc' },
        -- settings = {
        --   json = {
        --     keepLines = {
        --       enable = true,
        --     },
        --   },
        -- },
      })

      vim.api.nvim_create_autocmd('LspAttach', {
        desc = 'LSP actions',
        callback = function(event)
          require('config.lsp-picker-keymap').setup_snacks_lsp_keymaps(event.buf)

          local conf = { buffer = event.buf }
          vim.keymap.set('n', 'K', '<cmd>lua vim.lsp.buf.hover()<cr>', conf)
          vim.keymap.set('n', 'gD', '<cmd>lua vim.lsp.buf.declaration()<cr>', conf)
          vim.keymap.set({ 'n', 'v' }, '<F4>', '<cmd>lua vim.lsp.buf.code_action()<cr>', conf)
        end,
      })
    end,
  },
}
