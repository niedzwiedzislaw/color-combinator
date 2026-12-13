local entity_reference = require("scripts.gui.entity-reference")
local network = require("scripts.gui.network")

local SLOT_SIZE = 40

local function get_definition(entity, player_index, section, component, signal, enabled, signal_handler)
  return {
    type = "flow",
    name = "component-" .. component,
    direction = "horizontal",
    style_mods = {vertical_align = "center", horizontal_spacing = 8, left_margin = 24},
    children = {
      {
        type = "flow",
        name = "signal-slot",
        direction = "horizontal",
        style_mods = {horizontal_spacing = -SLOT_SIZE},
        children = {
          {
            type = "choose-elem-button",
            name = "signal-picker",
            style = "slot_button",
            style_mods = {size = SLOT_SIZE},
            elem_type = "signal",
            signal = signal,
            enabled = enabled,
            tags = entity_reference.get_tags(entity, player_index, {section = section, component = component}),
            handler = {[defines.events.on_gui_elem_changed] = signal_handler},
          },
          {
            type = "sprite-button",
            name = "signal-count",
            style = "transparent_button",
            style_mods = {size = SLOT_SIZE},
            ignored_by_interaction = true,
          },
        },
      },
      {type = "label", caption = {"color-combinator-gui." .. component}, enabled = enabled},
    },
  }
end

local function update_settings(row, signal, enabled)
  local picker = row["signal-slot"]["signal-picker"]
  picker.elem_value = signal
  picker.enabled = enabled
  row.children[2].enabled = enabled
end

local function update_live_values(panel, entity, side)
  local is_ghost = entity.name == "entity-ghost"
  local first_wire, second_wire
  if not is_ghost then
    first_wire, second_wire = network.get_connected_wires(entity, side)
  end

  for _, row in ipairs(panel.children) do
    local slot = row["signal-slot"]
    if slot then
      local signal = slot["signal-picker"].elem_value
      local overlay = slot["signal-count"]
      local count
      if signal and not is_ghost then
        if second_wire then
          count = entity.get_signal(signal, first_wire, second_wire)
        elseif first_wire then
          count = entity.get_signal(signal, first_wire)
        else
          count = 0
        end
      end
      if overlay.number ~= count then
        overlay.number = count
      end
    end
  end
end

return {
  get_definition = get_definition,
  update_settings = update_settings,
  update_live_values = update_live_values,
}
