local CLOSE_BUTTON = "color-combinator-close"

local function get_definition(window, entity, close_handler)
  return {
    type = "flow",
    name = "color-combinator-titlebar",
    direction = "horizontal",
    elem_mods = {drag_target = window},
    style_mods = {horizontal_spacing = 8},
    children = {
      {
        type = "label",
        style = "frame_title",
        caption = entity.localised_name,
        ignored_by_interaction = true,
        style_mods = {font_color = {r = 1, g = 1, b = 1}},
      },
      {
        type = "empty-widget",
        style = "draggable_space_header",
        ignored_by_interaction = true,
        style_mods = {horizontally_stretchable = true, height = 24, right_margin = 4},
      },
      {
        type = "sprite-button",
        name = CLOSE_BUTTON,
        style = "frame_action_button",
        sprite = "utility/close",
        hovered_sprite = "utility/close_black",
        clicked_sprite = "utility/close_black",
        tooltip = {"gui.close-instruction"},
        handler = {[defines.events.on_gui_click] = close_handler},
      },
    },
  }
end

return {
  get_definition = get_definition,
}
