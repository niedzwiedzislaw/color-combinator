
local flib_gui = require("__flib__.gui")
local window_panel = require("scripts.gui.window")
local entity_reference = require("scripts.gui.entity-reference")
local controller_copy = require("scripts.controller-copy")

local ENTITY_NAME = "color-combinator"
local WINDOW_NAME = "color-combinator-window"
local GUI_LAYOUT_VERSION = 1

local on_close_button_clicked

local function build_window(player, entity, player_index)
  local _, window = flib_gui.add(player.gui.screen, {
    type = "frame",
    name = WINDOW_NAME,
    direction = "vertical",
    tags = entity_reference.get_tags(entity, player_index, {gui_layout_version = GUI_LAYOUT_VERSION}),
    elem_mods = {auto_center = true},
  })
  flib_gui.add(window, window_panel.get_definition(window, entity, player_index, on_close_button_clicked))
  window_panel.initialize(window["window-panel"], entity)

  return window
end

local function destroy_gui(player, player_index)
  for _, name in ipairs({WINDOW_NAME, "color-combinator-signals-popup", "color-combinator-network-tooltip"}) do
    local element = player.gui.screen[name]
    if element then
      element.destroy()
    end
  end
  entity_reference.clear_ghost(player_index or player.index)
end

local function update_window_settings(player)
  local window = player.gui.screen[WINDOW_NAME]
  if not window then
    return
  end

  local entity = entity_reference.get_entity(window.tags)
  if not (entity and entity.valid) then
    destroy_gui(player, player.index)
    return
  end

  local panel = window["window-panel"]
  local settings_tabs = panel and panel.content and panel.content["settings-tabs"]
  if not window.tags or window.tags.gui_layout_version ~= GUI_LAYOUT_VERSION
    or not settings_tabs or not settings_tabs["color-settings"] or not settings_tabs["power-settings"] then
    destroy_gui(player, player.index)
    if entity_reference.is_controller_ghost(entity) then
      entity_reference.track_ghost(player.index, entity)
    end
    player.opened = build_window(player, entity, player.index)
    return
  end
  window_panel.update_settings(panel, entity, player.index)
end

local function update_open_windows()
  for _, player in pairs(game.connected_players) do
    local window = player.gui.screen[WINDOW_NAME]
    if window then
      local entity = entity_reference.get_entity(window.tags)
      if entity then
        window_panel.update_live_values(window["window-panel"], entity)
      else
        destroy_gui(player, player.index)
      end
    end
  end
end

local function update_settings_for_entity(entity)
  if not (entity and entity.valid) then
    return
  end

  for _, player in pairs(game.connected_players) do
    local window = player.gui.screen[WINDOW_NAME]
    if window and entity_reference.get_entity(window.tags) == entity then
      update_window_settings(player)
    end
  end
end

controller_copy.set_settings_pasted_handler(update_settings_for_entity)

local function on_configuration_changed()
  for _, player in pairs(game.players) do
    update_window_settings(player)
  end
end

script.on_event(defines.events.on_player_joined_game, function(event)
  update_window_settings(game.get_player(event.player_index))
end)

local function dispatch_gui_event(event)
  if not flib_gui.dispatch(event) then
    return false
  end

  local element = event.element
  local tags = element and element.valid and element.tags
  if tags and (tags.unit_number or tags.ghost_player_index) then
    update_settings_for_entity(entity_reference.get_entity(tags))
  end
  return true
end

on_close_button_clicked = function(event)
  destroy_gui(game.get_player(event.player_index), event.player_index)
end

flib_gui.add_handlers({
  close_button = on_close_button_clicked,
})

script.on_event(defines.events.on_gui_opened, function(event)
  local entity = event.entity
  if event.gui_type ~= defines.gui_type.entity or not (entity and entity.valid) then
    return
  end
  local is_ghost = entity_reference.is_controller_ghost(entity)
  if entity.name ~= ENTITY_NAME and not is_ghost then
    return
  end

  local player = game.get_player(event.player_index)
  destroy_gui(player, event.player_index)
  if is_ghost then
    entity_reference.track_ghost(event.player_index, entity)
  end
  player.opened = build_window(player, entity, event.player_index)
end)

script.on_event(defines.events.on_gui_closed, function(event)
  local element = event.element
  if element and element.valid and element.name == WINDOW_NAME then
    destroy_gui(game.get_player(event.player_index), event.player_index)
  end
end)

script.on_event(defines.events.on_gui_click, dispatch_gui_event)
script.on_event(defines.events.on_gui_elem_changed, dispatch_gui_event)
script.on_event(defines.events.on_gui_checked_state_changed, dispatch_gui_event)
script.on_event(defines.events.on_gui_text_changed, dispatch_gui_event)
script.on_event(defines.events.on_gui_confirmed, dispatch_gui_event)
script.on_nth_tick(1, update_open_windows)

return {on_configuration_changed = on_configuration_changed}
