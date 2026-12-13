local flib_gui = require("__flib__.gui")
local controller_settings = require("scripts.controller-settings")
local accordion = require("scripts.gui.accordion")
local color_component = require("scripts.gui.color-component")
local oklch_settings = require("scripts.gui.oklch-settings")
local hsluv_settings = require("scripts.gui.hsluv-settings")
local entity_reference = require("scripts.gui.entity-reference")

local LAYOUT_VERSION = 9
local INPUT_MODE_SECTIONS = {
  {
    key = "hsv",
    header_name = "hsv-input-mode",
    content_name = "hsv-settings",
    caption_key = "hsv-color-components",
  },
  {
    key = "oklch",
    header_name = "oklch-input-mode",
    content_name = "oklch-settings",
    caption_key = "oklch-components",
  },
  {
    key = "hsluv",
    header_name = "hsluv-input-mode",
    content_name = "hsluv-settings",
    caption_key = "hsluv-components",
  },
}
local OUTPUT_MODE_SECTIONS = {
  {
    key = "rgb",
    header_name = "rgb-output-mode",
    content_name = "rgb-settings",
    caption_key = "color-components",
  },
}
local SECTIONS = {
  input = {components = {"hue", "saturation", "value"}},
  output = {components = {"red", "green", "blue"}},
}
local SETTERS = {
  input = controller_settings.set_input_signal,
  oklch_input = controller_settings.set_oklch_input_signal,
  hsluv_input = controller_settings.set_hsluv_input_signal,
  output = controller_settings.set_output_signal,
}

local function on_signal_changed(event)
  local tags = event.element.tags
  local entity = entity_reference.get_entity(tags)
  if entity and entity.valid then
    SETTERS[tags.section](entity, tags.component, event.element.elem_value)
  end
end

local function keep_mode_selected(event)
  event.element.state = true
end

local function get_input_panel(element)
  while element and element.name ~= "input" do
    element = element.parent
  end
  return element
end

local function get_mode_contents(mode_accordion, modes)
  local contents = {}
  for _, mode in ipairs(modes) do
    contents[mode.key] = accordion.get_content(mode_accordion, mode)
  end
  return contents
end

local function update_input_controls(panel, settings)
  local hsv_enabled = settings.input_color_mode == "hsv"
  local input_accordion = panel["input-accordion"]
  accordion.update(input_accordion, INPUT_MODE_SECTIONS, settings.input_color_mode)
  local contents = get_mode_contents(input_accordion, INPUT_MODE_SECTIONS)
  for _, component in ipairs(SECTIONS.input.components) do
    color_component.update_settings(
      contents.hsv["component-" .. component], settings.input[component].signal, hsv_enabled
    )
  end
  oklch_settings.update(contents.oklch, settings.oklch_input, settings.input_color_mode)
  hsluv_settings.update(contents.hsluv, settings.hsluv_input, settings.input_color_mode)
end

local function update_output_controls(panel, settings)
  local rgb_settings = accordion.get_content(panel["output-accordion"], OUTPUT_MODE_SECTIONS[1])
  for _, component in ipairs(SECTIONS.output.components) do
    color_component.update_settings(rgb_settings["component-" .. component], settings.output[component].signal, true)
  end
end

local function on_input_mode_changed(event)
  local tags = event.element.tags
  local entity = entity_reference.get_entity(tags)
  if not (entity and entity.valid) then
    return
  end

  controller_settings.set_input_color_mode(entity, tags.mode)
  local panel = assert(get_input_panel(event.element), "Input mode control is outside the input panel")
  update_input_controls(panel, controller_settings.get(entity))
end

flib_gui.add_handlers({
  change_color_signal = on_signal_changed,
  keep_color_mode_selected = keep_mode_selected,
  change_input_color_mode = on_input_mode_changed,
})

local function component_list(entity, player_index, section, name, section_settings, enabled)
  local rows = {}
  for _, component in ipairs(SECTIONS[section].components) do
    rows[#rows + 1] = color_component.get_definition(
      entity, player_index, section, component, section_settings[component].signal, enabled, on_signal_changed
    )
  end
  return {
    type = "flow",
    name = name,
    direction = "vertical",
    style_mods = {vertical_spacing = 4},
    children = rows,
  }
end

local function get_mode_sections(modes, contents, handler, get_tags)
  local sections = {}
  for _, mode in ipairs(modes) do
    sections[#sections + 1] = {
      key = mode.key,
      header_name = mode.header_name,
      content_name = mode.content_name,
      caption = {"color-combinator-gui." .. mode.caption_key},
      tags = get_tags and get_tags(mode),
      handler = {[defines.events.on_gui_checked_state_changed] = handler},
      content = contents[mode.key],
    }
  end
  return sections
end

local function mode_column(name, caption_key, mode_accordion)
  return {
    type = "flow",
    name = name,
    direction = "vertical",
    style_mods = {horizontally_stretchable = true, minimal_width = 190, vertical_spacing = 4},
    children = {
      {
        type = "label",
        style = "bold_label",
        caption = {"color-combinator-gui." .. caption_key},
        style_mods = {font_color = {r = 1, g = 1, b = 1}},
      },
      mode_accordion,
    },
  }
end

local function get_input_column(entity, player_index, settings)
  local hsv_enabled = settings.input_color_mode == "hsv"
  local contents = {
    hsv = component_list(entity, player_index, "input", "hsv-settings", settings.input, hsv_enabled),
    oklch = oklch_settings.get_definition(entity, player_index, settings, on_signal_changed),
    hsluv = hsluv_settings.get_definition(entity, player_index, settings, on_signal_changed),
  }
  local sections = get_mode_sections(INPUT_MODE_SECTIONS, contents, on_input_mode_changed, function(mode)
    return entity_reference.get_tags(entity, player_index, {mode = mode.key})
  end)
  return mode_column(
    "input", "input-mode", accordion.get_definition("input-accordion", sections, settings.input_color_mode)
  )
end

local function get_output_column(entity, player_index, settings)
  local contents = {
    rgb = component_list(entity, player_index, "output", "rgb-settings", settings.output, true),
  }
  local sections = get_mode_sections(OUTPUT_MODE_SECTIONS, contents, keep_mode_selected)
  return mode_column(
    "output", "output-mode", accordion.get_definition("output-accordion", sections, OUTPUT_MODE_SECTIONS[1].key)
  )
end

local function get_definition(entity, player_index)
  local settings = controller_settings.get(entity)
  return {
    type = "flow",
    name = "color-settings",
    direction = "horizontal",
    tags = {revision = settings.revision, layout_version = LAYOUT_VERSION},
    style_mods = {horizontal_spacing = 12, horizontally_stretchable = true},
    children = {
      get_input_column(entity, player_index, settings),
      get_output_column(entity, player_index, settings),
    },
  }
end

local function has_current_layout(panel)
  return panel ~= nil and panel.tags ~= nil and panel.tags.layout_version == LAYOUT_VERSION
    and panel.input ~= nil
    and accordion.has_sections(panel.input["input-accordion"], INPUT_MODE_SECTIONS)
    and panel.output ~= nil
    and accordion.has_sections(panel.output["output-accordion"], OUTPUT_MODE_SECTIONS)
end

local function update_live_values(panel, entity)
  local input = panel.input
  local input_content = accordion.get_visible_content(input and input["input-accordion"], INPUT_MODE_SECTIONS)
  if input_content then
    color_component.update_live_values(input_content, entity, "input")
  end

  local output = panel.output
  local output_content = accordion.get_visible_content(output and output["output-accordion"], OUTPUT_MODE_SECTIONS)
  if output_content then
    color_component.update_live_values(output_content, entity, "output")
  end
end

local function update(panel, entity, player_index)
  local settings = controller_settings.get(entity)
  if not has_current_layout(panel) then
    local definition = get_definition(entity, player_index)
    panel.clear()
    flib_gui.add(panel, definition.children)
    panel.tags = definition.tags
  elseif panel.tags.revision ~= settings.revision then
    update_input_controls(panel.input, settings)
    update_output_controls(panel.output, settings)
    panel.tags = {revision = settings.revision, layout_version = LAYOUT_VERSION}
  else
    return
  end
  update_live_values(panel, entity)
end

return {get_definition = get_definition, update = update, update_live_values = update_live_values}
