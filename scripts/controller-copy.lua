local settings = require("scripts.controller-settings")

local ENTITY_NAME = "color-combinator"
local TAG = "color-combinator-settings"
local on_settings_pasted

local function is_controller(entity)
  return entity and entity.valid and entity.name == ENTITY_NAME
end

local function is_controller_ghost(entity)
  return entity and entity.valid and entity.name == "entity-ghost" and entity.ghost_name == ENTITY_NAME
end

local function read_settings(entity)
  if is_controller(entity) then return settings.snapshot(entity) end
  if is_controller_ghost(entity) then
    local tags = entity.tags
    return tags and tags[TAG] or settings.defaults()
  end
end

local function notify_settings_pasted(entity)
  if on_settings_pasted then
    on_settings_pasted(entity)
  end
end

local function paste_settings(event)
  local destination = event.destination
  if not (is_controller(destination) or is_controller_ghost(destination)) then return end
  if is_controller(destination) then
    destination.get_or_create_control_behavior().parameters = nil
  end
  local snapshot = read_settings(event.source)
  if not snapshot then return end
  if is_controller(destination) then
    settings.restore(destination, snapshot)
  else
    local tags = destination.tags or {}
    tags[TAG] = snapshot
    destination.tags = tags
  end
  notify_settings_pasted(destination)
end

local function usable_blueprint(stack)
  return stack and stack.valid and stack.valid_for_read and stack.is_blueprint and stack.is_blueprint_setup()
end

local function setup_blueprint(event)
  local blueprint = event.record
  if not blueprint then
    blueprint = event.stack
    if not usable_blueprint(blueprint) then
      local player = game.get_player(event.player_index)
      blueprint = player.blueprint_to_setup
      if not usable_blueprint(blueprint) then blueprint = player.cursor_stack end
      if not usable_blueprint(blueprint) then return end
    end
  end
  for index, entity in pairs(event.mapping.get()) do
    local snapshot = read_settings(entity)
    if snapshot then blueprint.set_blueprint_entity_tag(index, TAG, snapshot) end
  end
end

local function restore_tags(entity, tags)
  if is_controller(entity) and tags and tags[TAG] then
    settings.restore(entity, tags[TAG])
    notify_settings_pasted(entity)
  end
end

local function paste_blueprint(event)
  if is_controller(event.entity) then
    event.entity.get_or_create_control_behavior().parameters = nil
    restore_tags(event.entity, event.tags)
  end
end

return {
  paste_settings = paste_settings,
  set_settings_pasted_handler = function(handler)
    if handler ~= nil and type(handler) ~= "function" then
      error("Settings-pasted handler must be a function")
    end
    on_settings_pasted = handler
  end,
  setup_blueprint = setup_blueprint,
  paste_blueprint = paste_blueprint,
  restore_tags = restore_tags,
}
