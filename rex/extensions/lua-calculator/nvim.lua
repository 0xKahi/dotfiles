local api = vim.api
local directory = vim.fs.dirname(debug.getinfo(1, 'S').source:sub(2))
local state = vim.fn.stdpath('state') .. '/rex-calculator'
local scratch = state .. '/scratch.lua'

local function setup()
  local input = api.nvim_create_buf(false, true)
  local editor = api.nvim_get_current_win()
  api.nvim_win_set_buf(editor, input)
  vim.bo.filetype = 'lua'
  vim.wo.winbar = ' Lua Calculator%=%#Comment#Enter run   Space-y copy   Space-c clear   q close '
  if vim.fn.filereadable(scratch) == 1 then
    api.nvim_buf_set_lines(input, 0, -1, false, vim.fn.readfile(scratch))
    vim.cmd('normal! G$')
  end
  local initial_tick = api.nvim_buf_get_changedtick(input)

  local output = api.nvim_create_buf(false, true)
  local panel = api.nvim_open_win(output, false, { split = 'below', win = editor })
  vim.wo[panel].winbar = ' Output'
  vim.wo[panel].relativenumber = false
  vim.wo[panel].number = false
  vim.wo[panel].winfixheight = true
  vim.bo[output].modifiable = false
  local function resize()
    if api.nvim_win_is_valid(panel) then
      api.nvim_win_set_height(panel, math.max(1, math.floor(vim.o.lines * 0.18)))
    end
  end
  resize()
  api.nvim_create_autocmd('VimResized', { callback = resize })

  local function render(text)
    vim.bo[output].modifiable = true
    api.nvim_buf_set_lines(output, 0, -1, false, vim.split(text, '\n', { plain = true }))
    vim.bo[output].modifiable = false
    api.nvim_win_set_cursor(panel, { 1, 0 })
  end

  local function lines()
    return api.nvim_buf_get_lines(input, 0, -1, false)
  end

  -- Ignore late callbacks when more typing or a manual run supersedes a job.
  local generation, job = 0, nil
  local function cancel()
    generation = generation + 1
    if job then
      job:kill(9)
      job = nil
    end
  end

  local function evaluate(delay, selection)
    cancel()
    local current = generation
    vim.defer_fn(function()
      if current ~= generation then
        return
      end
      local source = table.concat(selection or lines(), '\n')
      if not source:find('%S') then
        render('')
        return
      end
      local command = { vim.v.progpath, '--headless', '-u', 'NONE', '-i', 'NONE', '-l', directory .. '/worker.lua' }
      job = vim.system(
        command,
        { stdin = source },
        vim.schedule_wrap(function(result)
          if current ~= generation then
            return
          end
          job = nil
          render(result.code == 0 and result.stdout or ('Evaluation failed: ' .. result.stderr))
        end)
      )
      vim.defer_fn(function()
        if current == generation and job then
          cancel()
          render('Evaluation timed out (1 second)')
        end
      end, 1000)
    end, delay)
  end

  api.nvim_create_autocmd({ 'TextChanged', 'TextChangedI', 'TextChangedP' }, {
    buffer = input,
    callback = function()
      evaluate(150)
    end,
  })
  api.nvim_create_autocmd('VimLeavePre', {
    callback = function()
      cancel()
      if api.nvim_buf_is_loaded(input) and api.nvim_buf_get_changedtick(input) ~= initial_tick then
        vim.fn.mkdir(state, 'p', 448)
        vim.fn.writefile(lines(), scratch)
      end
    end,
  })
  api.nvim_create_autocmd('WinClosed', {
    pattern = { tostring(editor), tostring(panel) },
    once = true,
    callback = vim.schedule_wrap(function()
      vim.cmd('qa')
    end),
  })

  local function map(key, action)
    for _, buf in ipairs({ input, output }) do
      vim.keymap.set('n', key, action, { buffer = buf })
    end
  end

  map('q', '<Cmd>qa<CR>')
  map('<leader>y', function()
    local text = table.concat(api.nvim_buf_get_lines(output, 0, -1, false), '\n')
    vim.fn.setreg('"', text)
    if vim.fn.has('clipboard') == 1 then
      vim.fn.setreg('+', text)
    end
  end)
  map('<leader>c', function()
    api.nvim_set_current_win(editor)
    api.nvim_buf_set_lines(input, 0, -1, false, { '' })
    evaluate(0)
  end)
  map('<CR>', function()
    evaluate(0)
  end)
  vim.keymap.set('x', '<CR>', function()
    local selected = vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = vim.fn.mode() })
    vim.cmd('normal! ' .. vim.keycode('<Esc>'))
    evaluate(0, selected)
  end, { buffer = input })
  evaluate(0)
end

setup()
