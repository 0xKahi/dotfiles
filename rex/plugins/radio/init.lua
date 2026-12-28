local root = rex.fs.script_dir()
local function style(fg, bg, bold)
  return rex.tui.style({ fg = fg, bg = bg or '#382A24', bold = bold or false })
end
local brass = style('#E9C587', nil, true)
local grille = style('#9A7660')
local lamp = style('#FF785D', nil, true)
local ivory = style('#382A24', '#E6CDA5', true)
local low = style('green', '#191C14')
local mid = style('yellow', '#191C14')
local high = style('red', '#191C14')
local ink = style('#EBD9A7', '#191C14')
local width = rex.text.width
local function center(s, n)
  local pad = math.max(0, n - width(s))
  return (' '):rep(math.floor(pad / 2)) .. s .. (' '):rep(math.ceil(pad / 2))
end

-- Cumulative Braille masks from the top of each half-cell.
local left_dots = { [0] = 0, 1, 3, 7, 71 }
local right_dots = { [0] = 0, 8, 24, 56, 184 }

local function wave(f, x, y, digits, n, rows)
  local samples = math.min(n * 2, 80)
  digits = (('0'):rep(samples) .. digits):sub(-samples)
  local radius = rows * 2
  local heights = {}
  for i = 1, n * 2 do
    local index = math.ceil(i * samples / (n * 2))
    heights[i] = math.ceil(tonumber(digits:sub(index, index)) * radius / 9)
  end

  for row = 1, rows do
    -- Mirror around the dot-level midpoint, even when it splits a cell.
    local center = radius - (row - 1) * 4
    -- A terminal cell has one foreground, so color the entire row by its midpoint.
    local level = rows <= 2 and 0 or math.abs(center - 2) / radius
    local color = level > 2 / 3 and high or level > 1 / 3 and mid or low
    local function fill(dots, extent)
      -- Keep the dot just above the midpoint lit even during silence.
      local first = math.max(0, math.min(4, center - math.max(1, extent)))
      local last = math.max(0, math.min(4, center + extent))
      return dots[last] - dots[first]
    end
    local bars = {}
    for i = 1, n do
      local a, b = heights[i * 2 - 1], heights[i * 2]
      bars[i] = utf8.char(0x2800 + fill(left_dots, a) + fill(right_dots, b))
    end
    f:print(x, y + row - 1, color, table.concat(bars))
  end
end

local button_width = 5
local control_width = 3 * button_width + 2

local function controls(c, f, row, compact)
  local toggle = c.command == 'record' and 'Ⅱ' or '▶'
  local left, middle, right = center('↩', button_width), center(toggle, button_width), center('⧉', button_width)
  local span = control_width
  local pad = math.floor((f.width - span) / 2)
  local prefix, suffix = (' '):rep(pad), (' '):rep(f.width - span - pad)
  if not compact then
    prefix = '│ ' .. ('░'):rep(pad - 3) .. ' '
    suffix = ' ' .. ('░'):rep(f.width - span - pad - 3) .. ' │'
  end
  f:print(
    1,
    row,
    grille,
    prefix,
    brass,
    left,
    grille,
    ' ',
    ivory,
    middle,
    grille,
    ' ',
    c.copied and ivory or brass,
    right,
    grille,
    suffix
  )

  -- Rex reports mouse positions in the same one-based cells as f:print.
  local x = pad + 1
  c.button_row, c.buttons = row, {}
  local function button(label, key)
    table.insert(c.buttons, { first = x, last = x + width(label) - 1, key = key })
    x = x + width(label) + 1
  end
  button(left, 'q')
  button(middle, 'space')
  button(right, 'y')
end

local function draw(b, f)
  local c = b.cache
  c.button_row = nil
  local w, h = f.width, f.height
  if w < 1 or h < 1 then
    return
  end
  local state = c.status or 'starting'
  local recording = state == 'recording'
  local seconds = c.seconds or 0
  local clock = ('%02d:%02d'):format(math.floor(seconds / 60), seconds % 60)
  local label = c.copied and 'COPIED' or recording and '● REC' or state:upper()
  local compact = w < 36 or h < 9
  local n = compact and w or w - 8
  local compact_controls = compact and w >= control_width and h >= 3
  local rows = compact and h - (compact_controls and 2 or 1) or h - 8
  local function line(row, ...)
    f:print(1, row + 1, ...)
  end
  if compact then
    line(0, lamp, rex.text.truncate(label .. ' ' .. clock .. '   Space y c q', w))
  else
    line(0, grille, '╭' .. ('─'):rep(w - 2) .. '╮')
    line(
      1,
      brass,
      '│  R A D I O' .. (' '):rep(math.max(0, w - 16 - width(clock) - width(label))),
      recording and lamp or brass,
      label,
      brass,
      '  ' .. clock .. ' │'
    )
    line(2, brass, '│ ╭' .. ('─'):rep(w - 6) .. '╮ │')
  end
  local message = c.error or c.text or ''
  if state == 'starting' then
    message = 'Starting microphone…'
  elseif state == 'transcribing' or state == 'loading' then
    message = 'Transcribing…'
  elseif message == '' then
    message = c.cleared and 'Transcript cleared.' or 'No speech detected.'
  end
  local lines = recording and {} or rex.text.wrap(message, n)
  c.max_scroll = math.max(0, #lines - rows)
  c.scroll = math.min(c.scroll or 0, c.max_scroll)
  local top = c.max_scroll + 1 - c.scroll
  if recording then
    wave(f, compact and 1 or 5, compact and 2 or 4, c.bars, n, rows)
    if not compact then
      for i = 1, rows do
        f:print(1, i + 3, brass, '│ │', ink, ' ')
        f:print(w - 3, i + 3, ink, ' ', brass, '│ │')
      end
    end
  else
    for i = 1, rows do
      local s = lines[top + i - 1] or ''
      s = s .. (' '):rep(math.max(0, n - width(s)))
      if compact then
        line(i, ink, s)
      else
        line(i + 2, brass, '│ │', ink, ' ' .. s .. ' ', brass, '│ │')
      end
    end
  end
  if compact then
    if compact_controls then
      controls(c, f, h, true)
    end
    return
  end
  line(h - 5, brass, '│ ╰' .. ('─'):rep(w - 6) .. '╯ │')
  controls(c, f, h - 3, false)
  local toggle = c.command == 'record' and 'Pause' or 'Resume'
  local keys = 'Space ' .. toggle .. '   y Copy   c Clear   q Quit'
  if width(keys) > w - 2 then
    keys = 'Space  y Copy  c Clear  q Quit'
  end
  line(h - 3, brass, '│' .. center(keys, w - 2) .. '│')
  local info = not recording and #lines > rows and '↑ k   ↓ j   Scroll' or 'COHERE  •  NANO'
  line(h - 2, grille, '│' .. center(info, w - 2) .. '│')
  line(h - 1, grille, '╰' .. ('─'):rep(w - 2) .. '╯')
end

local function send(c, command)
  c.command = command
  if c.dir and rex.fs.exists(c.dir) then
    rex.fs.write(c.dir .. '/control', command)
  end
end

local function poll(b)
  local c = b.cache
  if c.command == 'quit' then
    return
  end
  c.tick = c.tick + 1
  if c.tick % 40 == 0 then
    send(c, c.command)
  end
  if c.cleared and rex.fs.exists(c.dir .. '/clear') then
    return
  end
  local data = rex.fs.read(c.dir .. '/status')
  if not data then
    if c.tick > 200 or not rex.fs.exists(c.dir) then
      c.status, c.error = 'error', 'Audio engine unavailable. Close and reopen Radio.'
      send(c, 'quit')
      b:redraw()
    end
    return
  end
  if data == c.last then
    return
  end
  c.last = data
  local state, seconds, bars, body = data:match('^(%a+)\n(%d+)\n(%d*)\n(.*)$')
  if not state then
    return
  end
  c.status, c.seconds, c.bars = state, tonumber(seconds), bars
  if state == 'error' then
    c.error = body
  else
    c.text = body
    if body ~= '' then
      c.cleared = false
    end
  end
  b:redraw()
end

local function create(b)
  local c = b.cache
  -- A restored pane never silently reopens the microphone. Keep text out of snapshots.
  c.command = b.state.opened and 'pause' or 'record'
  b.state.opened = true
  local result, err = rex.exec({
    root .. '/.venv/bin/python',
    root .. '/launch.py',
    c.command,
    rex.settings.language or 'auto',
  })
  if not result or not result.ok then
    c.status, c.error = 'error', err or result.stderr
    return
  end
  c.dir, c.tick = result.stdout:match('^([^\n]+)'), 0
  b:every(0.05, function()
    poll(b)
  end)
end

local function copy_transcript(b)
  local text = b.cache.text
  if not text or not text:find('%S') then
    return false
  end
  b:copy(text)
  return true
end

local keys = {
  space = function(b)
    local c = b.cache
    if c.error then
      return
    end
    c.copied, c.scroll = false, 0
    send(c, c.command == 'record' and 'pause' or 'record')
    b:redraw()
  end,
  c = function(b)
    local c = b.cache
    if c.error or not c.dir then
      return
    end
    rex.fs.write(c.dir .. '/clear', 'clear')
    c.text, c.last, c.copied, c.scroll, c.cleared = '', nil, false, 0, true
    b:redraw()
  end,
  y = function(b)
    local c = b.cache
    if copy_transcript(b) then
      c.copied = true
      b:redraw()
      b:after(1.2, function()
        c.copied = false
        b:redraw()
      end)
    end
  end,
  up = function(b)
    local c = b.cache
    c.scroll = math.min((c.scroll or 0) + 1, c.max_scroll or 0)
    b:redraw()
  end,
  down = function(b)
    local c = b.cache
    c.scroll = math.max((c.scroll or 0) - 1, 0)
    b:redraw()
  end,
  q = function(b)
    local c = b.cache
    if c.closing then
      return
    end
    if not rex.settings.copy_on_quit or not copy_transcript(b) then
      b:close()
      return
    end
    -- Let Rex deliver the clipboard update before removing the pane.
    c.closing = true
    send(c, 'quit')
    b:after(0.15, function()
      b:close()
    end)
  end,
}

keys.j = keys.down
keys.k = keys.up

rex.block_type({
  name = 'dev.kahi.radio',
  title = 'Radio',
  create = create,
  draw = draw,
  close = function(b)
    send(b.cache, 'quit')
  end,
  keys = keys,
  on = {
    mouse = function(b, event)
      local c = b.cache
      if event.kind ~= 'press' or event.button ~= 'left' or event.y ~= c.button_row then
        return
      end
      for _, button in ipairs(c.buttons) do
        if event.x >= button.first and event.x <= button.last then
          keys[button.key](b)
          return
        end
      end
    end,
  },
})
