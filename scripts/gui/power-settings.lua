local flib_gui = require("__flib__.gui")
local controller_settings = require("scripts.controller-settings")
local table_utils = require("scripts.utils.table")
local entity_reference = require("scripts.gui.entity-reference")

local function get_entity(event)
  return entity_reference.get_entity(event.element.tags)
end

local function on_passthrough_changed(event)
  local entity = get_entity(event)
  if entity then
    controller_settings.set_power_passthrough(entity, event.element.state)
  end
end

local function on_signal_changed(event)
  local entity = get_entity(event)
  if entity then
    controller_settings.set_power_signal(entity, event.element.tags.side, event.element.elem_value)
  end
end

local function on_ease_enabled_changed(event)
  local entity = get_entity(event)
  if entity then
    controller_settings.set_power_ease_enabled(entity, event.element.tags.option, event.element.state)
  end
end

local function on_ease_duration_changed(event)
  local entity = get_entity(event)
  local duration = tonumber(event.element.text)
  if entity and duration then
    controller_settings.set_power_ease_duration(entity, event.element.tags.option, duration)
  end
end

local function on_ease_duration_confirmed(event)
  local entity = get_entity(event)
  if entity then
    local setting = controller_settings.get(entity).power[event.element.tags.option]
    event.element.text = tostring(setting.duration)
  end
end

local function on_custom_off_color_enabled_changed(event)
  local entity = get_entity(event)
  if entity then
    controller_settings.set_power_custom_off_color_enabled(entity, event.element.state)
  end
end

local function on_custom_off_color_brightness_changed(event)
  local entity = get_entity(event)
  local brightness = tonumber(event.element.text)
  if entity and brightness and brightness % 1 == 0 and brightness >= 0 and brightness <= 100 then
    controller_settings.set_power_custom_off_color_brightness(entity, brightness)
  end
end

local function on_custom_off_color_brightness_confirmed(event)
  local entity = get_entity(event)
  if entity then
    local setting = controller_settings.get(entity).power.custom_off_color
    event.element.text = tostring(setting.brightness)
  end
end

flib_gui.add_handlers({
  change_power_passthrough = on_passthrough_changed,
  change_power_signal = on_signal_changed,
  change_power_ease_enabled = on_ease_enabled_changed,
  change_power_ease_duration = on_ease_duration_changed,
  confirm_power_ease_duration = on_ease_duration_confirmed,
  change_custom_off_color_enabled = on_custom_off_color_enabled_changed,
  change_custom_off_color_brightness = on_custom_off_color_brightness_changed,
  confirm_custom_off_color_brightness = on_custom_off_color_brightness_confirmed,
})

local function get_signal_button(entity, player_index, side, setting, enabled)
  return {
    type = "choose-elem-button",
    name = "power-" .. side .. "-signal",
    elem_type = "signal",
    signal = setting.signal,
    enabled = enabled,
    tags = entity_reference.get_tags(entity, player_index, {side = side}),
    handler = {[defines.events.on_gui_elem_changed] = on_signal_changed},
  }
end

local function get_ease_cells(entity, player_index, option, setting, caption, enabled)
  return {
    {
      type = "checkbox",
      name = option .. "-enabled",
      state = setting.enabled,
      enabled = enabled,
      tags = entity_reference.get_tags(entity, player_index, {option = option}),
      handler = {[defines.events.on_gui_checked_state_changed] = on_ease_enabled_changed},
    },
    {
      type = "label",
      name = option .. "-label",
      caption = {caption},
      enabled = enabled,
    },
    {
      type = "flow",
      name = option,
      direction = "horizontal",
      style_mods = {horizontal_spacing = 8, vertical_align = "center"},
      children = {
        {
          type = "textfield",
          name = option .. "-duration",
          text = tostring(setting.duration),
          numeric = true,
          allow_decimal = false,
          allow_negative = false,
          enabled = enabled and setting.enabled,
          style_mods = {width = 70},
          tags = entity_reference.get_tags(entity, player_index, {option = option}),
          handler = {
            [defines.events.on_gui_text_changed] = on_ease_duration_changed,
            [defines.events.on_gui_confirmed] = on_ease_duration_confirmed,
          },
        },
        {
          type = "label",
          name = option .. "-ticks",
          caption = {"color-combinator-gui.ticks"},
          enabled = enabled and setting.enabled,
        },
      },
    },
  }
end

local function get_custom_off_color_cells(entity, player_index, setting, power_enabled)
  local color_enabled = power_enabled and setting.enabled
  local flow_children = {
    {
      type = "label",
      name = "custom-off-color-brightness-label",
      caption = {"color-combinator-gui.brightness"},
      enabled = color_enabled,
    },
    {
      type = "textfield",
      name = "custom-off-color-brightness",
      text = tostring(setting.brightness),
      numeric = true,
      allow_decimal = false,
      allow_negative = false,
      enabled = color_enabled,
      style_mods = {width = 45},
      tags = entity_reference.get_tags(entity, player_index),
      handler = {
        [defines.events.on_gui_text_changed] = on_custom_off_color_brightness_changed,
        [defines.events.on_gui_confirmed] = on_custom_off_color_brightness_confirmed,
      },
    },
  }

  return {
    {
      type = "checkbox",
      name = "custom-off-color-enabled",
      state = setting.enabled,
      enabled = power_enabled,
      tags = entity_reference.get_tags(entity, player_index),
      handler = {
        [defines.events.on_gui_checked_state_changed] = on_custom_off_color_enabled_changed,
      },
    },
    {
      type = "label",
      name = "custom-off-color-label",
      caption = {"color-combinator-gui.custom-off-color"},
      enabled = power_enabled,
    },
    {
      type = "flow",
      name = "custom-off-color",
      direction = "horizontal",
      style_mods = {horizontal_spacing = 8, vertical_align = "center"},
      children = flow_children,
    },
  }
end

local function get_controls_definition(entity, player_index, power)
  local enabled = power.passthrough_enabled
  local signal_control_row = {
        {type = "empty-widget"},
        {
          type = "label",
          name = "signal-control-label",
          caption = {"color-combinator-gui.signal-control"},
          enabled = enabled,
        },
        {
          type = "flow",
          name = "signal-control",
          direction = "horizontal",
          style_mods = {horizontal_spacing = 8, vertical_align = "center"},
          children = {
            {
              type = "label",
              name = "input-network-label",
              caption = {"color-combinator-gui.input-network"},
              enabled = enabled,
            },
            get_signal_button(entity, player_index, "input", power.input, enabled),
            {
              type = "label",
              name = "output-network-label",
              caption = {"color-combinator-gui.output-network"},
              enabled = enabled,
            },
            get_signal_button(entity, player_index, "output", power.output, enabled),
          },
        },
      }
  return {
    type = "table",
    name = "power-controls",
    column_count = 3,
    style_mods = {
      left_margin = 28, -- Match the width of the vanilla checkbox square.
      horizontal_spacing = 8,
      vertical_spacing = 4,
    },
    children = table_utils.concat(
      signal_control_row,
      get_custom_off_color_cells(entity, player_index, power.custom_off_color, enabled),
      get_ease_cells(entity, player_index, "ease_in", power.ease_in, "color-combinator-gui.ease-in", enabled),
      get_ease_cells(entity, player_index, "ease_out", power.ease_out, "color-combinator-gui.ease-out", enabled)
    ),
  }
end

local function get_definition(entity, player_index)
  local settings = controller_settings.get(entity)
  local power = settings.power
  return {
    type = "flow",
    name = "power-settings",
    tags = {revision = settings.revision},
    direction = "vertical",
    style_mods = {horizontally_stretchable = true, vertical_spacing = 4},
    children = {
      {
        type = "checkbox",
        name = "power-management-enabled",
        caption = {"color-combinator-gui.power-management"},
        style_mods = {font = "default-bold", font_color = {r = 1, g = 1, b = 1}},
        state = power.passthrough_enabled,
        tags = entity_reference.get_tags(entity, player_index),
        handler = {[defines.events.on_gui_checked_state_changed] = on_passthrough_changed},
      },
      get_controls_definition(entity, player_index, power),
    },
  }
end

local function has_current_layout(panel)
  local controls = panel and panel["power-controls"]
  return controls ~= nil and controls["custom-off-color"] ~= nil
    and controls["custom-off-color"]["custom-off-color-brightness"] ~= nil
end

local function update(panel, entity, player_index)
  local settings = controller_settings.get(entity)
  if not has_current_layout(panel) then
    local definition = get_definition(entity, player_index)
    panel.clear()
    flib_gui.add(panel, definition.children)
    panel.tags = definition.tags
    return
  end
  local controls = panel["power-controls"]
  if panel.tags and panel.tags.revision == settings.revision then
    return
  end
  local power = settings.power
  local enabled = power.passthrough_enabled
  local signal_control = controls["signal-control"]

  panel["power-management-enabled"].state = enabled
  controls["signal-control-label"].enabled = enabled
  signal_control["input-network-label"].enabled = enabled
  signal_control["output-network-label"].enabled = enabled
  signal_control["power-input-signal"].elem_value = power.input.signal
  signal_control["power-output-signal"].elem_value = power.output.signal
  signal_control["power-input-signal"].enabled = enabled
  signal_control["power-output-signal"].enabled = enabled

  local ease_in_setting = power.ease_in
  local ease_in_checkbox = controls["ease_in-enabled"]
  local ease_in_duration_cell = controls.ease_in
  local ease_in_duration_field = ease_in_duration_cell["ease_in-duration"]
  local ease_in_enabled = enabled and ease_in_setting.enabled
  controls["ease_in-label"].enabled = enabled
  ease_in_duration_cell["ease_in-ticks"].enabled = ease_in_enabled
  ease_in_checkbox.state = ease_in_setting.enabled
  ease_in_checkbox.enabled = enabled
  ease_in_duration_field.text = tostring(ease_in_setting.duration)
  ease_in_duration_field.enabled = ease_in_enabled

  local ease_out_setting = power.ease_out
  local ease_out_checkbox = controls["ease_out-enabled"]
  local ease_out_duration_cell = controls.ease_out
  local ease_out_duration_field = ease_out_duration_cell["ease_out-duration"]
  local ease_out_enabled = enabled and ease_out_setting.enabled
  controls["ease_out-label"].enabled = enabled
  ease_out_duration_cell["ease_out-ticks"].enabled = ease_out_enabled
  ease_out_checkbox.state = ease_out_setting.enabled
  ease_out_checkbox.enabled = enabled
  ease_out_duration_field.text = tostring(ease_out_setting.duration)
  ease_out_duration_field.enabled = ease_out_enabled

  local custom_off_color_setting = power.custom_off_color
  local custom_off_color_enabled = enabled and custom_off_color_setting.enabled
  local custom_off_color_checkbox = controls["custom-off-color-enabled"]
  local custom_off_color_flow = controls["custom-off-color"]
  custom_off_color_checkbox.state = custom_off_color_setting.enabled
  custom_off_color_checkbox.enabled = enabled
  controls["custom-off-color-label"].enabled = enabled
  custom_off_color_flow["custom-off-color-brightness-label"].enabled = custom_off_color_enabled
  local brightness_field = custom_off_color_flow["custom-off-color-brightness"]
  brightness_field.text = tostring(custom_off_color_setting.brightness)
  brightness_field.enabled = custom_off_color_enabled
  panel.tags = {revision = settings.revision}
end

return {
  get_definition = get_definition,
  update = update,
}
