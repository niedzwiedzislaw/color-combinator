
local network = require("scripts.gui.network")

local SLOT_SIZE = 40
local COUNT_MARGIN = 4

local function get_definition(name, picker)
  return {
    type = "flow",
    name = name,
    direction = "horizontal",
    style_mods = {horizontal_spacing = -SLOT_SIZE},
    children = {
      {
        type = "choose-elem-button",
        name = "signal-picker",
        style = "slot_button",
        style_mods = {size = SLOT_SIZE},
        elem_type = "signal",
        signal = picker.signal,
        enabled = picker.enabled,
        tags = picker.tags,
        handler = picker.handler,
      },
      {
        type = "sprite-button",
        name = "signal-count",
        style = "transparent_button",
        style_mods = {
          width = SLOT_SIZE - COUNT_MARGIN,
          height = SLOT_SIZE - COUNT_MARGIN,
          right_margin = COUNT_MARGIN,
          bottom_margin = COUNT_MARGIN,
        },
        ignored_by_interaction = true,
      },
    },
  }
end

local function get_picker(slot)
  return slot["signal-picker"]
end

local function get_count_reader(entity, side)
  if entity.name == "entity-ghost" then
    return function() return nil end
  end

  local first_wire, second_wire = network.get_connected_wires(entity, side)
  return function(signal)
    if not signal then
      return nil
    elseif second_wire then
      return entity.get_signal(signal, first_wire, second_wire)
    elseif first_wire then
      return entity.get_signal(signal, first_wire)
    end
    return 0
  end
end

local function update_count(slot, read_count)
  local count = read_count(get_picker(slot).elem_value)
  local overlay = slot["signal-count"]
  if overlay.number ~= count then
    overlay.number = count
  end
end

return {
  SLOT_SIZE = SLOT_SIZE,
  get_definition = get_definition,
  get_picker = get_picker,
  get_count_reader = get_count_reader,
  update_count = update_count,
}
