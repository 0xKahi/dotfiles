local root = rex.fs.script_dir()
local function style(fg, bg, bold)
  return rex.tui.style({ fg = fg, bg = bg or '#3B322B', bold = bold or false })
end
local brass = style('#EDD9A3', nil, true)
local muted = style('#B6A486')
local grille = style('#857257')
local lamp = style('#F07862', nil, true)
local glow = style('#FFA687', nil, true)
local amber = style('#E5B567', nil, true)
local success = style('#A9C88F', nil, true)
local ivory = style('#3B322B', '#EDD9A3', true)
local keycap = style('#F2E3BC', '#594B3E', true)
local low = style('green', '#191C15')
local mid = style('yellow', '#191C15')
local high = style('red', '#191C15')
local ink = style('#F2E3BC', '#191C15')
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
  local left = center('⏻', button_width)
  local middle = center(toggle, button_width)
  local right = center(c.copied and '✓' or '⧉', button_width)
  local pad = math.floor((f.width - control_width) / 2)
  local tail = f.width - control_width - pad
  local prefix = compact and (' '):rep(pad) or '│ ' .. ('⠶'):rep(pad - 3) .. ' '
  local suffix = compact and (' '):rep(tail) or ' ' .. ('⠶'):rep(tail - 3) .. ' │'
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
    c.copied and success or brass,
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

local spinner = { '⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏' }

local function busy(state)
  return state == 'loading' or state == 'transcribing'
end

local function shortcuts(f, row, active)
  local toggle = active and 'Pause' or 'Resume'
  local size = #' Space  y Copy c Clear q Quit' + #toggle
  if size + 3 > f.width - 2 then
    size = size - #toggle
    toggle = ''
  end
  local gap = (' '):rep(math.min(3, math.floor((f.width - 2 - size) / 3)))
  local pad = f.width - 2 - size - 3 * #gap
  f:print(
    1,
    row,
    grille,
    '│' .. (' '):rep(math.floor(pad / 2)),
    keycap,
    ' Space ',
    muted,
    toggle .. gap,
    keycap,
    ' y ',
    muted,
    'Copy' .. gap,
    keycap,
    ' c ',
    muted,
    'Clear' .. gap,
    keycap,
    ' q ',
    muted,
    'Quit',
    grille,
    (' '):rep(math.ceil(pad / 2)) .. '│'
  )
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
  local tick = c.tick or 0
  local seconds = c.seconds or 0
  local clock = ('%02d:%02d'):format(math.floor(seconds / 60), seconds % 60)
  local label = recording and '● REC' or state == 'paused' and 'Ⅱ PAUSED' or state:upper()
  local status_color = state == 'error' and lamp or amber
  if recording then
    status_color = seconds % 2 == 0 and lamp or glow
  end
  local compact = w < 36 or h < 9
  local n = compact and w or w - 8
  local compact_controls = compact and w >= control_width and h >= 3
  local rows = compact and h - (compact_controls and 2 or 1) or h - 8
  local function line(row, ...)
    f:print(1, row + 1, ...)
  end
  if compact then
    if c.copied and not compact_controls then
      line(0, success, rex.text.truncate('✓ Copied!  ' .. label .. ' ' .. clock, w))
    else
      line(0, status_color, rex.text.truncate(label .. ' ' .. clock .. '   Space y c q', w))
    end
  else
    line(0, grille, '╭' .. ('─'):rep(w - 2) .. '╮')
    local title = '  R A D I O'
    local room = w - width(title) - width(clock) - 5
    label = rex.text.truncate(label, room)
    local space = room - width(label)
    line(
      1,
      grille,
      '│',
      brass,
      title .. (' '):rep(space),
      status_color,
      label,
      brass,
      '  ' .. clock .. ' ',
      grille,
      '│'
    )
  end

  local message = c.error or c.text or ''
  local heading = 'TRANSCRIPT'
  local detail = ''
  if recording then
    heading = 'LIVE INPUT'
  elseif state == 'starting' then
    heading, message = 'MICROPHONE', 'Starting microphone…'
  elseif busy(state) then
    message = spinner[math.floor(tick / 2) % #spinner + 1]
      .. (state == 'loading' and ' Loading model…' or ' Transcribing…')
  elseif c.error then
    heading = 'ERROR'
  elseif message == '' then
    message = c.cleared and 'Transcript cleared. Space to record' or 'Press Space to record'
  else
    if c.counted_text ~= message then
      local count = 0
      for _ in message:gmatch('%S+') do
        count = count + 1
      end
      c.counted_text, c.word_count = message, count
    end
    detail = (' %d %s ─'):format(c.word_count, c.word_count == 1 and 'word' or 'words')
  end
  if not compact then
    local room = w - 9 - width(heading)
    if width(detail) >= room then
      detail = ''
    end
    line(
      2,
      grille,
      '│ ╭─ ',
      muted,
      heading,
      grille,
      ' ' .. ('─'):rep(room - width(detail)) .. detail .. '╮ │'
    )
  end
  local lines = recording and {} or rex.text.wrap(message, n)
  local centered = not c.error and (busy(state) or state == 'starting' or not c.text or c.text == '')
  c.max_scroll = math.max(0, #lines - rows)
  c.scroll = math.min(c.scroll or 0, c.max_scroll)
  local top = c.max_scroll + 1 - c.scroll
  if centered and #lines < rows then
    top = 1 - math.floor((rows - #lines) / 2)
  end
  if recording then
    wave(f, compact and 1 or 5, compact and 2 or 4, c.bars, n, rows)
    if not compact then
      for i = 1, rows do
        f:print(1, i + 3, grille, '│ │', ink, ' ')
        f:print(w - 3, i + 3, ink, ' ', grille, '│ │')
      end
    end
  else
    for i = 1, rows do
      local s = lines[top + i - 1] or ''
      s = centered and center(s, n) or s .. (' '):rep(math.max(0, n - width(s)))
      if compact then
        line(i, ink, s)
      else
        line(i + 2, grille, '│ │', ink, ' ' .. s .. ' ', grille, '│ │')
      end
    end
  end
  if compact then
    if compact_controls then
      controls(c, f, h, true)
    end
    return
  end
  line(h - 5, grille, '│ ╰' .. ('─'):rep(w - 6) .. '╯ │')
  controls(c, f, h - 3, false)
  shortcuts(f, h - 2, c.command == 'record')
  local info = 'COHERE · NANO'
  if c.copied then
    info = '✓ Copied!'
  elseif c.max_scroll > 0 then
    info = ('↑ k  ↓ j   %d–%d / %d'):format(top, top + rows - 1, #lines)
  end
  line(h - 2, grille, '│', c.copied and success or muted, center(info, w - 2), grille, '│')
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
    -- Advance the spinner at 10 fps without waking a paused display.
    if busy(c.status) and c.tick % 2 == 0 then
      b:redraw()
    end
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
    c.counted_text = nil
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

rex.block_type({
  name = 'dev.kahi.radio',
  title = 'Radio',
  create = create,
  draw = draw,
  close = function(b)
    send(b.cache, 'quit')
  end,
  methods = {
    toggle = { title = 'Pause or resume recording', keys = 'space', run = keys.space },
    clear_transcript = { title = 'Clear transcript', keys = 'c', run = keys.c },
    copy_transcript = { title = 'Copy transcript', keys = 'y', run = keys.y },
    scroll_up = { title = 'Scroll up', keys = { 'up', 'k' }, run = keys.up },
    scroll_down = { title = 'Scroll down', keys = { 'down', 'j' }, run = keys.down },
    quit = { title = 'Quit Radio', keys = 'q', run = keys.q },
  },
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
