-- for nvim plugin https://github.com/0xKahi/lazy-url.nvim
rex.action({
  name = 'lazy_url_open',
  title = 'lazy-url: Open URL',
  description = 'Open a URL sent by lazy-url.nvim on this machine',
  args = { url = 'string', app = 'string?' },
  run = function(_, args)
    -- only URLs with a scheme (https:, discord:, ...); also stops a leading '-' reaching `open`
    if not args.url:match('^%a[%w+.-]*:') then
      error('lazy_url_open: not a URL: ' .. args.url)
    end
    local config = os.getenv('XDG_CONFIG_HOME') or (os.getenv('HOME') .. '/.config')
    local argv = { config .. '/zsh/desktop', 'open', args.url, args.app }
    local result, err = rex.exec(argv, { env = { PATH = JoJo.rex.get_shell_path() }, timeout = 10 })
    if not (result and result.ok) then
      error('lazy_url_open: ' .. tostring(err or (result and result.stderr)))
    end
  end,
})
