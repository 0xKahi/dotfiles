--- Helpers for Rex terminal blocks: titles, cwd, size, and calling the server from a shell.
---@class jojo.rex
local M = {}

--- Call a terminal block method, returning its result table or nil on error
---@param method string
---@param block_id? string
---@return table?
local function terminal_call(method, block_id)
  local ok, res = pcall(function()
    local block = rex.block(block_id)
    return block[method](block, {})
  end)
  return ok and type(res) == 'table' and res or nil
end

local shells = { zsh = true, bash = true, fish = true, sh = true, nu = true, dash = true, ksh = true }

--- Program name per Rex's process schema: first non-empty of `script`, `argv0`, `name`,
--- stripped to its basename without a leading login-shell `-`.
---@param p? table process record from the terminal `process` method
---@return string?
local function process_name(p)
  if not p then
    return nil
  end
  local name = (p.script and p.script ~= '' and p.script) or (p.argv0 and p.argv0 ~= '' and p.argv0) or p.name
  name = name and name:gsub('^%-', ''):match('([^/]+)$')
  return name ~= '' and name or nil
end

--- Display title for a block: uses `block.label` when explicitly renamed (not `'shell'`),
--- otherwise the terminal OSC title when set, falling back to a generated title (`program · dir`
--- while a program runs, `dir` at an idle shell), then `'float'`.
---@param block { block_id: string, label?: string }
---@return string
function M.get_title(block)
  if block.label and block.label ~= '' and block.label ~= 'shell' then
    return block.label
  end

  local title = terminal_call('title', block.block_id)
  if title and title.title and title.title ~= '' then
    return title.title
  end

  local proc = terminal_call('process', block.block_id)
  local fg = proc and proc.foreground
  local parent = proc and proc.ancestors and proc.ancestors[1]
  local cwd = M.get_cwd(block.block_id)
  local dir = cwd and (cwd == (proc and proc.home) and '~' or cwd:match('([^/]+)/?$') or cwd)

  local program = process_name(fg)
  -- At a prompt the shell itself is foreground, directly under the terminal's root process (login or itself)
  local root_pid = proc and proc.child and proc.child.pid
  local at_root = not parent or parent.pid == root_pid or (fg and fg.pid == root_pid)
  local is_idle_shell = at_root and program and shells[program]
  if program and not is_idle_shell then
    return dir and (program .. ' · ' .. dir) or program
  end
  if dir then
    return dir
  end

  return (block.label and block.label ~= '' and block.label) or 'float'
end

--- Terminal grid and cell pixel dimensions of a terminal block.
---@param block_id? string defaults to the current block
---@return { columns: number, rows: number, cell_width_px: number, cell_height_px: number }?
function M.get_terminal_size(block_id)
  local size = terminal_call('size', block_id)
  if size and size.columns and size.rows and size.columns > 0 and size.rows > 0 then
    return size
  end
  return nil
end

--- Working directory of a terminal block, as a plain path.
--- Prefers the directory the shell reported via OSC 7 (`file://host/path`, stripped to `/path`),
--- falling back to the foreground process's actual cwd for shells that don't report it.
---@param block_id? string defaults to the current block
---@return string? cwd nil when it can't be found or the block isn't a terminal
function M.get_cwd(block_id)
  local reported = terminal_call('pwd', block_id)
  local pwd = reported and reported.pwd
  if pwd and pwd ~= '' then
    return JoJo.utils.url_decode((pwd:gsub('^file://[^/]*', '')))
  end

  local proc = terminal_call('process', block_id)
  if not proc then
    return nil
  end
  local foreground = proc.foreground and proc.foreground.cwd
  local shell = proc.ancestors and proc.ancestors[1] and proc.ancestors[1].cwd
  return foreground or shell
end

--- Whether the Rex server (where this Lua and `rex.exec` run) is on macOS. Cached in `JoJo.store`.
---@return boolean
local function is_darwin()
  local cached = JoJo.store:get('is_darwin')
  if cached ~= nil then
    return cached
  end
  local r = rex.exec({ 'uname', '-s' })
  if not (r and r.ok) then
    return false
  end
  local darwin = r.stdout:match('^Darwin') ~= nil
  JoJo.store:set('is_darwin', darwin)
  return darwin
end

---@param path string
---@return boolean
local function is_executable(path)
  local r = rex.exec({ '/bin/sh', '-c', '[ -f "$1" ] && [ -x "$1" ]', 'sh', path })
  return r ~= nil and r.ok
end

--- `rex` inside the inherited REX_BIN_DIR, when it is executable. Rex sets the variable in terminals
--- but not on the server itself.
---@return string?
local function env_rex()
  local dir = os.getenv('REX_BIN_DIR')
  if dir and dir ~= '' and is_executable(dir .. '/rex') then
    return dir .. '/rex'
  end
end

--- PATH and CODE_HOME as your interactive login shell sees them (.zshenv, .zprofile and .zshrc).
--- Resolved by starting `$SHELL -lic` once and cached in `JoJo.store` under `login_env`. Failures are not cached.
---@param refresh? boolean re-run the shell instead of using the cached value
---@return { path: string, code_home: string }?
local function login_env(refresh)
  local cached = JoJo.store:get('login_env')
  if cached ~= nil and not refresh then
    return cached
  end

  local path_mark, home_mark = '__JOJO_PATH__', '__JOJO_CODE_HOME__'
  -- interactive startup can print escape sequences, so fence values between markers
  local script = ('printf %%s "%s${PATH}%s%s${CODE_HOME}%s"'):format(path_mark, path_mark, home_mark, home_mark)
  local result, err = rex.exec({ os.getenv('SHELL') or '/bin/zsh', '-lic', script }, {
    stdin = '',
    stderr = false,
    timeout = 5,
  })

  local path = result and result.ok and result.stdout:match(path_mark .. '(.-)' .. path_mark)
  if not path or path == '' then
    rex.log(
      'warn',
      'jojo: could not read shell PATH (' .. tostring(err or (result and result.code)) .. '), using fallback'
    )
    return nil
  end

  local env = { path = path, code_home = result.stdout:match(home_mark .. '(.-)' .. home_mark) or '' }
  JoJo.store:set('login_env', env)
  return env
end

--- Locate the `rex` CLI: inherited REX_BIN_DIR, then the login PATH, then the app bundle on macOS.
function M.rex_bin(skip_login)
  local cached = JoJo.store:get('rex_bin')
  if cached then
    return cached
  end
  local found = env_rex()
  if found then
    JoJo.store:set('rex_bin', found)
    return found
  end
  local env = not skip_login and login_env()
  if env then
    local r = rex.exec({ '/bin/sh', '-c', 'PATH=$1; command -v rex', 'sh', env.path })
    found = r and r.ok and r.stdout:match('^(/[^\n]+)')
  end
  if not found and is_darwin() then
    local bundle = os.getenv('HOME')
      .. '/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex'
    if is_executable(bundle) then
      found = bundle
    end
  end
  if env then
    JoJo.store:set('rex_bin', found)
  end
  return found
end

--- Login PATH for other tools. The server may start with a minimal PATH.
function M.get_shell_path(refresh)
  if refresh then
    JoJo.store:set('rex_bin', nil)
  end
  local env = login_env(refresh)
  local path = env and env.path or os.getenv('PATH') or '/usr/bin:/bin'
  if not env and is_darwin() then
    path = '/opt/homebrew/bin:' .. path
  end
  -- Don't pay a second login timeout if this probe failed.
  local bin = M.rex_bin(not env)
  local dir = bin and bin:match('^(.*)/')
  if dir and not (':' .. path .. ':'):find(':' .. dir .. ':', 1, true) then
    path = dir .. ':' .. path
  end
  return path
end

--- Workspace root: inherited CODE_HOME, then the login shell's, then the platform default.
---@return string dir
function M.get_code_home()
  local inherited = os.getenv('CODE_HOME')
  if inherited and inherited ~= '' then
    return inherited
  end
  local env = login_env()
  if env and env.code_home ~= '' then
    return env.code_home
  end
  return os.getenv('HOME') .. (is_darwin() and '/Desktop/code' or '/code')
end

--- Run a server API call detached after a short delay.
--- Workaround for Rex macOS bug (#1573463677779181669): closing the rex.ui.pick palette
--- restores focus to the pre-palette pane after the action returns, undoing focus changes
--- and reopening a just-minimized focused float.
--- `rex.exec` always runs on the home server, so for a remote session (`ctx.server` set) the call needs
--- `-S <host>` or the home server rejects the remote session ID.
---@param ctx table action context (uses `session_id` and `server`)
---@param method string server API method name, e.g. 'session.focus_block'
---@param payload table JSON-serializable arguments table
---@param delay? number seconds to wait before calling, defaults to 0.15
function M.deferred_api_call(ctx, method, payload, delay)
  local argv = { '/bin/sh', '-c', 'sleep "$1" && shift && exec "$@"', 'jojo-deferred-api', tostring(delay or 0.15) }
  local bin = M.rex_bin()
  if not bin then
    error('jojo: rex CLI not found; set REX_BIN_DIR or add rex to your login PATH', 0)
  end
  argv[#argv + 1] = bin
  if ctx.server then
    argv[#argv + 1] = '-S'
    argv[#argv + 1] = ctx.server
  end
  for _, arg in ipairs({ 'api', 'call', '-s', ctx.session_id, method, rex.json.encode(payload) }) do
    argv[#argv + 1] = arg
  end
  rex.exec.start(argv, { detach = true })
end

--- This Mac app's client label (Settings > General > Client Info).
--- Read from the app's defaults, since actions run on the home server on the same Mac.
--- Always nil when the home server is not macOS.
---@return string? label
function M.app_label()
  if not is_darwin() then
    return nil
  end
  local r = rex.exec({ 'defaults', 'read', 'com.superlogical.rex', 'rex.client.label' })
  if r and r.ok then
    local label = r.stdout:gsub('%s+$', '')
    if label ~= '' then
      return label
    end
  end
end

--- This app's client id on the remote server `ctx.server`. `ctx.client_id` is its id on the home server.
--- `rex.call` goes to `ctx.server` inside an action for a remote session, so `client.list` lists the remote's clients.
---@param ctx table action context
---@return string? client_id
---@return string? err
function M.remote_client_id(ctx)
  if not is_darwin() then
    return nil, 'remote client actions are unsupported: client label discovery needs a macOS home server'
  end
  local label = M.app_label()
  if not label then
    return nil, 'set a client label in Settings > General > Client Info'
  end
  local res, err = rex.call('client.list')
  if not res then
    return nil, 'client.list failed: ' .. tostring(err)
  end
  for _, c in ipairs(res.clients or {}) do
    if c.info and c.info.kind == 'app' and c.info.label == label then
      return c.client_id
    end
  end
  return nil, ('app %q is not connected to %s'):format(label, ctx.server)
end

--- `rex.client.queue` that also works when the action targets a remote host.
--- Actions for a remote session run on the home server with `ctx.server` set, but queued client actions
--- resolve session/window ids against the home server ("not found on this server"). On a remote host this asks
--- the app's connection on that server via `client.perform` instead, which runs immediately rather than after
--- `run` returns. The remote path needs Remote Control turned on in the app.
--- Only needed for client actions whose args carry server-side ids, e.g. `session.select`.
---@param ctx table action context
---@param action string client action, e.g. 'session.select'
---@param args? table
function M.client_do(ctx, action, args)
  if not ctx.server then
    rex.client.queue(action, args)
    return
  end
  local client_id, err = M.remote_client_id(ctx)
  if not client_id then
    error('jojo: ' .. err, 0)
  end
  local _, perr = rex.call('client.perform', {
    client_id = client_id,
    action = action,
    args = args,
    timeout_ms = 5000,
  })
  if perr then
    error(('jojo: %s on %s failed: %s'):format(action, ctx.server, tostring(perr)), 0)
  end
end

---@class jojo.rex.run_hidden_opts
---@field cwd? string working directory, defaults to the current block's cwd
---@field timeout? number seconds to wait before stopping the command, defaults to 5

--- Run a command on the session's host via a non-interactive login shell, without showing a terminal.
--- Unlike `rex.exec`, this also works for remote sessions. On failure or timeout, show a log float.
---@param ctx table action context
---@param argv string[] program and its arguments
---@param opts? jojo.rex.run_hidden_opts
---@return boolean ok
function M.run_hidden(ctx, argv, opts)
  opts = opts or {}
  local title = table.concat(argv, ' ')
  local timeout = opts.timeout or 5
  local res, err = rex.exec.session(argv, { cwd = opts.cwd or M.get_cwd(ctx.block_id), timeout = timeout })
  if res and res.ok then
    return true
  end

  local status
  if not res then
    status = tostring(err)
  elseif res.timed_out then
    status = ('timed out after %ss'):format(timeout)
  else
    status = 'exit: ' .. tostring(res.code)
  end

  local output = res and res.output or ''
  local lines = JoJo.utils.split_lines((output:gsub('%s+$', '')))
  lines[#lines + 1] = ''
  lines[#lines + 1] = status
  JoJo.float.create_log('error', { title = title .. ' failed', message = lines, block_id = ctx.block_id })
  return false
end

return M
