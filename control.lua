require("scripts.color.hsv")
local controller = require("scripts.color-combinator")
local gui = require("scripts.gui")
require("scripts.debug-command")

script.on_configuration_changed(function(event)
  controller.on_configuration_changed(event)
  gui.on_configuration_changed(event)
end)
