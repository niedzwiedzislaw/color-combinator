
local network_tooltip = require("scripts.gui.network-tooltip")

local DRIVER_NAME = "color-combinator-output"
local wire_connectors = {
  input = {
    red = defines.wire_connector_id.combinator_input_red,
    green = defines.wire_connector_id.combinator_input_green,
  },
  output = {
    red = defines.wire_connector_id.combinator_output_red,
    green = defines.wire_connector_id.combinator_output_green,
  },
}

local wire_colors = {"red", "green"}

local function has_external_connection(entity, connector_id)
  local connector = entity.get_wire_connector(connector_id, false)
  if not connector then
    return false
  end

  for _, connection in pairs(connector.connections) do
    if connection.target.owner.name ~= DRIVER_NAME then
      return true
    end
  end
  return false
end

local function get_connected_wires(entity, side)
  local connectors = wire_connectors[side]
  local red = has_external_connection(entity, connectors.red) and connectors.red or nil
  local green = has_external_connection(entity, connectors.green) and connectors.green or nil
  if red then
    return red, green
  end
  return green
end

local function get_networks(entity, side)
  if entity.name == "entity-ghost" then
    return {}
  end
  local networks = {}
  for _, color in ipairs(wire_colors) do
    local connector_id = wire_connectors[side][color]
    local network = entity.get_circuit_network(connector_id)
    if network and has_external_connection(entity, connector_id) then
      table.insert(networks, {color = color, id = network.network_id, signals = network.signals or {}})
    end
  end
  return networks
end

local function get_signals(entity, side)
  local networks = get_networks(entity, side)
  if side == "output" then
    return networks[1] and networks[1].signals or {}
  end

  local signals = {}
  for _, circuit_network in ipairs(networks) do
    for _, signal in ipairs(circuit_network.signals) do
      table.insert(signals, signal)
    end
  end
  return signals
end

local function get_caption(circuit_network)
  if not circuit_network then
    return ""
  end
  return string.format("[color=%s]%d[/color]", circuit_network.color, circuit_network.id)
end

local function get_tooltip(circuit_network)
  return circuit_network and network_tooltip.get(circuit_network) or ""
end

local function get_network_label_definition(circuit_network, name)
  return {
    type = "label",
    name = name,
    caption = get_caption(circuit_network),
    tooltip = get_tooltip(circuit_network),
    visible = circuit_network ~= nil,
  }
end

local function get_network_list_definition(entity, side)
  local networks = get_networks(entity, side)
  local networks_by_color = {}
  for _, circuit_network in ipairs(networks) do
    networks_by_color[circuit_network.color] = circuit_network
  end

  return {
    type = "flow",
    name = "network-list",
    direction = "horizontal",
    style_mods = {vertical_align = "center", horizontal_spacing = 0},
    children = {
      get_network_label_definition(networks_by_color.red, "red-network-label"),
      {
        type = "label",
        name = "network-separator",
        caption = ", ",
        visible = networks_by_color.red ~= nil and networks_by_color.green ~= nil,
      },
      get_network_label_definition(networks_by_color.green, "green-network-label"),
      {type = "label", name = "no-network", caption = {"color-combinator-gui.no-network"}, visible = #networks == 0},
    },
  }
end

local function get_status_definition(entity, side)
  return {
    type = "flow",
    name = side .. "-status",
    direction = "horizontal",
    style_mods = {vertical_align = "center"},
    children = {
      {
        type = "label",
        name = "network-caption",
        caption = {"color-combinator-gui." .. side .. "-network"},
        style = "bold_label",
        style_mods = {font_color = {r = 1, g = 1, b = 1}},
      },
      get_network_list_definition(entity, side),
    },
  }
end

local function update_status(element, entity, side)
  local networks_by_color = {}
  local networks = get_networks(entity, side)
  for _, circuit_network in ipairs(networks) do
    networks_by_color[circuit_network.color] = circuit_network
  end

  local network_list = element["network-list"]
  for index, color in ipairs(wire_colors) do
    local label = network_list[index == 1 and "red-network-label" or "green-network-label"]
    local circuit_network = networks_by_color[color]
    label.visible = circuit_network ~= nil
    label.caption = get_caption(circuit_network)
    label.tooltip = get_tooltip(circuit_network)
  end
  network_list["network-separator"].visible = networks_by_color.red ~= nil and networks_by_color.green ~= nil
  network_list["no-network"].visible = #networks == 0
end

return {
  get_status_definition = get_status_definition,
  update_status = update_status,
  get_networks = get_networks,
  get_signals = get_signals,
  get_connected_wires = get_connected_wires,
}
