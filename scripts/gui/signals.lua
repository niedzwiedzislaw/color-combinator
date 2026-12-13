
local flib_gui = require("__flib__.gui")
local network = require("scripts.gui.network")
local signal_sprite = require("scripts.signal-sprite")

local SIGNAL_COLUMNS = 5

local function get_signal_definition(signal, wire_color)
  return {
    type = "sprite-button",
    style = wire_color and wire_color .. "_circuit_network_content_slot" or "slot_button",
    sprite = signal_sprite.get(signal.signal),
    number = signal.count,
  }
end

local function get_table_definition(signals, wire_color, name)
  assert(type(name) == "string" and name ~= "", "get_table_definition: name is mandatory")

  local children = {}
  for _, signal in ipairs(signals) do
    table.insert(children, get_signal_definition(signal, wire_color))
  end

  return {
    type = "table",
    name = name,
    column_count = SIGNAL_COLUMNS,
    style = "filter_slot_table",
    children = children,
  }
end

local function get_input_container_definition(entity)
  local rows = {}
  for index, circuit_network in ipairs(network.get_networks(entity, "input")) do
    table.insert(rows, get_table_definition(
      circuit_network.signals,
      circuit_network.color,
      "input-signal-table-" .. index
    ))
  end

  if #rows == 0 then
    table.insert(rows, get_table_definition({}, nil, "input-signal-table-1"))
  end

  return {
    type = "flow",
    name = "input-signals",
    direction = "vertical",
    children = rows,
  }
end

local function get_output_container_definition(entity)
  return get_table_definition(network.get_signals(entity, "output"), nil, "signal-table")
end

local function update_table(table_element, container_definition)
  table_element.clear()
  flib_gui.add(table_element, container_definition.children)
end

local function get_section_definition(caption, children)
  return {
    type = "flow",
    name = caption:find("input", 1, true) and "input-section" or "output-section",
    direction = "vertical",
    style_mods = {horizontally_stretchable = true},
    children = {
      {
        type = "label",
        style = "caption_label",
        caption = {caption},
        style_mods = {font_color = {r = 1, g = 1, b = 1}},
      },
      {
        type = "frame",
        name = "signal-table-frame",
        style = "slot_button_deep_frame",
        style_mods = {horizontally_stretchable = true, minimal_height = 40},
        children = {children},
      },
    },
  }
end

local function get_sections_definition(entity)
  return {
    type = "flow",
    name = "signal-sections",
    direction = "horizontal",
    style_mods = {horizontal_spacing = 12, horizontally_stretchable = true},
    children = {
      get_section_definition("color-combinator-gui.input", get_input_container_definition(entity)),
      get_section_definition("color-combinator-gui.output", get_output_container_definition(entity)),
    },
  }
end

return {
  get_sections_definition = get_sections_definition,
  get_table_definition = get_table_definition,
  get_input_container_definition = get_input_container_definition,
  get_output_container_definition = get_output_container_definition,
  update_table = update_table
}
