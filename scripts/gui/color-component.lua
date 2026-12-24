local entity_reference = require("scripts.gui.entity-reference")
local signal_slot = require("scripts.gui.components.signal-slot")

local function get_definition(entity, player_index, section, component, signal, enabled, signal_handler)
  return {
    type = "flow",
    name = "component-" .. component,
    direction = "horizontal",
    style_mods = {vertical_align = "center", horizontal_spacing = 8, left_margin = 24},
    children = {
      signal_slot.get_definition("signal-slot", {
        signal = signal,
        enabled = enabled,
        tags = entity_reference.get_tags(entity, player_index, {section = section, component = component}),
        handler = {[defines.events.on_gui_elem_changed] = signal_handler},
      }),
      {type = "label", caption = {"color-combinator-gui." .. component}, enabled = enabled},
    },
  }
end

local function update_settings(row, signal, enabled)
  local picker = signal_slot.get_picker(row["signal-slot"])
  picker.elem_value = signal
  picker.enabled = enabled
  row.children[2].enabled = enabled
end

local function update_live_values(panel, entity, side)
  local read_count = signal_slot.get_count_reader(entity, side)
  for _, row in ipairs(panel.children) do
    signal_slot.update_count(row["signal-slot"], read_count)
  end
end

return {
  get_definition = get_definition,
  update_settings = update_settings,
  update_live_values = update_live_values,
}
