local network = require("scripts.gui.network")
local preview = require("scripts.gui.preview")
local color_settings = require("scripts.gui.color-settings")
local power_settings = require("scripts.gui.power-settings")
local signals = require("scripts.gui.signals")
local status = require("scripts.gui.status")
local titlebar = require("scripts.gui.titlebar")

local CONTENT_MIN_WIDTH = 420

local function get_status_bar_definition(entity)
  return {
    type = "frame",
    name = "status-bar",
    style = "subheader_frame",
    direction = "horizontal",
    style_mods = {horizontally_stretchable = true},
    children = {
      network.get_status_definition(entity, "input"),
      {
        type = "empty-widget",
        style_mods = {horizontally_stretchable = true},
      },
      network.get_status_definition(entity, "output"),
    },
  }
end

local function get_settings_tabs_definition(entity, player_index)
  return {
    type = "tabbed-pane",
    name = "settings-tabs",
    style_mods = {horizontally_stretchable = true},
    children = {
      {
        type = "tab",
        name = "color-settings-tab",
        caption = {"color-combinator-gui.color-settings"},
        style_mods = {font_color = {r = 1, g = 1, b = 1}},
      },
      color_settings.get_definition(entity, player_index),
      {
        type = "tab",
        name = "power-settings-tab",
        caption = {"color-combinator-gui.power-management"},
        style_mods = {font_color = {r = 1, g = 1, b = 1}},
      },
      power_settings.get_definition(entity, player_index),
    },
  }
end

local function get_definition(window, entity, player_index, close_handler)
  return {
    titlebar.get_definition(window, entity, close_handler),
    {
      type = "frame",
      name = "window-panel",
      style = "inside_shallow_frame",
      direction = "vertical",
      children = {
        get_status_bar_definition(entity),
        {
          type = "flow",
          name = "content",
          direction = "vertical",
          style_mods = {padding = 12, vertical_spacing = 8, minimal_width = CONTENT_MIN_WIDTH},
          children = {
            status.get_definition(entity),
            preview.get_definition(entity),
            get_settings_tabs_definition(entity, player_index),
            signals.get_sections_definition(entity),
          },
        }
      },
    },
  }
end

local function initialize(element, entity)
  local settings_tabs = element.content["settings-tabs"]
  settings_tabs.add_tab(settings_tabs["color-settings-tab"], settings_tabs["color-settings"])
  settings_tabs.add_tab(settings_tabs["power-settings-tab"], settings_tabs["power-settings"])
  settings_tabs.selected_tab_index = 1
  color_settings.update_live_values(settings_tabs["color-settings"], entity)
  power_settings.update_live_values(settings_tabs["power-settings"], entity)
end

local function update_live_values(element, entity)
  local panel = element
  local status_bar = panel["status-bar"]
  network.update_status(status_bar["input-status"], entity, "input")
  network.update_status(status_bar["output-status"], entity, "output")

  local content = panel.content
  status.update(content["status"], entity)
  local signal_sections = content["signal-sections"]
  local input_table = signal_sections["input-section"]["signal-table-frame"]["input-signals"]
  signals.update_table(input_table, signals.get_input_container_definition(entity))

  local output_table = signal_sections["output-section"]["signal-table-frame"]["signal-table"]
  signals.update_table(output_table, signals.get_output_container_definition(entity))

  local settings_tabs = content["settings-tabs"]
  local color_panel = settings_tabs and settings_tabs["color-settings"]
  if color_panel then
    color_settings.update_live_values(color_panel, entity)
  end
  local power_panel = settings_tabs and settings_tabs["power-settings"]
  if power_panel then
    power_settings.update_live_values(power_panel, entity)
  end
end

local function update_settings(element, entity)
  local settings_tabs = element.content["settings-tabs"]
  color_settings.update(settings_tabs["color-settings"], entity)
  power_settings.update(settings_tabs["power-settings"], entity)
end

local function rebuild_settings(element, entity, player_index)
  local settings_tabs = element.content["settings-tabs"]
  color_settings.rebuild(settings_tabs["color-settings"], entity, player_index)
  power_settings.rebuild(settings_tabs["power-settings"], entity, player_index)
end

return {
  get_definition = get_definition,
  initialize = initialize,
  update_live_values = update_live_values,
  update_settings = update_settings,
  rebuild_settings = rebuild_settings,
}
