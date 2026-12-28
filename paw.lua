-- The crate is a visual port. No logistics network, cargo or energy is involved.
local M = {}
local tau = 2 * math.pi

-- Centre of the lookout crate rim after passenger.py's deck transform.
-- Use the actual body frame, including its camera shift, even on curves.
local function hatch_offset(state)
  local a = state.body_frame * tau / 256
  local s, c = math.sin(a), math.cos(a)
  local offset = state.body_offset
  return offset[1] + 2.518*s - .08*c,
         offset[2] + 1 - (2.518*c + .08*s + 1.546)/math.sqrt(2)
end

function M.stop(state)
  local f = state.flight
  if f and f.sprite.valid then f.sprite.destroy() end
  state.flight, state.practice = nil, nil
end

function M.toggle(state)
  if state.practice then M.stop(state) return false end
  local driver = state.entity.get_driver()
  if not state.ready or not driver then return false end
  M.stop(state)
  state.practice = {driver=driver, surface=state.body_surface, next_tick=game.tick}
  return true
end

local function leg_ticks(speed)
  return math.max(4, math.min(10, math.floor(1/math.max(speed,.01))-1))
end

local function launch(state, target, pending)
  if state.flight or not state.ready then return false end
  local ox,oy = hatch_offset(state)
  local pos = state.entity.position
  local x,y = pos.x+ox,pos.y+oy
  local dx,dy = target.x-x, target.y-y
  -- Long curve connections can be more than six tiles from the crate.
  if dx*dx+dy*dy > (state.practice and 9 or 81) then return false end
  local speed = math.abs(state.entity.train.speed)
  local leg = leg_ticks(speed)
  if pending == false then
    -- Leave time to anticipate the next piece after a cold start.
    leg = math.floor(leg/2)
  end
  local sprite = rendering.draw_sprite{
    sprite="gromit-paw", surface=state.entity.surface, target={entity=state.entity,offset={ox,oy}},
    render_layer="higher-object-above", x_scale=.55, y_scale=.55
  }
  state.flight = {sprite=sprite, start=game.tick, leg=leg, x=x, y=y,
                  tx=target.x, ty=target.y, surface=state.body_surface,
                  driver=state.entity.get_driver(), pending=pending}
  return true
end

-- The front wheel crossing the current joint makes the last rail eligible.
-- Predict only the shared connection. Steering and terrain stay in try_lay.
function M.approach(state, joint, connection)
  local engine = state.entity
  local speed = engine.train.speed
  local pos = engine.position
  local dx,dy = joint.x-pos.x, joint.y-pos.y
  local reach = engine.prototype.joint_distance*.5 + speed*leg_ticks(speed)
  if dx*dx+dy*dy <= reach*reach then launch(state, connection, true) end
end

function M.placed(state, connection)
  if state.practice then return end
  local f = state.flight
  if not f then
    -- No approach time at a standing start. Never hold up the train.
    launch(state, connection, false)
  elseif f.pending and f.sprite.valid and f.tx==connection.x and f.ty==connection.y then
    f.pending = false
    f.start = game.tick-f.leg
    f.sprite.target = connection
    f.sprite.x_scale, f.sprite.y_scale = 1.2,1.2
  end
end

function M.update(state)
  local practice, f = state.practice, state.flight
  if not practice and not f then return end
  local engine = state.entity
  if not state.ready or (practice and (practice.surface ~= state.body_surface
      or not practice.driver.valid or engine.get_driver() ~= practice.driver))
      or (f and (not f.sprite.valid or f.surface ~= state.body_surface
          or not f.driver or not f.driver.valid or engine.get_driver() ~= f.driver)) then
    M.stop(state)
    return
  end
  if not f then
    if game.tick >= practice.next_tick then
      local a = engine.orientation * tau
      local pos = engine.position
      local x,y = hatch_offset(state)
      local dx,dy = 4.25*math.sin(a)-x, -4.25*math.cos(a)-y
      local reach = math.min(1,2.95/math.sqrt(dx*dx+dy*dy))
      launch(state, {x=pos.x+x+dx*reach, y=pos.y+y+dy*reach})
    end
    return
  end

  local age = game.tick-f.start
  if age > 2*f.leg+1 then
    f.sprite.destroy()
    state.flight = nil
    if practice then practice.next_tick = game.tick+4 end
    return
  end
  -- One tick at the fixed work point. Recalculate the return endpoint every tick.
  local t = age/f.leg
  if age > f.leg then
    local ox,oy = hatch_offset(state)
    local pos = engine.position
    t = (2*f.leg+1-age)/f.leg
    if t == 1 then
      f.sprite.target = {f.tx,f.ty}
    else
      f.sprite.target = {entity=engine, offset={
        ox+(f.tx-pos.x-ox)*t, oy+(f.ty-pos.y-oy)*t - 1.8*t*(1-t)}}
    end
  else
    f.sprite.target = {f.x+(f.tx-f.x)*t, f.y+(f.ty-f.y)*t - 1.8*t*(1-t)}
  end
  local scale = math.min(1,.55+2*t)
  if age==f.leg and not f.pending and not practice then scale=1.2 end
  f.sprite.x_scale, f.sprite.y_scale = scale, scale
end

return M
