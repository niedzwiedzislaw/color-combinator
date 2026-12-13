
local hsv = require("scripts.color.hsv")
local oklch = require("scripts.color.oklch")
local hsluv = require("scripts.color.hsluv")
local controller_settings = require("scripts.controller-settings")
local controller_copy = require("scripts.controller-copy")

local ENTITY_NAME = "color-combinator"
local DRIVER_NAME = "color-combinator-output"
local INPUT_RED = defines.wire_connector_id.combinator_input_red
local INPUT_GREEN = defines.wire_connector_id.combinator_input_green
local OUTPUT_CONNECTORS = {
  {defines.wire_connector_id.combinator_output_red, defines.wire_connector_id.circuit_red},
  {defines.wire_connector_id.combinator_output_green, defines.wire_connector_id.circuit_green},
}
local OUTPUT_COMPONENTS = {"red", "green", "blue"}
local STORAGE_KEY = "color_combinator_drivers"

local function clamp(value, minimum, maximum)
  return math.max(minimum, math.min(maximum, value))
end

local function get_or_create_driver_registry()
  storage[STORAGE_KEY] = storage[STORAGE_KEY] or {}
  return storage[STORAGE_KEY]
end

local function read_input_signal(entity, setting)
  if not setting.signal then
    return 0
  end
  return entity.get_signal(setting.signal, INPUT_RED, INPUT_GREEN) or 0
end

local function read_power_signal(entity, power_settings)
  if not power_settings.passthrough_enabled then
    return 0
  end

  return read_input_signal(entity, power_settings.input)
end

local function read_target_color(entity, settings)
  if settings.input_color_mode == "oklch" then
    local input = settings.oklch_input
    return {
      hue = clamp(read_input_signal(entity, input.hue), 0, 360),
      saturation = clamp(read_input_signal(entity, input.chroma), 0, 100),
      value = clamp(read_input_signal(entity, input.lightness), 0, 100),
      input_color_mode = "oklch",
    }
  elseif settings.input_color_mode == "hsluv" then
    local input = settings.hsluv_input
    return {
      hue = clamp(read_input_signal(entity, input.hue), 0, 360),
      saturation = clamp(read_input_signal(entity, input.saturation), 0, 100),
      value = clamp(read_input_signal(entity, input.lightness), 0, 100),
      input_color_mode = "hsluv",
    }
  end

  local input = settings.input
  return {
    hue = clamp(read_input_signal(entity, input.hue), 0, 359),
    saturation = clamp(read_input_signal(entity, input.saturation), 0, 100),
    value = clamp(read_input_signal(entity, input.value), 0, 100),
    input_color_mode = "hsv",
  }
end

local function copy_color(color_value)
  return {
    hue = color_value.hue,
    saturation = color_value.saturation,
    value = color_value.value,
    input_color_mode = color_value.input_color_mode or "hsv",
  }
end

local function same_color(first, second)
  return first.hue == second.hue
    and first.saturation == second.saturation
    and first.value == second.value
    and (first.input_color_mode or "hsv") == (second.input_color_mode or "hsv")
end

local function get_power_off_color(power_settings, target)
  local custom_color = power_settings.custom_off_color
  if custom_color.enabled then
    return {
      hue = target.hue,
      saturation = target.saturation,
      value = custom_color.brightness,
      input_color_mode = target.input_color_mode,
    }
  end
  return {
    hue = 0,
    saturation = 0,
    value = 0,
    input_color_mode = target.input_color_mode,
  }
end

local function connect_driver(entity, driver)
  for _, pair in ipairs(OUTPUT_CONNECTORS) do
    local output = entity.get_wire_connector(pair[1], true)
    local input = driver.get_wire_connector(pair[2], true)
    if not output or not input then
      error("Color Combinator could not obtain output wire connectors")
    end
    if not output.is_connected_to(input, defines.wire_origin.script)
      and not output.connect_to(input, false, defines.wire_origin.script) then
      error("Color Combinator could not connect its output driver")
    end
  end
end

local function register_entity(entity)
  if not (entity and entity.valid and entity.name == ENTITY_NAME and entity.unit_number) then
    return
  end

  local driver_registry = get_or_create_driver_registry()
  if driver_registry[entity.unit_number] then
    return
  end

  local behavior = entity.get_or_create_control_behavior()
  if not behavior then
    error("Color Combinator entity has no control behavior")
  end
  behavior.parameters = nil

  local driver = entity.surface.create_entity({
    name = DRIVER_NAME,
    position = entity.position,
    force = entity.force,
    create_build_effect_smoke = false,
  })
  if not driver then
    error("Color Combinator could not create its output driver")
  end
  driver.destructible = false
  local driver_behavior = driver.get_or_create_control_behavior()
  if not driver_behavior then
    error("Color Combinator output driver has no control behavior")
  end
  if not driver_behavior.get_section(1) and not driver_behavior.add_section() then
    error("Color Combinator could not initialize its output driver")
  end
  connect_driver(entity, driver)
  driver_registry[entity.unit_number] = {
    entity = entity,
    driver = driver,
  }
end

local function register_existing_entities()
  for _, surface in pairs(game.surfaces) do
    for _, driver in pairs(surface.find_entities_filtered({name = DRIVER_NAME})) do
      driver.destroy()
    end
  end

  storage[STORAGE_KEY] = {}
  storage.color_combinator_inputs = nil
  for _, surface in pairs(game.surfaces) do
    for _, entity in pairs(surface.find_entities_filtered({name = ENTITY_NAME})) do
      register_entity(entity)
    end
  end
end

local function add_output_slot(slots, signal, count)
  for index, slot in ipairs(slots) do
    if slot.signal.type == signal.type
      and slot.signal.name == signal.name
      and (slot.signal.quality or "normal") == (signal.quality or "normal") then
      slots[index].count = slot.count + count
      return
    end
  end

  table.insert(slots, {signal = signal, count = count})
end

local function update_output(driver, color, output_settings, power_settings, power_output_value)
  local values
  if color.input_color_mode == "oklch" then
    values = oklch.to_rgb(color.value, color.saturation, color.hue)
  elseif color.input_color_mode == "hsluv" then
    values = hsluv.to_rgb(color.hue, color.saturation, color.value)
  else
    values = hsv.to_rgb(color.hue, color.saturation, color.value)
  end
  local section = driver.get_or_create_control_behavior().get_section(1)
  if not section then
    error("Color Combinator output driver has no signal section")
  end

  local slots = {}
  for _, component in ipairs(OUTPUT_COMPONENTS) do
    local signal = output_settings[component].signal
    if signal then
      add_output_slot(slots, signal, values[component])
    end
  end

  local power_output_signal = power_settings.output.signal
  if power_settings.passthrough_enabled and power_output_signal
    and (power_output_value ~= 0 or power_settings.custom_off_color.enabled) then
    add_output_slot(slots, power_output_signal, power_output_value ~= 0 and power_output_value or 1)
  end

  local filters = {}
  for index, slot in ipairs(slots) do
    filters[index] = {
      value = {
        type = slot.signal.type,
        name = slot.signal.name,
        quality = slot.signal.quality or "normal",
      },
      min = slot.count,
      max = slot.count,
    }
  end
  section.filters = filters
end

local function start_transition(state, target, easing, kind)
  local duration = 0
  local same_color_mode = (state.color.input_color_mode or "hsv") == target.input_color_mode
  if easing.enabled and same_color_mode then
    local hue_difference = math.abs(hsv.hue_difference(state.color.hue, target.hue)) / 360
    local saturation_difference = math.abs(target.saturation - state.color.saturation) / 100
    local value_difference = math.abs(target.value - state.color.value) / 100
    local normalized_difference = math.max(hue_difference, saturation_difference, value_difference)
    duration = easing.duration * normalized_difference
  end
  if duration == 0 then
    state.color = copy_color(target)
    state.transition = nil
    if kind == "dim" then
      state.power_output_value = 0
    end
    return
  end

  state.transition = {
    start = copy_color(state.color),
    target = copy_color(target),
    duration = duration,
    elapsed = 0,
    kind = kind,
    easing_enabled = easing.enabled,
    easing_duration = easing.duration,
  }
end

local function start_brightening(state, target, easing)
  state.color.hue = target.hue
  state.color.saturation = target.saturation
  start_transition(state, target, easing, "brighten")
end

local function start_dimming(state, easing, power_settings, target)
  start_transition(state, get_power_off_color(power_settings, target), easing, "dim")
end

local function advance_transition(state)
  local transition = state.transition
  if not transition then
    return
  end

  transition.elapsed = transition.elapsed + 1
  local progress = math.min(transition.elapsed / transition.duration, 1)
  state.color = hsv.interpolate(transition.start, transition.target, progress)
  state.color.input_color_mode = transition.target.input_color_mode or "hsv"
  if progress == 1 then
    state.color = copy_color(transition.target)
    state.transition = nil
    if transition.kind == "dim" then
      state.power_output_value = 0
    end
  end
end

local function transition_settings_changed(transition, easing)
  return transition.easing_enabled ~= easing.enabled
    or transition.easing_duration ~= easing.duration
end

local function initialize_state(state, target, power_enabled, power_input_value, power_settings)
  state.color = copy_color(target)
  state.power_output_value = 0
  state.power_active = false
  if power_enabled then
    state.color = get_power_off_color(power_settings, target)
    if power_input_value ~= 0 then
      state.power_active = true
      state.power_output_value = power_input_value
      start_brightening(state, target, power_settings.ease_in)
    end
  else
    state.color = copy_color(target)
  end
  state.target_color = copy_color(target)
  state.passthrough_enabled = power_enabled
  state.custom_off_color_enabled = power_settings.custom_off_color.enabled
end

local function update_entities()
  local driver_registry = get_or_create_driver_registry()
  for unit_number, state in pairs(driver_registry) do
    local entity = state.entity
    local driver = state.driver
    if not (entity and entity.valid and entity.name == ENTITY_NAME) then
      if driver and driver.valid then
        driver.destroy()
      end
      controller_settings.remove(unit_number)
      driver_registry[unit_number] = nil
    else
      if not (driver and driver.valid) then
        driver_registry[unit_number] = nil
        register_entity(entity)
        local replacement = driver_registry[unit_number]
        for key, value in pairs(state) do
          if key ~= "entity" and key ~= "driver" then
            replacement[key] = value
          end
        end
        replacement.rendered_color = nil
        replacement.rendered_power_output_value = nil
        replacement.rendered_settings_revision = nil
        state = replacement
        driver = state.driver
      end
      if driver.surface ~= entity.surface or driver.position.x ~= entity.position.x or driver.position.y ~= entity.position.y then
        if not driver.teleport(entity.position, entity.surface) then
          error("Color Combinator could not move its output driver")
        end
      end
      if driver.force ~= entity.force then
        driver.force = entity.force
      end
      connect_driver(entity, driver)

      local settings = controller_settings.get(entity)
      local target = read_target_color(entity, settings)
      local power_settings = settings.power
      local power_input_value = read_power_signal(entity, power_settings)
      local power_enabled = power_settings.passthrough_enabled
      local power_active = power_enabled and power_input_value ~= 0
      local target_changed = not same_color(state.target_color or target, target)

      if not state.color then
        initialize_state(state, target, power_enabled, power_input_value, power_settings)
      elseif not power_enabled then
        state.color = copy_color(target)
        state.transition = nil
        state.power_output_value = 0
      elseif power_enabled and not state.passthrough_enabled and not power_active then
        state.color = get_power_off_color(power_settings, target)
        state.transition = nil
        state.power_output_value = 0
      end

      if state.color then
        if power_enabled then
          if power_active and not state.power_active then
            state.power_output_value = power_input_value
            start_brightening(state, target, power_settings.ease_in)
          elseif not power_active and state.power_active then
            start_dimming(state, power_settings.ease_out, power_settings, target)
          elseif power_active then
            state.power_output_value = power_input_value
            if target_changed and state.transition and state.transition.kind == "brighten" then
              start_brightening(state, target, power_settings.ease_in)
            elseif state.transition and state.transition.kind == "brighten"
              and transition_settings_changed(state.transition, power_settings.ease_in) then
              start_brightening(state, target, power_settings.ease_in)
            elseif target_changed and not state.transition then
              state.color = copy_color(target)
            end
          elseif state.transition and state.transition.kind == "dim"
            and (not same_color(state.transition.target,
              get_power_off_color(power_settings, target))
              or transition_settings_changed(state.transition, power_settings.ease_out)) then
            start_dimming(state, power_settings.ease_out, power_settings, target)
          elseif not state.transition then
            if power_settings.custom_off_color.enabled then
              local off_color = get_power_off_color(power_settings, target)
              if not same_color(state.color, off_color) then
                state.color = off_color
              end
            elseif state.custom_off_color_enabled then
              state.color.value = 0
            end
          end
        elseif target_changed then
          state.color = copy_color(target)
        end

        state.power_active = power_active
        state.passthrough_enabled = power_enabled
        state.custom_off_color_enabled = power_settings.custom_off_color.enabled
        state.target_color = copy_color(target)
        advance_transition(state)

        if not state.rendered_color or not same_color(state.rendered_color, state.color)
          or state.rendered_power_output_value ~= state.power_output_value
          or state.rendered_settings_revision ~= settings.revision then
          update_output(driver, state.color, settings.output, power_settings, state.power_output_value)
          state.rendered_color = copy_color(state.color)
          state.rendered_power_output_value = state.power_output_value
          state.rendered_settings_revision = settings.revision
        end
      end
      local status = entity.status
      driver.get_or_create_control_behavior().enabled = status ~= defines.entity_status.no_power
        and status ~= defines.entity_status.low_power
        and status ~= defines.entity_status.not_plugged_in_electric_network
    end
  end
end

local function register_built_entity(event)
  register_entity(event.entity)
  controller_copy.restore_tags(event.entity, event.tags)
end

local function register_cloned_entity(event)
  if event.destination.name == DRIVER_NAME then
    event.destination.destroy()
  else
    register_entity(event.destination)
    if event.destination.name == ENTITY_NAME then
      controller_copy.paste_settings(event)
    end
  end
end

script.on_init(register_existing_entities)
script.on_event({
  defines.events.on_built_entity,
  defines.events.on_robot_built_entity,
  defines.events.on_space_platform_built_entity,
  defines.events.script_raised_built,
  defines.events.script_raised_revive,
}, register_built_entity)
script.on_event(defines.events.on_entity_cloned, register_cloned_entity)
script.on_event(defines.events.on_entity_settings_pasted, controller_copy.paste_settings)
script.on_event(defines.events.on_player_setup_blueprint, controller_copy.setup_blueprint)
script.on_event(defines.events.on_blueprint_settings_pasted, controller_copy.paste_blueprint)
script.on_event(defines.events.on_tick, update_entities)

return {on_configuration_changed = register_existing_entities}
