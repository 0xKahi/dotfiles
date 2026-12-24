local browser = rex.args.browser
local viewer = 'com.superlogical.viewer.file'

-- Viewers that were created but not yet found in the layout.
local pending = {}

-- Only promote a viewer split directly from this browser, not unrelated viewers.
local function is_preview(node, id)
  local split = node and node.split
  if not split then
    return false
  end
  return (split.before.block_id == browser and split.after.block_id == id)
    or is_preview(split.before, id)
    or is_preview(split.after, id)
end

-- The Mac app can leave a just-floated pane without keyboard focus even though the
-- server reports it focused. Refocusing it is then a no-op, so move focus away first.
local function refocus(id)
  rex.session.focus_block({ block_id = browser })
  rex.after(0.1, function()
    rex.session.focus_block({ block_id = id })
  end)
end

local function float_pending()
  if not next(pending) then
    return
  end
  for _, window in ipairs(rex.session.view({}).windows) do
    for _, layer in ipairs(window.layers) do
      for _, block in ipairs(layer.blocks or {}) do
        local id = block.block_id
        if pending[id] then
          pending[id] = nil
          if layer.kind == 'tiled' and is_preview(layer.layout, id) then
            local result, err = rex.session.float_block({ block_id = id, bounds = rex.args.bounds })
            if not result then
              error(err)
            end
            refocus(id)
          end
        end
      end
    end
  end
end

rex.on('block_created', function(_, ev)
  if ev.flavor == viewer then
    pending[ev.block_id] = true
    float_pending()
  end
end)

-- block_created can arrive before the viewer is in the layout, so check again when it changes.
rex.on('session_view_changed', float_pending)

rex.on('block_closed', function(_, ev)
  pending[ev.block_id] = nil
  if ev.block_id == browser then
    rex.stop()
  end
end)
