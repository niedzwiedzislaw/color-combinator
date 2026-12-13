
local signal_sprite = require("scripts.signal-sprite")

local SIGNALS_PER_LINE = 5

local function get_signals_text(circuit_network)
  local lines = {}
  local line = {}
  for _, signal in ipairs(circuit_network.signals) do
    line[#line + 1] = string.format(
      "%s [color=white]%d[/color]",
      signal_sprite.rich_text(signal.signal),
      signal.count
    )
    if #line == SIGNALS_PER_LINE then
      lines[#lines + 1] = table.concat(line, "   ")
      line = {}
    end
  end
  if #line > 0 then
    lines[#lines + 1] = table.concat(line, "   ")
  end
  return table.concat(lines, "\n")
end

local function get(circuit_network)
  local signals = #circuit_network.signals > 0
    and get_signals_text(circuit_network)
    or {"color-combinator-gui.no-signals"}
  return {
    "",
    "[font=default-bold]",
    {
      "color-combinator-gui.circuit-network",
      string.format("[color=%s]%d[/color]", circuit_network.color, circuit_network.id),
    },
    "[/font]\n",
    "[font=default-semibold]",
    {"color-combinator-gui.signals-heading"},
    "[/font]\n",
    signals,
  }
end

return {get = get}
