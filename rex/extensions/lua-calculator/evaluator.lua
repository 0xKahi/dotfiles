-- Evaluates calculator input in a restricted environment.
-- Runaway loops are not handled here: the caller must enforce a hard process timeout.
local M = {}

local MAX_OUTPUT = 16 * 1024
local MAX_REP = 1024 * 1024
local MAX_DEPTH = 8
local LINE_WIDTH = 80
local TRUNCATED = '\n... (output truncated)'

local SAFE_GLOBALS = {
  'assert',
  'error',
  'ipairs',
  'next',
  'pairs',
  'pcall',
  'rawequal',
  'rawget',
  'rawset',
  'select',
  'setmetatable',
  'tonumber',
  'tostring',
  'type',
  'unpack',
  'xpcall',
}

local function copy(source)
  local result = {}
  for key, value in pairs(source or {}) do
    result[key] = value
  end
  return result
end

local function sorted_keys(value, skip)
  local keys = {}
  for key in next, value do
    if not skip(key) then
      keys[#keys + 1] = key
    end
  end
  table.sort(keys, function(a, b)
    if type(a) == type(b) and (type(a) == 'number' or type(a) == 'string') then
      return a < b
    end
    return type(a) < type(b)
  end)
  return keys
end

local function quote(value)
  return (string.format('%q', value):gsub('\\\n', '\\n'))
end

-- `budget` bounds the total work, so that shared subtables cannot expand exponentially.
local function pretty(value, depth, seen, budget)
  if type(value) ~= 'table' then
    local text = type(value) == 'string' and quote(value:sub(1, MAX_OUTPUT)) or tostring(value)
    budget.left = budget.left - #text
    return text
  end
  if seen[value] then
    return '<cycle>'
  end
  if depth >= MAX_DEPTH or budget.left <= 0 then
    return '{ ... }'
  end

  seen[value] = true
  local parts = {}
  local function add(prefix, item)
    budget.left = budget.left - #prefix - 2
    parts[#parts + 1] = prefix .. pretty(item, depth + 1, seen, budget)
  end

  local length = 0
  while rawget(value, length + 1) ~= nil and budget.left > 0 do
    length = length + 1
    add('', rawget(value, length))
  end
  local keys = sorted_keys(value, function(key)
    return type(key) == 'number' and key >= 1 and key <= length and key % 1 == 0
  end)
  for _, key in ipairs(keys) do
    if budget.left <= 0 then
      break
    end
    local name
    if type(key) == 'string' and key:match('^[%a_][%w_]*$') then
      name = key
    else
      name = '[' .. pretty(key, depth + 1, seen, budget) .. ']'
    end
    add(name .. ' = ', rawget(value, key))
  end
  if budget.left <= 0 then
    parts[#parts + 1] = '...'
  end
  seen[value] = nil

  if #parts == 0 then
    return '{}'
  end
  local inline = '{ ' .. table.concat(parts, ', ') .. ' }'
  if #inline <= LINE_WIDTH and not inline:find('\n', 1, true) then
    return inline
  end
  for index, part in ipairs(parts) do
    parts[index] = '  ' .. part:gsub('\n', '\n  ')
  end
  return '{\n' .. table.concat(parts, ',\n') .. '\n}'
end

local function display(value)
  if type(value) == 'string' then
    return value
  end
  return pretty(value, 0, {}, { left = MAX_OUTPUT })
end

local function new_output()
  local lines, size, truncated = {}, 0, false
  local output = {}

  function output.add(...)
    if truncated then
      return
    end
    local values = {}
    for index = 1, math.min(select('#', ...), MAX_OUTPUT) do
      values[index] = display((select(index, ...))):sub(1, MAX_OUTPUT + 1)
      if size + #values[index] > MAX_OUTPUT then
        break
      end
    end
    local line = table.concat(values, '\t')
    local room = MAX_OUTPUT - size
    if #line > room then
      line, truncated = line:sub(1, math.max(room, 0)), true
    end
    lines[#lines + 1] = line
    size = size + #line + 1
  end

  function output.text()
    return table.concat(lines, '\n') .. (truncated and TRUNCATED or '')
  end

  return output
end

local function safe_string_library()
  local library = copy(string)
  library.dump = nil
  library.rep = function(value, count, separator)
    local unit = #tostring(value) + #tostring(separator or '')
    if unit > 0 and tonumber(count) and tonumber(count) * unit > MAX_REP then
      error('string.rep result too large', 2)
    end
    return string.rep(value, count, separator)
  end
  return library
end

local function new_environment(output, string_library)
  local env = {}
  for _, name in ipairs(SAFE_GLOBALS) do
    env[name] = _G[name]
  end
  -- Math functions and constants are also available without the `math.` prefix.
  for name, value in pairs(math) do
    env[name] = value
  end
  env.math = copy(math)
  env.string = string_library
  env.table = copy(table)
  env.coroutine = copy(coroutine)
  env.bit = copy(bit)
  -- Only tables: the shared string metatable must stay out of reach.
  env.getmetatable = function(value)
    if type(value) == 'table' then
      return getmetatable(value)
    end
    return nil
  end
  env.print = function(...)
    if select('#', ...) == 0 then
      output.add('')
    else
      output.add(...)
    end
  end
  env._G = env
  return env
end

local function compile(source)
  return loadstring(source, '=input', 't')
end

-- Turns the final expression of `source` into a return statement.
local function compile_input(source)
  -- Lua reads a string or table on the line after `f(x)` as another call; here it is the final value.
  for position in source:gmatch('\n()%s*[{"\']') do
    local prefix, suffix = source:sub(1, position - 1), source:sub(position)
    if prefix:match('%)%s*$') and compile(prefix) then
      local rewritten = compile(prefix .. 'return ' .. suffix)
      if rewritten then
        return rewritten
      end
    end
  end

  local expression = compile('return ' .. source)
  if expression then
    return expression
  end

  local chunk, chunk_error = compile(source)
  -- Candidate expression starts, after each newline or semicolon; earliest (longest expression) first.
  for position in source:gmatch('[\n;]()') do
    local prefix, suffix = source:sub(1, position - 1), source:sub(position)
    -- In a valid chunk only a trailing call may be rewritten, never a continuation such as `- 1`.
    -- A prefix that still compiles with `@` appended ends inside a comment.
    if (not chunk or compile(suffix)) and suffix:match('%S') and not compile(prefix .. '@') then
      local rewritten = compile(prefix .. 'return ' .. suffix)
      if rewritten then
        return rewritten
      end
    end
  end

  return chunk, chunk_error
end

local function collect(...)
  return { n = select('#', ...), ... }
end

function M.evaluate(source_string)
  if type(source_string) ~= 'string' then
    return 'Error: source must be a string'
  end
  if source_string:byte(1) == 27 then
    return 'Error: bytecode is not allowed'
  end

  local chunk, compile_error = compile_input(source_string)
  if not chunk then
    return 'Syntax error: ' .. compile_error
  end

  local output = new_output()
  local string_library = safe_string_library()
  setfenv(chunk, new_environment(output, string_library))

  -- String methods (`("x"):rep(n)`) resolve through the shared metatable, so restrict it too.
  local string_metatable = getmetatable('')
  local original_index = string_metatable.__index
  string_metatable.__index = string_library
  local results = collect(pcall(chunk))
  string_metatable.__index = original_index

  if not results[1] then
    local ok, message = pcall(display, results[2])
    output.add('Error: ' .. (ok and message or 'unprintable error'))
  elseif results.n > 1 then
    output.add(unpack(results, 2, results.n))
  end

  return output.text()
end

return M
