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
