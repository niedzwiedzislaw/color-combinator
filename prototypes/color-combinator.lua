local item_name = "color-combinator"
local item_order = "b[combinators]-d[color-combinator]"
local origin_combinator_item_name = "arithmetic-combinator"
local arithmetic_combinator_sprite_filename = "__base__/graphics/entity/combinator/arithmetic-combinator.png"
local controller_sprite_filename = "__color-combinator__/graphics/entity/combinator/arithmetic-combinator.png"
local controller_display_filename = "__color-combinator__/graphics/entity/combinator/combinator-displays.png"
local controller_icon_filename = "__color-combinator__/graphics/icons/arithmetic-combinator.png"
local flib_bounding_box = require("__flib__.bounding-box")
local flib_data_util = require("__flib__.data-util")

local arithmetic_combinator = data.raw["arithmetic-combinator"][origin_combinator_item_name]
local entity = flib_data_util.copy_prototype(
  data.raw["decider-combinator"]["decider-combinator"],
  item_name
)
entity.localised_name = {"entity-name." .. item_name}
entity.placeable_by = {item = item_name, count = 1}
entity.fast_replaceable_group = item_name
local arithmetic_collision_box = flib_bounding_box.ensure_explicit(arithmetic_combinator.collision_box)
entity.collision_box = flib_bounding_box.rotate(arithmetic_collision_box)
entity.selection_box = {{-1, -0.5}, {1, 0.5}}
entity.input_connection_bounding_box = {{-1, -0.5}, {0, 0.5}}
entity.output_connection_bounding_box = {{0, -0.5}, {1, 0.5}}
entity.tile_width = 2
entity.tile_height = 1
entity.allow_copy_paste = true
entity.sprites = table.deepcopy(arithmetic_combinator.sprites)
entity.activity_led_sprites = table.deepcopy(arithmetic_combinator.activity_led_sprites)
entity.activity_led_light_offsets = table.deepcopy(arithmetic_combinator.activity_led_light_offsets)
entity.screen_light_offsets = table.deepcopy(arithmetic_combinator.screen_light_offsets)
entity.flags = entity.flags or {}
local has_unit_number_lookup = false
for _, flag in ipairs(entity.flags) do
  if flag == "get-by-unit-number" then
    has_unit_number_lookup = true
    break
  end
end
if not has_unit_number_lookup then
  table.insert(entity.flags, "get-by-unit-number")
end

local function make_display_sprite(lcd_symbol)
  return {
    filename = controller_display_filename,
    priority = "high",
    width = 30,
    height = 22,
    x = 30,
    shift = lcd_symbol.shift,
    scale = 0.5,
    draw_as_glow = lcd_symbol.draw_as_glow,
  }
end

local lcd = arithmetic_combinator.plus_symbol_sprites
local display_sprites = {
  north = make_display_sprite(lcd.east),
  east = make_display_sprite(lcd.south),
  south = make_display_sprite(lcd.west),
  west = make_display_sprite(lcd.north),
}
local display_symbol_sprite_fields = {
  "equal_symbol_sprites",
  "not_equal_symbol_sprites",
  "less_symbol_sprites",
  "greater_symbol_sprites",
  "less_or_equal_symbol_sprites",
  "greater_or_equal_symbol_sprites",
}

for _, field_name in ipairs(display_symbol_sprite_fields) do
  entity[field_name] = table.deepcopy(display_sprites)
end

local function rotate_four_way_sprites(sprites)
  if not sprites then
    return
  end

  sprites.north, sprites.east, sprites.south, sprites.west =
    sprites.east, sprites.south, sprites.west, sprites.north
end

local function rotate_directional_offsets(offsets)
  local north_offset = offsets[1]
  offsets[1] = offsets[2]
  offsets[2] = offsets[3]
  offsets[3] = offsets[4]
  offsets[4] = north_offset
end

local function replace_sprite_file(sprite, filename, replacement)
  if type(sprite) ~= "table" then
    return
  end

  if sprite.filename == filename then
    sprite.filename = replacement
  end

  for _, child in pairs(sprite) do
    if type(child) == "table" then
      replace_sprite_file(child, filename, replacement)
    end
  end
end

rotate_four_way_sprites(entity.sprites)
rotate_four_way_sprites(entity.activity_led_sprites)
rotate_directional_offsets(entity.activity_led_light_offsets)
rotate_directional_offsets(entity.screen_light_offsets)
replace_sprite_file(entity.sprites, arithmetic_combinator_sprite_filename, controller_sprite_filename)

local function rotate_point(point, rotations)
  local x = point[1]
  local y = point[2]

  for _ = 1, rotations do
    x, y = -y, x
  end

  return {x, y}
end

local function make_connection_points(input_side)
  local points = {}

  for rotations = 0, 3 do
    local red_y = -0.125
    local green_y = 0.125
    local wire_x = input_side and -0.5 or 0.5

    local red = rotate_point({wire_x, red_y}, rotations)
    local green = rotate_point({wire_x, green_y}, rotations)
    local shadow_red = rotate_point({wire_x + 0.125, red_y + 0.25}, rotations)
    local shadow_green = rotate_point({wire_x + 0.125, green_y + 0.25}, rotations)

    table.insert(points, {
      wire = {red = red, green = green},
      shadow = {red = shadow_red, green = shadow_green},
    })
  end

  return points
end

entity.input_connection_points = make_connection_points(true)
entity.output_connection_points = make_connection_points(false)

local output_driver = flib_data_util.copy_prototype(
  data.raw["constant-combinator"]["constant-combinator"],
  "color-combinator-output"
)
output_driver.flags = {"placeable-off-grid", "not-on-map", "not-blueprintable", "not-deconstructable", "not-in-kill-statistics"}
output_driver.collision_mask = {layers = {}}
output_driver.hidden = true
output_driver.selectable_in_game = false
output_driver.minable = nil
output_driver.sprites = nil
output_driver.activity_led_sprites = nil
output_driver.activity_led_light = nil
output_driver.draw_circuit_wires = false
output_driver.water_reflection = nil
output_driver.fast_replaceable_group = nil

local item = flib_data_util.copy_prototype(data.raw.item[origin_combinator_item_name], item_name)
item.localised_name = {"item-name." .. item_name}
item.order = item_order
item.icon = nil
item.icon_size = nil
item.icons = {
  {
    icon = controller_icon_filename,
    icon_size = 64,
  },
}

local recipe = flib_data_util.copy_prototype(data.raw.recipe[origin_combinator_item_name], item_name)
recipe.localised_name = {"recipe-name." .. item_name}
recipe.order = item_order

local function has_recipe_result(recipe_prototype)
  if recipe_prototype.results then
    for _, result in pairs(recipe_prototype.results) do
      if result.type == "item" and result.name == item_name then
        return true
      end
    end
    return false
  end

  return recipe_prototype.result == item_name
end

if not has_recipe_result(recipe) then
  error("Could not find the arithmetic combinator recipe result to replace")
end

local lamp_technology = data.raw.technology.lamp
lamp_technology.effects = lamp_technology.effects or {}
table.insert(lamp_technology.effects, {
  type = "unlock-recipe",
  recipe = item_name,
})

data:extend({entity, output_driver, item, recipe})
