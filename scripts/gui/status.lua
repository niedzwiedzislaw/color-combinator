
local status_displays = {
  [defines.entity_status.working] = {
    sprite = "utility/status_working",
    caption = {"color-combinator-gui.status-working"},
  },
  [defines.entity_status.low_power] = {
    sprite = "utility/status_yellow",
    caption = {"color-combinator-gui.status-low-power"},
  },
  [defines.entity_status.no_power] = {
    sprite = "utility/status_not_working",
    caption = {"color-combinator-gui.status-no-power"},
  },
}

local function get_display(entity)
  return status_displays[entity.status] or status_displays[defines.entity_status.working]
end

local function get_definition(entity)
  local display = get_display(entity)
  return {
    type = "flow",
    name = "status",
    direction = "horizontal",
    style_mods = {vertical_align = "center", horizontal_spacing = 6},
    children = {
      {type = "sprite", name = "status-icon", sprite = display.sprite},
      {type = "label", name = "status-caption", caption = display.caption},
    },
  }
end

local function update(element, entity)
  local display = get_display(entity)
  element["status-icon"].sprite = display.sprite
  element["status-caption"].caption = display.caption
end

return {
  get_definition = get_definition,
  update = update,
}
