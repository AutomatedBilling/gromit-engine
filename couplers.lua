-- A sprite per connected end, anchored to the engine so interpolation follows it.
local M = {}
local paw = require("paw")
local front, back = defines.rail_direction.front, defines.rail_direction.back
local tau = 2 * math.pi
local function register(train)
  for _, movers in pairs(train.locomotives) do
    for _, engine in pairs(movers) do
      if engine.name == "gromit-engine" then
        local id = engine.unit_number
        storage.handcars[id] = storage.handcars[id] or {entity = engine}
      end
    end
  end
end

function M.train_created(event)
  if storage.handcars and event.train.valid then register(event.train) end
end

function M.rescan()
  storage.handcars = storage.handcars or {}
  for _, train in pairs(game.train_manager.get_trains{}) do register(train) end
end

local function joint(car, side)
  local angle = car.orientation * tau
  local radius = car.prototype.joint_distance * (side == front and 0.5 or -0.5)
  return math.sin(angle)*radius, -math.cos(angle)*radius
end

local function clear(state, side)
  local end_state = state[side]
  if end_state then
    end_state.sprite.destroy()
    if end_state.mate then end_state.mate.destroy() end
    state[side] = nil
  end
end

local function update_end(state, side)
  local engine = state.entity
  local neighbor, other_side = engine.get_connected_rolling_stock(side)
  if not neighbor then
    clear(state, side)
    return
  end
  local current = state[side]
  if current and current.sprite.valid and (not current.mate or current.mate.valid)
      and current.neighbor == neighbor
      and current.heading == engine.orientation and current.other == neighbor.orientation
      and current.other_side == other_side and current.surface == engine.surface.index then
    return
  end

  local x,y = joint(engine, side)
  local nx,ny = joint(neighbor, other_side)
  local p,q = engine.position, neighbor.position
  local dx,dy = q.x + nx - p.x - x, q.y + ny - p.y - y
  -- Invert the sprite camera's 45-degree projection. Frame zero points south.
  local index = math.floor(math.atan2(-dx,dy*math.sqrt(2))*256/tau + 0.5) % 256
  local name = "gromit-coupler-" .. index
  local target = {entity=engine, offset={x,y-.25}}
  if not current or not current.sprite.valid or current.surface ~= engine.surface.index then
    clear(state, side)
    current = {sprite=rendering.draw_sprite{
      sprite=name, surface=engine.surface, target=target, render_layer="object-under"
    }}
    state[side] = current
  else
    if current.index ~= index then current.sprite.sprite = name end
    if current.heading ~= engine.orientation then current.sprite.target = target end
  end
  -- A wagon can leave its end of the gap exposed in end-on views.
  -- Complete the span underneath the stock. A second Gromit supplies its own half.
  if current.mate and (not current.mate.valid or current.neighbor ~= neighbor
                        or current.surface ~= engine.surface.index) then
    current.mate.destroy()
    current.mate = nil
  end
  if neighbor.name ~= "gromit-engine" then
    local opposite = "gromit-coupler-" .. ((index + 128) % 256)
    local anchor = {entity=neighbor, offset={nx,ny-.25}}
    if not current.mate then
      current.mate = rendering.draw_sprite{
        sprite=opposite, surface=neighbor.surface, target=anchor, render_layer="object-under"
      }
    else
      if current.index ~= index then current.mate.sprite = opposite end
      if current.other ~= neighbor.orientation or current.other_side ~= other_side then
        current.mate.target = anchor
      end
    end
  end
  current.index, current.neighbor, current.other_side = index, neighbor, other_side
  current.heading, current.other = engine.orientation, neighbor.orientation
  current.surface = engine.surface.index
end

function M.update(update_body)
  -- Also initialize saves created before couplers were split from the bogies.
  if not storage.handcars then M.rescan() end
  for id, state in pairs(storage.handcars) do
    if state.entity.valid then
      update_body(state)
      update_end(state, front)
      update_end(state, back)
    else
      paw.stop(state)
      if state.body and state.body.valid then state.body.destroy() end
      clear(state, front)
      clear(state, back)
      storage.handcars[id] = nil
    end
  end
end

return M
