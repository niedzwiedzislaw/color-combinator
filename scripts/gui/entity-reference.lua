local ENTITY_NAME = "color-combinator"
local GHOSTS_KEY = "color_combinator_gui_ghosts"

local function is_controller_ghost(entity)
  return entity and entity.valid and entity.name == "entity-ghost" and entity.ghost_name == ENTITY_NAME
end

local function get_ghosts()
  storage[GHOSTS_KEY] = storage[GHOSTS_KEY] or {}
  return storage[GHOSTS_KEY]
end

local function get_tags(entity, player_index, tags)
  tags = tags or {}
  if is_controller_ghost(entity) then
    if not player_index then
      error("Color Combinator ghost GUI references require a player index")
    end
    tags.ghost_player_index = player_index
  else
    if not entity.unit_number then
      error("Color Combinator GUI references require an entity unit number")
    end
    tags.unit_number = entity.unit_number
  end
  return tags
end

local function track_ghost(player_index, entity)
  get_ghosts()[player_index] = entity
end

local function get_entity(tags)
  if tags.ghost_player_index then
    local ghost = get_ghosts()[tags.ghost_player_index]
    return is_controller_ghost(ghost) and ghost or nil
  end
  if not tags.unit_number then
    return nil
  end
  local entity = game.get_entity_by_unit_number(tags.unit_number)
  return entity and entity.valid and entity or nil
end

local function clear_ghost(player_index)
  if player_index then
    local ghosts = storage[GHOSTS_KEY]
    if ghosts then
      ghosts[player_index] = nil
    end
  end
end

return {
  get_tags = get_tags,
  track_ghost = track_ghost,
  get_entity = get_entity,
  clear_ghost = clear_ghost,
  is_controller_ghost = is_controller_ghost,
}
