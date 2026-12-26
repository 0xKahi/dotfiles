local directory = vim.fs.dirname(debug.getinfo(1, 'S').source:sub(2))
local evaluator = dofile(directory .. '/evaluator.lua')
io.stdout:write(evaluator.evaluate(io.stdin:read('*a')))
