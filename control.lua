local ENGINE = "gromit-engine"
local couplers = require("couplers")
local paw = require("paw")
local CYCLE_INPUT = "gromit-engine-cycle-mode"
local RAIL_PLANNER = "rail"
-- Place the next rail only when the rail under the front of the train has no rail ahead.
-- A straight rail is 2 tiles, so this keeps the new piece at the nose instead of several rails out.
local LOOKAHEAD = 0
local NOTICE_COOLDOWN = 90

local MODE_OFF = "off"
local MODE_LAY = "lay"
local MODE_GHOST = "ghost"

local NEXT_MODE = {
  [MODE_OFF] = MODE_LAY,
  [MODE_LAY] = MODE_GHOST,
  [MODE_GHOST] = MODE_OFF,
}

local MODE_TEXT = {
  [MODE_OFF] = { "gromit-engine.mode-off" },
  [MODE_LAY] = { "gromit-engine.mode-lay" },
  [MODE_GHOST] = { "gromit-engine.mode-ghost" },
}

local function ensure_storage()
  storage.modes = storage.modes or {}
  storage.notices = storage.notices or {}
  storage.footprints = storage.footprints or {}
end

local function engine_key(entity)
  return entity.unit_number
end

local function get_mode(entity)
  ensure_storage()
  return storage.modes[engine_key(entity)] or MODE_OFF
end

local function set_mode(entity, mode)
  ensure_storage()
  local state = storage.handcars and storage.handcars[entity.unit_number]
  if state then paw.stop(state) end
  storage.modes[engine_key(entity)] = mode
end

local function clear_mode(entity)
  if not (entity and entity.valid and entity.unit_number) then
    return
  end
  ensure_storage()
  storage.modes[engine_key(entity)] = nil
  storage.notices[engine_key(entity)] = nil
end

local function driven_engine(player)
  local vehicle = player.vehicle
  if not (vehicle and vehicle.valid and vehicle.name == ENGINE) then
    return nil
  end

  local driver = vehicle.get_driver()
  if driver == player then
    return vehicle
  end
  if driver and driver.object_name == "LuaEntity" and player.character and driver == player.character then
    return vehicle
  end
  -- Seated in the engine cab. Wagons do not count.
  if player.vehicle == vehicle then
    return vehicle
  end
  return nil
end

local function show_mode(player, mode)
  player.create_local_flying_text{
    text = MODE_TEXT[mode],
    position = player.position,
    time_to_live = 90,
  }
end

local function notice(player, engine, key)
  ensure_storage()
  local id = engine_key(engine)
  local last = storage.notices[id]
  if last and last.key == key and (game.tick - last.tick) < NOTICE_COOLDOWN then
    return
  end
  storage.notices[id] = { key = key, tick = game.tick }
  player.create_local_flying_text{
    text = { "gromit-engine." .. key },
    position = player.position,
    time_to_live = 90,
  }
end

local function cycle_mode(player)
  local engine = driven_engine(player)
  if not engine then
    return
  end

  local mode = NEXT_MODE[get_mode(engine)] or MODE_OFF
  set_mode(engine, mode)
  show_mode(player, mode)
end

local function cargo_item_count(train, item_name)
  local count = 0
  for _, wagon in pairs(train.cargo_wagons) do
    if wagon.valid then
      local inventory = wagon.get_inventory(defines.inventory.cargo_wagon)
      if inventory then
        count = count + inventory.get_item_count(item_name)
      end
    end
  end
  return count
end

local function remove_cargo_items(train, item_name, count)
  local remaining = count
  for _, wagon in pairs(train.cargo_wagons) do
    if remaining <= 0 then
      break
    end
    if wagon.valid then
      local inventory = wagon.get_inventory(defines.inventory.cargo_wagon)
      if inventory then
        remaining = remaining - inventory.remove{ name = item_name, count = remaining }
      end
    end
  end
  return remaining == 0
end

local function rail_cost(entity_name)
  local items = prototypes.entity[entity_name].items_to_place_this
  local count = 0
  if items then
    for _, item in pairs(items) do
      if item.name == RAIL_PLANNER then
        count = count + (item.count or 1)
      end
    end
  end
  if count > 0 then
    return count
  end
  return 1
end

local function wants_forward_lay(train)
  if not train.manual_mode then
    return false
  end
  if train.speed < 0 then
    return false
  end

  local acceleration = train.riding_state.acceleration
  if acceleration == defines.riding.acceleration.reversing then
    return false
  end
  if train.speed > 0 then
    return true
  end
  return acceleration == defines.riding.acceleration.accelerating
end

local function open_end_ahead(train)
  local rail_end = train.get_rail_end(defines.rail_direction.front)
  if not rail_end then
    return nil
  end

  local distance = 0
  while true do
    local ahead = rail_end.make_copy()
    if not ahead.move_natural() then
      if distance <= LOOKAHEAD then
        return rail_end
      end
      return nil
    end

    distance = distance + (ahead.rail.rail_length or 2)
    if distance > LOOKAHEAD then
      -- The second and third results are for visual anticipation only.
      return nil, ahead, rail_end
    end
    rail_end = ahead
  end
end

-- Direction values increase clockwise. Left is one step counterclockwise.
local function turn_delta(train)
  local direction = train.riding_state.direction
  if direction == defines.riding.direction.left then
    return -1
  end
  if direction == defines.riding.direction.right then
    return 1
  end
  return 0
end

local RAIL_TYPES = {
  ["straight-rail"] = true,
  ["half-diagonal-rail"] = true,
  ["curved-rail-a"] = true,
  ["curved-rail-b"] = true,
  ["legacy-straight-rail"] = true,
  ["legacy-curved-rail"] = true,
}

local function map_position(position)
  return position.x or position[1], position.y or position[2]
end

local function can_place(surface, extension, force)
  return surface.can_place_entity{
    name = extension.name,
    position = extension.position,
    direction = extension.direction,
    force = force,
    build_check_type = defines.build_check_type.manual,
  }
end

local function is_clearable(entity)
  if entity.type == "tree" then
    return true
  end
  return entity.type == "simple-entity" and entity.prototype.count_as_rock_for_filtered_deconstruction
end

local function is_ignored(entity, train)
  if entity.train and train and entity.train.id == train.id then
    return true
  end
  local ignored = {
    character = true,
    fish = true,
    ["item-entity"] = true,
    particle = true,
    projectile = true,
    explosion = true,
    smoke = true,
    sticker = true,
    corpse = true,
    ["character-corpse"] = true,
  }
  return ignored[entity.type] == true
end

local function boxes_overlap(a, b)
  return a.left_top.x < b.right_bottom.x and b.left_top.x < a.right_bottom.x
    and a.left_top.y < b.right_bottom.y and b.left_top.y < a.right_bottom.y
end

local function tile_box(x, y)
  return { left_top = { x = x, y = y }, right_bottom = { x = x + 1, y = y + 1 } }
end

local function overlaps_tiles(entity, tiles)
  local box = entity.bounding_box
  for _, tile in ipairs(tiles) do
    if boxes_overlap(box, tile_box(tile.x, tile.y)) then
      return true
    end
  end
  return false
end

-- Tiles this rail piece covers. Measured once per shape, away from the player's base.
local function footprint_offsets(surface, extension)
  ensure_storage()
  local px, py = map_position(extension.position)
  local key = extension.name .. "/" .. tostring(extension.direction) .. "/" .. (math.floor(px) % 2) .. "/" .. (math.floor(py) % 2)
  local cached = storage.footprints[key]
  if cached then
    return cached
  end

  local origin_x = 100000 + (extension.direction * 40)
  local origin_y = 100000
  -- Rail collision follows the world grid, so the test piece has to sit on the same even/odd tiles.
  if (math.floor(origin_x) % 2) ~= (math.floor(px) % 2) then
    origin_x = origin_x + 1
  end
  if (math.floor(origin_y) % 2) ~= (math.floor(py) % 2) then
    origin_y = origin_y + 1
  end
  local pos = { x = origin_x + (px - math.floor(px)), y = origin_y + (py - math.floor(py)) }
  local pad = {}
  for x = origin_x - 8, origin_x + 8 do
    for y = origin_y - 8, origin_y + 8 do
      pad[#pad + 1] = { name = "landfill", position = { x, y } }
    end
  end
  surface.set_tiles(pad, false, false, false, false)
  for _, entity in pairs(surface.find_entities_filtered{ area = { { origin_x - 8, origin_y - 8 }, { origin_x + 9, origin_y + 9 } } }) do
    if entity.type ~= "character" then
      entity.destroy()
    end
  end

  local offsets = {}
  local ox, oy = math.floor(pos.x), math.floor(pos.y)
  for x = ox - 6, ox + 6 do
    for y = oy - 6, oy + 6 do
      surface.set_tiles({ { name = "water", position = { x, y } } }, false, false, false, false)
      local blocks = not surface.can_place_entity{
        name = extension.name,
        position = pos,
        direction = extension.direction,
        force = "player",
        build_check_type = defines.build_check_type.manual,
      }
      surface.set_tiles({ { name = "landfill", position = { x, y } } }, false, false, false, false)
      if blocks then
        offsets[#offsets + 1] = { x - ox, y - oy }
      end
    end
  end

  if #offsets > 0 then
    storage.footprints[key] = offsets
  end
  return offsets
end

local function footprint_tiles(surface, extension)
  local px, py = map_position(extension.position)
  local ox, oy = math.floor(px), math.floor(py)
  local tiles = {}
  for _, offset in ipairs(footprint_offsets(surface, extension)) do
    local x = ox + offset[1]
    local y = oy + offset[2]
    tiles[#tiles + 1] = { x = x, y = y }
  end
  return tiles
end

local function search_area(tiles)
  local min_x, min_y = tiles[1].x, tiles[1].y
  local max_x, max_y = min_x, min_y
  for _, tile in ipairs(tiles) do
    min_x = math.min(min_x, tile.x)
    min_y = math.min(min_y, tile.y)
    max_x = math.max(max_x, tile.x)
    max_y = math.max(max_y, tile.y)
  end
  return { { min_x - 3, min_y - 3 }, { max_x + 4, max_y + 4 } }
end

local function water_tiles(surface, tiles)
  local found = {}
  for _, tile in ipairs(tiles) do
    local ground = surface.get_tile(tile.x, tile.y)
    if ground.valid and ground.collides_with("water_tile") then
      found[#found + 1] = tile
    end
  end
  return found
end

local function is_hard_entity(entity, train)
  if not entity.valid or is_ignored(entity, train) or is_clearable(entity) or RAIL_TYPES[entity.type] then
    return false
  end
  if entity.type == "resource" then
    return false
  end
  if entity.type == "unit" or entity.type == "unit-spawner" or entity.type == "turret" or entity.type == "cliff" then
    return true
  end
  -- Built structures belong to a force. Neutral map features that are not cliffs are handled elsewhere.
  return entity.force and entity.force.name ~= "neutral"
end

local function hard_overlap(surface, tiles, train)
  for _, entity in pairs(surface.find_entities_filtered{ area = search_area(tiles) }) do
    if is_hard_entity(entity, train) and overlaps_tiles(entity, tiles) then
      return true
    end
  end
  return false
end

local function restore_parked(parked)
  for _, item in ipairs(parked) do
    if item.entity.valid then
      item.entity.teleport(item.position)
    end
  end
end

-- Which trees, rocks, and rails actually stop this piece. Water is filled only for the test.
local function classify_blockers(surface, extension, force, tiles, water)
  local candidates = {}
  for _, entity in pairs(surface.find_entities_filtered{ area = search_area(tiles) }) do
    if entity.valid and (is_clearable(entity) or RAIL_TYPES[entity.type]) then
      candidates[#candidates + 1] = entity
    end
  end

  local saved = {}
  local filled = {}
  for _, tile in ipairs(water) do
    saved[#saved + 1] = { name = surface.get_tile(tile.x, tile.y).name, position = { tile.x, tile.y } }
    filled[#filled + 1] = { name = "landfill", position = { tile.x, tile.y } }
  end
  if #filled > 0 then
    surface.set_tiles(filled, false, false, false, false)
  end

  local parked = {}
  for index, entity in ipairs(candidates) do
    if entity.valid then
      local position = entity.position
      if entity.teleport({ 120000 + index * 4, 120000 }) then
        parked[#parked + 1] = { entity = entity, position = position }
      end
    end
  end

  local clearable = {}
  local hard = not can_place(surface, extension, force)
  for _, item in ipairs(parked) do
    if item.entity.valid and item.entity.teleport(item.position) then
      if not can_place(surface, extension, force) then
        if is_clearable(item.entity) then
          clearable[#clearable + 1] = item.entity
        else
          hard = true
        end
        item.entity.teleport({ 120000, 120000 })
      end
    end
  end

  restore_parked(parked)
  if #saved > 0 then
    surface.set_tiles(saved, false, false, false, false)
  end
  return clearable, hard
end

local function place_landfill(surface, water)
  local tiles = {}
  for _, tile in ipairs(water) do
    tiles[#tiles + 1] = { name = "landfill", position = { tile.x, tile.y } }
  end
  surface.set_tiles(tiles, true, false, true, false)
end

local function next_extension(rail_end, delta)
  local want = (rail_end.location.direction + delta) % 16
  for _, extension in ipairs(rail_end.get_rail_extensions(RAIL_PLANNER)) do
    if extension.goal.direction == want then
      return extension
    end
  end
  return nil
end

local function try_lay(player, engine)
  local train = engine.train
  if not (train and wants_forward_lay(train)) then
    return
  end

  local state = storage.handcars[engine.unit_number]
  local rail_end, ahead, current = open_end_ahead(train)
  if not rail_end then
    if ahead and state and train.front_stock == engine and not state.practice and not state.flight
        and train.speed > 0 and #train.cargo_wagons > 0 then
      local beyond = ahead.make_copy()
      if not beyond.move_natural() and cargo_item_count(train, RAIL_PLANNER) > 0 then
        paw.approach(state, current.location.position, ahead.location.position)
      end
    end
    return
  end

  if #train.cargo_wagons == 0 then
    notice(player, engine, "no-wagon")
    return
  end

  local extension = next_extension(rail_end, turn_delta(train))
  if not extension then
    notice(player, engine, "blocked")
    return
  end

  local surface = engine.surface
  local force = engine.force
  local tiles = footprint_tiles(surface, extension)
  if #tiles == 0 then
    notice(player, engine, "blocked")
    return
  end

  if hard_overlap(surface, tiles, train) then
    notice(player, engine, "blocked")
    return
  end

  local water = water_tiles(surface, tiles)
  local open = can_place(surface, extension, force)
  local clearable = {}
  if not open or #water > 0 then
    local hard
    clearable, hard = classify_blockers(surface, extension, force, tiles, water)
    if hard then
      notice(player, engine, "blocked")
      return
    end
  end

  if #water > cargo_item_count(train, "landfill") then
    notice(player, engine, "no-landfill")
    return
  end

  local cost = rail_cost(extension.name)
  if cargo_item_count(train, RAIL_PLANNER) < cost then
    notice(player, engine, "no-rails")
    return
  end

  for _, entity in ipairs(clearable) do
    if entity.valid then
      entity.destroy()
    end
  end
  if #water > 0 then
    place_landfill(surface, water)
    if not remove_cargo_items(train, "landfill", #water) then
      notice(player, engine, "no-landfill")
      return
    end
  end

  local connection = rail_end.location.position
  local placed = surface.create_entity{
    name = extension.name,
    position = extension.position,
    direction = extension.direction,
    force = force,
    snap_to_grid = false,
    raise_built = true,
  }
  if not placed then
    notice(player, engine, "blocked")
    return
  end

  if not remove_cargo_items(train, RAIL_PLANNER, cost) then
    placed.destroy()
    notice(player, engine, "no-rails")
    return
  end
  if state and engine.valid and train.valid and train.front_stock == engine then
    paw.placed(state, connection)
  end
end

script.on_init(ensure_storage)
script.on_configuration_changed(function()
  ensure_storage()
  couplers.rescan()
end)
script.on_event(defines.events.on_train_created, couplers.train_created)

script.on_event(CYCLE_INPUT, function(event)
  local player = game.get_player(event.player_index)
  if player then
    cycle_mode(player)
  end
end)

-- Only standard ground rails have a known rail-item price. Never substitute
-- a straight piece for a missing blueprint segment.
local ghost_rails = {
  ["straight-rail"]=true, ["half-diagonal-rail"]=true,
  ["curved-rail-a"]=true, ["curved-rail-b"]=true,
}

local function ghost_candidates(engine, area)
  local result = {}
  for _, ghost in pairs(engine.surface.find_entities_filtered{
      area=area, type="entity-ghost", force=engine.force}) do
    if ghost_rails[ghost.ghost_name] and ghost.quality.name == "normal" then
      result[#result+1] = ghost
    end
  end
  return result
end

local function connected_ghosts(rail_end, ghosts, turn)
  local matches = {}
  if #ghosts == 0 then return matches end
  local preferred = (rail_end.location.direction + turn) % 16
  for _, ext in pairs(rail_end.get_rail_extensions(RAIL_PLANNER)) do
    for _, ghost in ipairs(ghosts) do
      local p = ghost.position
      if ghost.ghost_name == ext.name and ghost.direction == ext.direction
          and p.x == ext.position.x and p.y == ext.position.y then
        if ext.goal.direction == preferred then table.insert(matches,1,ghost)
        else matches[#matches+1] = ghost end
        break
      end
    end
  end
  return matches
end

local function build_ghost(player, engine, state, ghost, target)
  local train = engine.train
  local cost = rail_cost(ghost.ghost_name)
  if #train.cargo_wagons == 0 then notice(player,engine,"no-wagon") return end
  if cargo_item_count(train, RAIL_PLANNER) < cost then
    notice(player,engine,"no-rails")
    return
  end
  local pos, tags = ghost.position, ghost.tags
  local surface, force = engine.surface, engine.force
  -- Defer external callbacks until the checked inventory has been charged.
  local displaced, rail = ghost.revive{raise_revive=false}
  if not rail then notice(player,engine,"blocked") return end
  remove_cargo_items(train, RAIL_PLANNER, cost)
  for _, stack in pairs(displaced or {}) do
    surface.spill_item_stack{position=pos,stack=stack,enable_looted=true,force=force}
  end
  if state then paw.placed(state, target or pos) end
  script.raise_script_revive{entity=rail,tags=tags}
  return true
end

local function try_ghost(player, engine)
  local train = engine.train
  if not train or not train.manual_mode then return end
  local state = storage.handcars[engine.unit_number]
  local box = engine.bounding_box
  local nearby = ghost_candidates(engine, {
    {box.left_top.x-1,box.left_top.y-1},{box.right_bottom.x+1,box.right_bottom.y+1}})
  if train.front_stock == engine and train.speed >= 0 then
    local last, ahead, current = open_end_ahead(train)
    local tip = last or ahead
    if tip and (last or (state and not state.flight and not state.practice and train.speed>0)) then
      local p = tip.location.position
      local ghosts = ghost_candidates(engine, {{p.x-1,p.y-1},{p.x+1,p.y+1}})
      local matches = connected_ghosts(tip,ghosts,turn_delta(train))
      if #matches > 0 then
        if last then
          -- Make the whole junction available before the front wheel arrives.
          -- The branches share one paw landing. With limited cargo, try the
          -- driver's preferred branch first.
          for _,ghost in ipairs(matches) do
            if ghost.valid and engine.valid and train.valid then
              build_ghost(player,engine,state,ghost,p)
            end
          end
          return
        elseif cargo_item_count(train, RAIL_PLANNER) >= rail_cost(matches[1].ghost_name) then
          paw.approach(state,current.location.position,p)
        end
      end
    end
  end
  -- A second fork or adjacent track can be in reach at the same time.
  -- Re-scan each tick rather than retaining references to stale ghosts.
  for _,ghost in ipairs(nearby) do
    if build_ghost(player,engine,state,ghost) then return end
  end
end

local tau = 2 * math.pi
local function update_body(state)
  local engine = state.entity
  -- Remove the old independently positioned dog when loading a Phase 2 save.
  if state.passenger then
    if state.passenger.valid then state.passenger.destroy() end
    state.passenger = nil
  end
  local ready = get_mode(engine) ~= MODE_OFF
  local sprite = state.body
  local surface = engine.surface.index
  if sprite and sprite.valid and state.body_offset and state.body_surface == surface and
      state.body_heading == engine.orientation and state.ready == ready then return end

  -- The dog, box, deck and cab share one rigid frame and a single anchor.
  local angle = engine.orientation * tau
  local sx, cy = math.sin(angle), math.cos(angle)
  local frame = math.floor(math.atan2(sx, cy*math.sqrt(2))*256/tau + .5) % 256
  -- Match the native rolling-stock projection of the body sheet's {0,-1}
  -- shift. Its longitudinal component is foreshortened by half.
  local target = {entity=engine, offset={-.5*sx*cy, -1+.5*cy*cy}}
  local name = (ready and "gromit-ready-" or "gromit-nap-") .. frame
  if not sprite or not sprite.valid or state.body_surface ~= surface then
    if sprite and sprite.valid then sprite.destroy() end
    state.body = rendering.draw_sprite{
      sprite=name, target=target,
      surface=engine.surface, render_layer="higher-object-under"
    }
  else
    if state.body_frame ~= frame or state.ready ~= ready then sprite.sprite = name end
    if state.body_heading ~= engine.orientation then sprite.target = target end
  end
  state.body_surface, state.body_heading = surface, engine.orientation
  state.body_frame, state.ready = frame, ready
  state.body_offset = target.offset
end

script.on_event(defines.events.on_tick, function()
  couplers.update(function(state)
    update_body(state)
    paw.update(state)
  end)
  for _, player in pairs(game.players) do
    if player.connected then
      local engine = driven_engine(player)
      if engine and get_mode(engine) == MODE_LAY then
        try_lay(player, engine)
      elseif engine and get_mode(engine) == MODE_GHOST then
        try_ghost(player, engine)
      end
    end
  end
end)

local function on_engine_destroyed(event)
  local entity = event.entity
  if entity and entity.valid and entity.name == ENGINE then
    clear_mode(entity)
  end
end

local engine_filter = { { filter = "name", name = ENGINE } }
script.on_event(defines.events.on_entity_died, on_engine_destroyed, engine_filter)
script.on_event(defines.events.on_player_mined_entity, on_engine_destroyed, engine_filter)
script.on_event(defines.events.on_robot_mined_entity, on_engine_destroyed, engine_filter)
script.on_event(defines.events.script_raised_destroy, on_engine_destroyed, engine_filter)

commands.add_command("gromit-paw", "Toggle practice flights in Lay or Ghost mode.", function(event)
  if not event.player_index then return end
  local player = game.get_player(event.player_index)
  local engine = player and driven_engine(player)
  if not engine or get_mode(engine) == MODE_OFF then
    if player then player.print{"gromit-engine.paw-seat"} end
    return
  end
  if not (storage.handcars and storage.handcars[engine.unit_number]) then couplers.rescan() end
  local state = storage.handcars[engine.unit_number]
  update_body(state)
  local enabled = paw.toggle(state)
  player.print{enabled and "gromit-engine.paw-on" or "gromit-engine.paw-off"}
end)

commands.add_command("gromit-engine", "Show the current Gromit Engine mode.", function(event)
  local player = game.get_player(event.player_index)
  if not player then
    return
  end
  local engine = driven_engine(player)
  if not engine then
    player.print{ "gromit-engine.not-driving" }
    return
  end
  player.print(MODE_TEXT[get_mode(engine)])
end)
