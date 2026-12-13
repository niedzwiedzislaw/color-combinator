
local connector = defines.wire_connector_id

local function status_name(status)
  for name, value in pairs(defines.entity_status) do
    if value == status then
      return name
    end
  end
  return tostring(status)
end

local function describe_network(entity, wire_id)
  local network = entity.get_circuit_network(wire_id)
  if not network then
    return "none"
  end
  local parts = {}
  for _, signal in pairs(network.signals or {}) do
    table.insert(parts, signal.signal.name .. "=" .. signal.count)
  end
  return "#" .. network.network_id .. " {" .. table.concat(parts, ", ") .. "}"
end

local function describe_connections(entity, wire_id)
  local parts = {}
  for _, connection in pairs(entity.get_wire_connector(wire_id, true).connections) do
    local owner = connection.target.owner
    table.insert(parts, owner.name .. (connection.origin == defines.wire_origin.script and "(script)" or ""))
  end
  return "[" .. table.concat(parts, ", ") .. "]"
end

local function describe_driver(driver)
  if not (driver and driver.valid) then
    return "driver INVALID"
  end
  local behavior = driver.get_or_create_control_behavior()
  local section = behavior.get_section(1)
  local parts = {}
  for _, filter in pairs(section and section.filters or {}) do
    if filter.value then
      table.insert(parts, filter.value.name .. "=" .. tostring(filter.min))
    end
  end
  return "driver enabled=" .. tostring(behavior.enabled) .. " slots {" .. table.concat(parts, ", ") .. "}"
end

local function print_state(player)
  player.print("Color Combinator " .. tostring(script.active_mods["color-combinator"]))
  local placed = 0
  for _, surface in pairs(game.surfaces) do
    placed = placed + surface.count_entities_filtered({name = "color-combinator"})
  end
  local registered = storage.color_combinator_drivers or {}
  player.print("placed=" .. placed .. " registered=" .. table_size(registered))
  for unit_number, state in pairs(registered) do
    local entity = state.entity
    if not (entity and entity.valid) then
      player.print("#" .. unit_number .. " entity INVALID")
    else
      player.print("#" .. unit_number .. " status=" .. status_name(entity.status) .. " " .. describe_driver(state.driver))
      player.print("  in red " .. describe_network(entity, connector.combinator_input_red)
        .. " | in green " .. describe_network(entity, connector.combinator_input_green))
      player.print("  out red " .. describe_network(entity, connector.combinator_output_red)
        .. " " .. describe_connections(entity, connector.combinator_output_red))
      player.print("  out green " .. describe_network(entity, connector.combinator_output_green)
        .. " " .. describe_connections(entity, connector.combinator_output_green))
    end
  end
end

commands.add_command("color-combinator-debug", "Print Color Combinator runtime state.", function(command)
  local player = command.player_index and game.get_player(command.player_index)
  print_state(player or {print = print})
end)
