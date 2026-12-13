local deepcopy = require("util").copy
local STORAGE_KEY = "color_combinator_signal_settings"
local ENTITY_NAME = "color-combinator"
local SETTINGS_TAG = "color-combinator-settings"

local INPUT_COMPONENTS = {
  hue = "signal-H",
  saturation = "signal-S",
  value = "signal-V",
}

local OKLCH_INPUT_COMPONENTS = {
  lightness = "signal-L",
  chroma = "signal-C",
  hue = "signal-H",
}

local HSLUV_INPUT_COMPONENTS = {
  hue = "signal-H",
  saturation = "signal-S",
  lightness = "signal-L",
}

local INPUT_COLOR_MODES = {hsv = true, oklch = true, hsluv = true}

local OUTPUT_COMPONENTS = {
  red = "signal-red",
  green = "signal-green",
  blue = "signal-blue",
}

local POWER_BRIGHTNESS = {minimum = 0, maximum = 100}

local SIGNAL_PROTOTYPES = {
  item = "item", fluid = "fluid", virtual = "virtual_signal", entity = "entity",
  recipe = "recipe", ["space-location"] = "space_location", ["asteroid-chunk"] = "asteroid_chunk", quality = "quality",
}

local function get_default_power_settings()
  return {
    passthrough_enabled = false,
    input = {signal = {type = "virtual", name = "signal-lightning"}},
    output = {signal = {type = "virtual", name = "signal-lightning"}},
    ease_in = {enabled = false, duration = 20},
    ease_out = {enabled = false, duration = 20},
    custom_off_color = {enabled = false, brightness = 21},
  }
end

local function get_default_signals(components)
  local signals = {}
  for name, signal in pairs(components) do
    signals[name] = {signal = {type = "virtual", name = signal}}
  end
  return signals
end

local function get_default_settings()
  return {
    input = get_default_signals(INPUT_COMPONENTS),
    oklch_input = get_default_signals(OKLCH_INPUT_COMPONENTS),
    hsluv_input = get_default_signals(HSLUV_INPUT_COMPONENTS),
    output = get_default_signals(OUTPUT_COMPONENTS),
    input_color_mode = "hsv",
    power = get_default_power_settings(),
    revision = 0,
  }
end

local function ensure_power_settings(power)
  local defaults = get_default_power_settings()
  if type(power) ~= "table" then
    error("Invalid Color Combinator power settings")
  end
  if power.passthrough_enabled == nil then
    power.passthrough_enabled = defaults.passthrough_enabled
  end
  for _, side in ipairs({"input", "output"}) do
    if power[side] == nil then
      power[side] = defaults[side]
    end
  end
  for _, option in ipairs({"ease_in", "ease_out"}) do
    if power[option] == nil then
      power[option] = defaults[option]
    else
      if power[option].enabled == nil then
        power[option].enabled = defaults[option].enabled
      end
      if power[option].duration == nil then
        power[option].duration = defaults[option].duration
      end
    end
  end
  if power.custom_off_color == nil then
    power.custom_off_color = defaults.custom_off_color
  else
    if type(power.custom_off_color) ~= "table" then
      error("Invalid Color Combinator custom powered-off color settings")
    end
    if power.custom_off_color.enabled == nil then
      power.custom_off_color.enabled = defaults.custom_off_color.enabled
    end
    if power.custom_off_color.brightness == nil then
      power.custom_off_color.brightness = power.custom_off_color.value
        or defaults.custom_off_color.brightness
    end
    power.custom_off_color.hue = nil
    power.custom_off_color.saturation = nil
    power.custom_off_color.value = nil
  end
end

local function get_registry()
  storage[STORAGE_KEY] = storage[STORAGE_KEY] or {}
  return storage[STORAGE_KEY]
end

local function is_controller_ghost(entity)
  return entity and entity.valid and entity.name == "entity-ghost" and entity.ghost_name == ENTITY_NAME
end

local function save_entity_settings(entity, entity_settings)
  if is_controller_ghost(entity) then
    local tags = entity.tags or {}
    tags[SETTINGS_TAG] = entity_settings
    entity.tags = tags
  end
end

local function get_entity_settings(entity)
  local entity_settings
  if is_controller_ghost(entity) then
    local tags = entity.tags or {}
    entity_settings = tags[SETTINGS_TAG]
    if entity_settings == nil then
      entity_settings = get_default_settings()
    elseif type(entity_settings) ~= "table" then
      error("Invalid Color Combinator ghost settings")
    end
  else
    if not entity or not entity.unit_number then
      error("Cannot access controller settings without an entity unit number")
    end

    local registry = get_registry()
    entity_settings = registry[entity.unit_number]
    if not entity_settings then
      entity_settings = get_default_settings()
      registry[entity.unit_number] = entity_settings
    end
  end
  entity_settings.revision = entity_settings.revision or 0
  if entity_settings.oklch_input == nil then
    entity_settings.oklch_input = get_default_signals(OKLCH_INPUT_COMPONENTS)
  end
  if entity_settings.hsluv_input == nil then
    entity_settings.hsluv_input = get_default_signals(HSLUV_INPUT_COMPONENTS)
  end
  if entity_settings.input_color_mode == nil then
    entity_settings.input_color_mode = "hsv"
  elseif not INPUT_COLOR_MODES[entity_settings.input_color_mode] then
    error("Invalid Color Combinator input color mode settings")
  end
  if entity_settings.power == nil then
    entity_settings.power = get_default_power_settings()
  else
    ensure_power_settings(entity_settings.power)
  end

  save_entity_settings(entity, entity_settings)
  return entity_settings
end

local function get_component(entity, section, name, components)
  if not components[name] then
    error("Unknown " .. section .. " signal component: " .. tostring(name))
  end

  local entity_settings = get_entity_settings(entity)
  return entity_settings, entity_settings[section][name]
end

local function same_signal(first, second)
  if first == second then
    return true
  end
  if not first or not second then
    return false
  end

  return first.type == second.type
    and first.name == second.name
    and (first.quality or "normal") == (second.quality or "normal")
end

local function update_signal(settings, setting, signal)
  if same_signal(setting.signal, signal) then
    return
  end

  setting.signal = signal
  settings.revision = settings.revision + 1
end

local function update_value(settings, target, key, value)
  if target[key] == value then
    return
  end

  target[key] = value
  settings.revision = settings.revision + 1
end

local settings = {defaults = get_default_settings}

function settings.get(entity)
  return get_entity_settings(entity)
end

function settings.snapshot(entity)
  local snapshot = deepcopy(get_entity_settings(entity))
  snapshot.revision = nil
  return snapshot
end

local function valid_signal(signal)
  if signal == nil then return true end
  if type(signal) ~= "table" or type(signal.name) ~= "string" then return false end
  if signal.type ~= nil and type(signal.type) ~= "string" then return false end
  local group = SIGNAL_PROTOTYPES[signal.type or "item"]
  if not group or not prototypes[group][signal.name] then return false end
  if signal.quality ~= nil and (type(signal.quality) ~= "string" or not prototypes.quality[signal.quality]) then
    return false
  end
  return true
end

local function valid_components(section, components)
  if type(section) ~= "table" then return false end
  for name in pairs(components) do
    local component = section[name]
    if type(component) ~= "table" then return false end
    if not valid_signal(component.signal) then return false end
  end
  return true
end

local function valid_power_settings(power)
  if power == nil then return true end
  if type(power) ~= "table" then return false end
  if power.passthrough_enabled ~= nil and type(power.passthrough_enabled) ~= "boolean" then return false end
  for _, side in ipairs({"input", "output"}) do
    local setting = power[side]
    if setting ~= nil and (type(setting) ~= "table" or not valid_signal(setting.signal)) then
      return false
    end
  end
  for _, option in ipairs({"ease_in", "ease_out"}) do
    local setting = power[option]
    if setting ~= nil then
      if type(setting) ~= "table"
        or (setting.enabled ~= nil and type(setting.enabled) ~= "boolean")
        or (setting.duration ~= nil
          and (type(setting.duration) ~= "number" or setting.duration < 0 or setting.duration % 1 ~= 0)) then
        return false
      end
    end
  end
  local custom_off_color = power.custom_off_color
  if custom_off_color ~= nil then
    if type(custom_off_color) ~= "table"
      or (custom_off_color.enabled ~= nil and type(custom_off_color.enabled) ~= "boolean") then
      return false
    end
    local brightness = custom_off_color.brightness
    if brightness == nil then
      brightness = custom_off_color.value
    end
    if brightness ~= nil and (type(brightness) ~= "number"
      or brightness < POWER_BRIGHTNESS.minimum or brightness > POWER_BRIGHTNESS.maximum
      or brightness % 1 ~= 0) then
      return false
    end
  end
  return true
end

function settings.restore(destination, snapshot)
  if type(snapshot) ~= "table" or not valid_components(snapshot.input, INPUT_COMPONENTS)
    or (snapshot.oklch_input ~= nil and not valid_components(snapshot.oklch_input, OKLCH_INPUT_COMPONENTS))
    or (snapshot.hsluv_input ~= nil and not valid_components(snapshot.hsluv_input, HSLUV_INPUT_COMPONENTS))
    or not valid_components(snapshot.output, OUTPUT_COMPONENTS)
    or (snapshot.input_color_mode ~= nil and not INPUT_COLOR_MODES[snapshot.input_color_mode])
    or not valid_power_settings(snapshot.power) then
    log("Color Combinator: ignoring invalid or unavailable controller settings on paste")
    return
  end
  local restored = deepcopy(snapshot)
  restored.oklch_input = restored.oklch_input or get_default_signals(OKLCH_INPUT_COMPONENTS)
  restored.hsluv_input = restored.hsluv_input or get_default_signals(HSLUV_INPUT_COMPONENTS)
  restored.input_color_mode = restored.input_color_mode or "hsv"
  if restored.power == nil then
    restored.power = get_default_power_settings()
  else
    ensure_power_settings(restored.power)
  end
  restored.revision = get_entity_settings(destination).revision + 1
  if is_controller_ghost(destination) then
    save_entity_settings(destination, restored)
  else
    get_registry()[destination.unit_number] = restored
  end
end

local function get_power_side(side)
  if side ~= "input" and side ~= "output" then
    error("Unknown power signal side: " .. tostring(side))
  end
  return side
end

local function get_power_option(option)
  if option ~= "ease_in" and option ~= "ease_out" then
    error("Unknown power easing option: " .. tostring(option))
  end
  return option
end

function settings.set_input_signal(entity, name, signal)
  local entity_settings, setting = get_component(entity, "input", name, INPUT_COMPONENTS)
  update_signal(entity_settings, setting, signal)
  save_entity_settings(entity, entity_settings)
end

function settings.set_oklch_input_signal(entity, name, signal)
  local entity_settings, setting = get_component(entity, "oklch_input", name, OKLCH_INPUT_COMPONENTS)
  update_signal(entity_settings, setting, signal)
  save_entity_settings(entity, entity_settings)
end

function settings.set_hsluv_input_signal(entity, name, signal)
  local entity_settings, setting = get_component(entity, "hsluv_input", name, HSLUV_INPUT_COMPONENTS)
  update_signal(entity_settings, setting, signal)
  save_entity_settings(entity, entity_settings)
end

function settings.set_input_color_mode(entity, mode)
  if not INPUT_COLOR_MODES[mode] then
    error("Color Combinator input color mode must be hsv, oklch, or hsluv")
  end
  local entity_settings = get_entity_settings(entity)
  update_value(entity_settings, entity_settings, "input_color_mode", mode)
  save_entity_settings(entity, entity_settings)
end

function settings.set_output_signal(entity, name, signal)
  local entity_settings, setting = get_component(entity, "output", name, OUTPUT_COMPONENTS)
  update_signal(entity_settings, setting, signal)
  save_entity_settings(entity, entity_settings)
end

function settings.set_power_passthrough(entity, enabled)
  if type(enabled) ~= "boolean" then
    error("Power passthrough setting must be a boolean")
  end
  local entity_settings = get_entity_settings(entity)
  update_value(entity_settings, entity_settings.power, "passthrough_enabled", enabled)
  save_entity_settings(entity, entity_settings)
end

function settings.set_power_signal(entity, side, signal)
  side = get_power_side(side)
  local entity_settings = get_entity_settings(entity)
  update_signal(entity_settings, entity_settings.power[side], signal)
  save_entity_settings(entity, entity_settings)
end

function settings.set_power_ease_enabled(entity, option, enabled)
  option = get_power_option(option)
  if type(enabled) ~= "boolean" then
    error("Power easing setting must be a boolean")
  end
  local entity_settings = get_entity_settings(entity)
  update_value(entity_settings, entity_settings.power[option], "enabled", enabled)
  save_entity_settings(entity, entity_settings)
end

function settings.set_power_ease_duration(entity, option, duration)
  option = get_power_option(option)
  if type(duration) ~= "number" or duration < 0 or duration % 1 ~= 0 then
    error("Power easing duration must be a non-negative integer")
  end
  local entity_settings = get_entity_settings(entity)
  update_value(entity_settings, entity_settings.power[option], "duration", duration)
  save_entity_settings(entity, entity_settings)
end

function settings.set_power_custom_off_color_enabled(entity, enabled)
  if type(enabled) ~= "boolean" then
    error("Custom powered-off color setting must be a boolean")
  end
  local entity_settings = get_entity_settings(entity)
  update_value(entity_settings, entity_settings.power.custom_off_color, "enabled", enabled)
  save_entity_settings(entity, entity_settings)
end

function settings.set_power_custom_off_color_brightness(entity, brightness)
  if type(brightness) ~= "number" or brightness < POWER_BRIGHTNESS.minimum
    or brightness > POWER_BRIGHTNESS.maximum or brightness % 1 ~= 0 then
    error("Custom powered-off color brightness must be an integer from "
      .. POWER_BRIGHTNESS.minimum .. " to " .. POWER_BRIGHTNESS.maximum)
  end
  local entity_settings = get_entity_settings(entity)
  update_value(entity_settings, entity_settings.power.custom_off_color, "brightness", brightness)
  save_entity_settings(entity, entity_settings)
end

function settings.remove(unit_number)
  get_registry()[unit_number] = nil
end

return settings
