return {
  '0xKahi/pi-vim-keys',
  -- dir = '/Users/kahi/Desktop/code/plugins/pi/pi-vim-keys',
  dependencies = { 'folke/snacks.nvim' },
  lazy = (vim.env.PI_VIM_KEYS_SOCKET or '') == '',
  config = function()
    require('pi-vim-keys')
  end,
  keys = {
    {
      '<leader>op',
      function()
        require('pi-vim-keys').input('@buffer ')
      end,
      desc = '[O]pen [P]i',
      mode = 'n',
    },
    {
      '<leader>op',
      function()
        require('pi-vim-keys').input('@this ')
      end,
      desc = '[O]pen [P]i selection',
      mode = { 'v' },
    },
  },
}
