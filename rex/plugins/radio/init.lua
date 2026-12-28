local root = rex.fs.script_dir()
local function style(fg, bg, bold)
  return rex.tui.style({ fg = fg, bg = bg or '#382A24', bold = bold or false })
end
local brass = style('#E9C587', nil, true)
local grille = style('#9A7660')
local lamp = style('#FF785D', nil, true)
local ivory = style('#382A24', '#E6CDA5', true)
local glass = style('#F6BD60', '#191C14')
local ink = style('#EBD9A7', '#191C14')
local width = rex.text.width
local function center(s, n)
  local pad = math.max(0, n - width(s))
  return (' '):rep(math.floor(pad / 2)) .. s .. (' '):rep(math.ceil(pad / 2))
end

local function wave(digits, n, y, radius)
  local bars = {}
  local samples = math.min(n, 80)
  digits = (('0'):rep(samples) .. digits):sub(-samples)
  for i = 1, n do
    local index = math.ceil(i * samples / n)
    local level = tonumber(digits:sub(index, index)) * radius / 9
    local delta = level - math.abs(y)
    bars[i] = delta >= 0.5 and '█' or delta > -0.5 and (y == 0 and '─' or y < 0 and '▄' or '▀') or ' '
  end
  return table.concat(bars)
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
  for i = 1, rows do
    local s = lines[top + i - 1] or ''
    if recording then
      s = wave(c.bars, n, i - math.ceil(rows / 2), math.floor(rows / 2))
    else
      s = s .. (' '):rep(math.max(0, n - width(s)))
    end
    if compact then
      line(i, recording and glass or ink, s)
    else
      line(i + 2, brass, '│ │', recording and glass or ink, ' ' .. s .. ' ', brass, '│ │')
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
  local result, err = rex.exec({ root .. '/.venv/bin/python', root .. '/launch.py', c.command })
  if not result or not result.ok then
    c.status, c.error = 'error', err or result.stderr
    return
  end
  c.dir, c.tick = result.stdout:match('^([^\n]+)'), 0
  b:every(0.05, function()
    poll(b)
  end)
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
    if c.text and c.text ~= '' then
      b:copy(c.text)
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
    b:close()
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
