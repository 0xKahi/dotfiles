-- Run: nvim --headless -u NONE -l rex/extensions/lua-calculator/evaluator_test.lua
local directory = debug.getinfo(1, 'S').source:sub(2):match('^(.*/)') or './'
local evaluator = dofile(directory .. 'evaluator.lua')

local failures, total = 0, 0

local function check(name, passed, actual)
  total = total + 1
  if not passed then
    failures = failures + 1
    io.stderr:write(string.format('FAIL %s: got %q\n', name, tostring(actual)))
  end
end

local function equals(source, expected)
  local actual = evaluator.evaluate(source)
  check(source, actual == expected, actual)
end

local function matches(source, pattern)
  local actual = evaluator.evaluate(source)
  check(source, actual:find(pattern) ~= nil, actual)
end

-- Expressions, statements and returns
equals('1 + 2', '3')
equals('(1 +\n 2) *\n 3', '9')
equals('local a = 2\nlocal b = 3\na * b', '6')
equals('local a = 2; a * 5', '10')
equals('local a = 2\n(a +\n 1) * 2', '6')
equals('local a = 2\n{\n  a,\n}', '{ 2 }')
equals('local a = 2\nmath.max(a, 7)', '7')
equals('local a = 10\nlocal b = a\n- 1', '')
equals('local a = 10\nlocal b = a\n- 1\nb', '9')
equals('local a = 1 -- note; print(a)', '')
equals('local s = [[\nprint(1)]]', '')
equals('local a = 1\na -- trailing', '1')
equals('local function f()\n  return 4\nend\nf()', '4')
equals('return 1, nil, "x"', '1\tnil\tx')
equals('nil', 'nil')
equals('x = 5', '')
equals('', '')
equals('-- only a comment', '')
equals('for i = 1, 2 do\n  print(i)\nend', '1\n2')
equals('print("a", 2)\n"done"', 'a\t2\ndone')
equals('print()', '')
equals('print(1)\n{ 2 }', '1\n{ 2 }')

-- Math aliases and formatting
equals('sqrt(16) + floor(pi) + math.abs(-1)', '8')
equals('{1, 2, 3}', '{ 1, 2, 3 }')
equals('{ b = 2, a = "x\\ny", [5] = true }', '{ [5] = true, a = "x\\ny", b = 2 }')
equals('{}', '{}')
equals('local t = {}\nt.self = t\nt', '{ self = <cycle> }')
matches('local t = {}\nfor i = 1, 50 do t[i] = i end\nt', '^{\n  1,\n  2,')

-- Errors
matches('1 +', '^Syntax error: input:1:')
matches('error("boom")', '^Error: .*boom$')
matches('local a = 1\nerror("boom")\nreturn a', '^Error: input:2: boom$')
matches('print(1)\nlocal x = nil\nx.y = 1', '^1\nError: input:3:')
equals('error({ code = 1 })', 'Error: { code = 1 }')
matches('\27LJ', 'bytecode')

-- Sandbox
for _, name in ipairs({
  'os',
  'io',
  'require',
  'vim',
  'debug',
  'package',
  'load',
  'loadstring',
  'loadfile',
  'dofile',
  'jit',
  'ffi',
  'getfenv',
  'setfenv',
  'collectgarbage',
  'newproxy',
  'module',
  'string.dump',
  '("").dump',
  'getmetatable("")',
  '_G.os',
}) do
  equals(name, 'nil')
end
equals('("ab"):rep(2)', 'abab')
matches('("a"):rep(1e9)', 'too large')
evaluator.evaluate('string.upper = nil\nmath.pi = 1\nleaked = 1')
equals('string.upper("a"), math.pi > 3, leaked', 'A\ttrue\tnil')
check('string metatable restored', getmetatable('').__index == string, 'modified')
check('host globals untouched', rawget(_G, 'leaked') == nil, rawget(_G, 'leaked'))

-- Output bounds
for _, source in ipairs({
  'for i = 1, 100000 do print("xxxxxxxxxx") end',
  'string.rep("x", 100000)',
  'local t = {}\nfor i = 1, 100000 do t[i] = i end\nt',
  'local t = { 1 }\nfor i = 1, 8 do t = { t, t, t, t, t, t, t, t, t, t } end\nt',
}) do
  local actual = evaluator.evaluate(source)
  check('bounded: ' .. source, #actual < 17000 and actual:find('output truncated', 1, true) ~= nil, #actual)
end

print(string.format('%d/%d passed', total - failures, total))
if failures > 0 then
  os.exit(1)
end
