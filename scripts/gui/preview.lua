
local PREVIEW_HEIGHT = 150

local function get_definition(entity)
  return {
    type = "frame",
    name = "preview",
    style = "deep_frame_in_shallow_frame",
    style_mods = {horizontally_stretchable = true},
    children = {
      {
        type = "entity-preview",
        name = "entity-preview",
        elem_mods = {entity = entity},
        style_mods = {horizontally_stretchable = true, height = PREVIEW_HEIGHT},
      },
    },
  }
end

return {
  get_definition = get_definition,
}
