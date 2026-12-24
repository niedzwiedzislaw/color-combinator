local flib_gui = require("__flib__.gui")
local controller_settings = require("scripts.controller-settings")
local table_utils = require("scripts.utils.table")
local entity_reference = require("scripts.gui.entity-reference")
local signal_slot = require("scripts.gui.components.signal-slot")

local SIGNAL_BUTTON_SIZE = signal_slot.SLOT_SIZE
local SIGNAL_ROW_SPACING = 4
local CONTROLS_INDENT = 28
local CHECKBOX_CAPTION_OFFSET = 22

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

local function get_signal_slot_name(side)
  return "power-" .. side .. "-signal"
end

local function get_signal_button(entity, player_index, side, setting, enabled)
  return signal_slot.get_definition(get_signal_slot_name(side), {
    signal = setting.signal,
    enabled = enabled,
    tags = entity_reference.get_tags(entity, player_index, {side = side}),
    handler = {[defines.events.on_gui_elem_changed] = on_signal_changed},
  })
end

local function get_signal_label(name, caption, enabled)
  return {
    type = "label",
    name = name,
    caption = {caption},
    enabled = enabled,
    style_mods = {minimal_width = SIGNAL_BUTTON_SIZE, horizontal_align = "center"},
  }
end

local function get_ease_cells(entity, player_index, option, setting, caption, enabled)
  return {
    {
      type = "checkbox",
      name = option .. "-enabled",
      caption = {caption},
      state = setting.enabled,
      enabled = enabled,
      tags = entity_reference.get_tags(entity, player_index, {option = option}),
      handler = {[defines.events.on_gui_checked_state_changed] = on_ease_enabled_changed},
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
          style_mods = {width = 54},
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

  return {
    {
      type = "checkbox",
      name = "custom-off-color-enabled",
      caption = {"color-combinator-gui.custom-off-color"},
      tooltip = {"color-combinator-gui.custom-off-color-brightness-tooltip"},
      state = setting.enabled,
      enabled = power_enabled,
      tags = entity_reference.get_tags(entity, player_index),
      handler = {
        [defines.events.on_gui_checked_state_changed] = on_custom_off_color_enabled_changed,
      },
    },
    {
      type = "textfield",
      name = "custom-off-color-brightness",
      text = tostring(setting.brightness),
      numeric = true,
      allow_decimal = false,
      allow_negative = false,
      enabled = color_enabled,
      style_mods = {width = 40},
      tags = entity_reference.get_tags(entity, player_index),
      handler = {
        [defines.events.on_gui_text_changed] = on_custom_off_color_brightness_changed,
        [defines.events.on_gui_confirmed] = on_custom_off_color_brightness_confirmed,
      },
    },
  }
end

local function get_controls_definition(entity, player_index, power)
  local enabled = power.passthrough_enabled
  local signal_control_row = {
        {
          type = "label",
          name = "signal-control-label",
          caption = {"color-combinator-gui.signal-control"},
          tooltip = {"color-combinator-gui.signal-control-tooltip"},
          enabled = enabled,
          style_mods = {
            vertically_stretchable = true,
            vertical_align = "center",
            left_padding = CHECKBOX_CAPTION_OFFSET,
            bottom_padding = SIGNAL_BUTTON_SIZE + SIGNAL_ROW_SPACING,
          },
        },
        {
          type = "table",
          name = "signal-control",
          column_count = 2,
          style_mods = {horizontal_spacing = 8, vertical_spacing = SIGNAL_ROW_SPACING},
          children = {
            get_signal_label("input-network-label", "color-combinator-gui.input-network", enabled),
            get_signal_label("output-network-label", "color-combinator-gui.output-network", enabled),
            get_signal_button(entity, player_index, "input", power.input, enabled),
            get_signal_button(entity, player_index, "output", power.output, enabled),
          },
        },
      }
  return {
    type = "table",
    name = "power-controls",
    column_count = 2,
    style_mods = {
      left_margin = CONTROLS_INDENT,
      horizontal_spacing = 8,
      vertical_spacing = 8,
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

local function update_live_values(panel, entity)
  local signal_control = panel["power-controls"]["signal-control"]
  for _, side in ipairs({"input", "output"}) do
    signal_slot.update_count(signal_control[get_signal_slot_name(side)], signal_slot.get_count_reader(entity, side))
  end
end

local function rebuild(panel, entity, player_index)
  local definition = get_definition(entity, player_index)
  panel.clear()
  flib_gui.add(panel, definition.children)
  panel.tags = definition.tags
  update_live_values(panel, entity)
end

local function update(panel, entity)
  local settings = controller_settings.get(entity)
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
  for _, side in ipairs({"input", "output"}) do
    local picker = signal_slot.get_picker(signal_control[get_signal_slot_name(side)])
    picker.elem_value = power[side].signal
    picker.enabled = enabled
  end

  local ease_in_setting = power.ease_in
  local ease_in_checkbox = controls["ease_in-enabled"]
  local ease_in_duration_cell = controls.ease_in
  local ease_in_duration_field = ease_in_duration_cell["ease_in-duration"]
  local ease_in_enabled = enabled and ease_in_setting.enabled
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
  ease_out_duration_cell["ease_out-ticks"].enabled = ease_out_enabled
  ease_out_checkbox.state = ease_out_setting.enabled
  ease_out_checkbox.enabled = enabled
  ease_out_duration_field.text = tostring(ease_out_setting.duration)
  ease_out_duration_field.enabled = ease_out_enabled

  local custom_off_color_setting = power.custom_off_color
  local custom_off_color_enabled = enabled and custom_off_color_setting.enabled
  local custom_off_color_checkbox = controls["custom-off-color-enabled"]
  custom_off_color_checkbox.state = custom_off_color_setting.enabled
  custom_off_color_checkbox.enabled = enabled
  local brightness_field = controls["custom-off-color-brightness"]
  brightness_field.text = tostring(custom_off_color_setting.brightness)
  brightness_field.enabled = custom_off_color_enabled
  panel.tags = {revision = settings.revision}
  update_live_values(panel, entity)
end

return {
  get_definition = get_definition,
  update = update,
  rebuild = rebuild,
  update_live_values = update_live_values,
}
