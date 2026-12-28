local item_sounds = require("__base__.prototypes.item_sounds")

-- Vanilla locomotive max_speed is 1.2. 0.2 is the current playtest speed.
local MAX_SPEED = 0.2

local engine = table.deepcopy(data.raw.locomotive.locomotive)
if not engine then
  error("gromit-engine: base locomotive prototype is missing")
end

engine.name = "gromit-engine"
engine.minable = { mining_time = 0.5, result = "gromit-engine" }
engine.max_speed = MAX_SPEED
engine.factoriopedia_simulation = nil
engine.allow_remote_driving = false
-- Vanilla tie sounds start at speed 0.5, which this engine never reaches.
engine.drive_over_tie_trigger_minimal_speed = 0.15

-- SpriteMill clay playtest. Each file holds 4 columns by 8 rows, north first.
local function handcar_layer(name, width, height, shift, shadow)
  local files = {}
  for i = 1, 8 do
    files[i] = "__gromit-engine__/graphics/handcar/" .. name .. "-" .. i .. ".png"
  end
  return {
    filenames = files, width = width, height = height, shift = shift,
    direction_count = 256, line_length = 4, lines_per_file = 8,
    scale = 0.5, usage = "train", allow_low_quality_rotation = true,
    draw_as_shadow = shadow, flags = shadow and {"shadow"} or nil,
  }
end

engine.pictures = { rotated = { layers = {
  -- The complete moving body is selected in control.lua. Keep native cast shadows.
  handcar_layer("shadow", 576, 480, {1, 0}, true),
} } }
-- Factorio places and orients this assembly independently at each joint.
engine.wheels = { rotated = { layers = {
  handcar_layer("bogie", 256, 256, {0, 0}, false),
  handcar_layer("bogie-shadow", 320, 256, {0.25, 0.25}, true),
} } }
engine.front_light_pictures = nil
engine.water_reflection = nil
engine.energy_source.smoke = nil

data:extend{
  engine,
  {
    type = "item-with-entity-data",
    name = "gromit-engine",
    icon = "__base__/graphics/icons/locomotive.png",
    subgroup = "train-transport",
    order = "c[rolling-stock]-a[locomotive]-b[gromit-engine]",
    inventory_move_sound = item_sounds.locomotive_inventory_move,
    pick_sound = item_sounds.locomotive_inventory_pickup,
    drop_sound = item_sounds.locomotive_inventory_move,
    place_result = "gromit-engine",
    stack_size = 5,
  },
  {
    type = "recipe",
    name = "gromit-engine",
    enabled = false,
    energy_required = 4,
    ingredients = {
      { type = "item", name = "locomotive", amount = 1 },
      { type = "item", name = "fast-inserter", amount = 1 },
    },
    results = {
      { type = "item", name = "gromit-engine", amount = 1 },
    },
  },
  {
    type = "technology",
    name = "gromit-engine",
    icon = "__base__/graphics/technology/railway.png",
    icon_size = 256,
    effects = {
      { type = "unlock-recipe", recipe = "gromit-engine" },
    },
    prerequisites = { "railway" },
    unit = {
      count = 50,
      time = 15,
      ingredients = {
        { "automation-science-pack", 1 },
        { "logistic-science-pack", 1 },
      },
    },
  },
  {
    type = "custom-input",
    name = "gromit-engine-cycle-mode",
    key_sequence = "N",
    consuming = "game-only",
    action = "lua",
  },
}
-- Script rendering selects the individual frame only at an occupied joint.
local couplers = {}
for i = 0, 255 do
  couplers[#couplers+1] = {
    type = "sprite", name = "gromit-coupler-" .. i,
    filename = "__gromit-engine__/graphics/handcar/coupler-" .. (math.floor(i/64)+1) .. ".png",
    width = 256, height = 256, x = (i%8)*256, y = (math.floor(i/8)%8)*256,
    scale = 0.5,
  }
end
data:extend(couplers)

local bodies = {}
local body_directions = 256
for _, pose in ipairs{"nap", "ready"} do
  for i = 0, 255 do
    local slot = math.floor(i * body_directions / 256)
    bodies[#bodies+1] = {
      type = "sprite", name = "gromit-" .. pose .. "-" .. i,
      filename = "__gromit-engine__/graphics/handcar/" .. pose .. "-" .. (math.floor(slot/32)+1) .. ".png",
      width = 480, height = 576, x = (slot%4)*480, y = (math.floor(slot/4)%8)*576,
      scale = 0.5, usage = "train",
    }
  end
end
data:extend(bodies)
data:extend{{
  type = "sprite", name = "gromit-paw",
  filename = "__gromit-engine__/graphics/handcar/paw.png",
  width = 32, height = 32, scale = 0.5,
}}
