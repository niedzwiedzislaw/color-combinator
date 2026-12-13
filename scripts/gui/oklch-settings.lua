local COMPONENTS = {"lightness", "chroma", "hue"}
local color_component = require("scripts.gui.color-component")

local function get_definition(entity, player_index, settings, signal_handler)
  local enabled = settings.input_color_mode == "oklch"
  local children = {}
  for _, component in ipairs(COMPONENTS) do
    children[#children + 1] = color_component.get_definition(
      entity, player_index, "oklch_input", component, settings.oklch_input[component].signal, enabled, signal_handler
    )
  end

  return {
    type = "flow",
    name = "oklch-settings",
    direction = "vertical",
    style_mods = {vertical_spacing = 4},
    children = children,
  }
end

local function update(panel, input_settings, input_color_mode)
  local enabled = input_color_mode == "oklch"
  for _, component in ipairs(COMPONENTS) do
    color_component.update_settings(panel["component-" .. component], input_settings[component].signal, enabled)
  end
end

return {
  get_definition = get_definition,
  update = update,
}
