local HEADER_STYLE = "logistic_section_subheader_frame"
local REPEATED_HEADER_STYLE = "logistic_section_repeated_subheader_frame"
local HEADER_PADDING = 8
local BODY_PADDING = 8

local function get_section_name(section)
  return section.key .. "-accordion-section"
end

local function get_header_name(section)
  return section.key .. "-accordion-header"
end

local function get_body_name(section)
  return section.key .. "-accordion-body"
end

local function get_section_definition(section, index, selected)
  return {
    type = "flow",
    name = get_section_name(section),
    direction = "vertical",
    style_mods = {vertical_spacing = 0, horizontally_stretchable = true},
    children = {
      {
        type = "frame",
        name = get_header_name(section),
        style = index == 1 and HEADER_STYLE or REPEATED_HEADER_STYLE,
        direction = "horizontal",
        style_mods = {
          horizontally_stretchable = true,
          left_padding = HEADER_PADDING,
          right_padding = HEADER_PADDING,
        },
        children = {
          {
            type = "radiobutton",
            name = section.header_name,
            style = "caption_radiobutton",
            state = selected,
            caption = section.caption,
            tags = section.tags,
            style_mods = {font_color = {r = 1, g = 1, b = 1}},
            handler = section.handler,
          },
        },
      },
      {
        type = "frame",
        name = get_body_name(section),
        style = "search_popup_frame",
        direction = "vertical",
        visible = selected,
        style_mods = {padding = BODY_PADDING, right_margin = 0, horizontally_stretchable = true},
        children = {section.content},
      },
    },
  }
end

local function get_definition(name, sections, selected_key)
  local children = {}
  for index, section in ipairs(sections) do
    children[#children + 1] = get_section_definition(section, index, section.key == selected_key)
  end
  return {
    type = "frame",
    name = name,
    style = "deep_frame_in_shallow_frame",
    direction = "vertical",
    style_mods = {horizontally_stretchable = true},
    children = children,
  }
end

local function get_content(panel, section)
  return panel[get_section_name(section)][get_body_name(section)][section.content_name]
end

local function get_visible_content(panel, sections)
  if not panel then return nil end
  for _, section in ipairs(sections) do
    local section_panel = panel[get_section_name(section)]
    local body = section_panel and section_panel[get_body_name(section)]
    if body and body.visible then
      return body[section.content_name]
    end
  end
end

local function has_sections(panel, sections)
  if not panel then
    return false
  end
  for _, section in ipairs(sections) do
    local section_panel = panel[get_section_name(section)]
    local header = section_panel and section_panel[get_header_name(section)]
    local body = section_panel and section_panel[get_body_name(section)]
    if not (header and header[section.header_name] and body and body[section.content_name]) then
      return false
    end
  end
  return true
end

local function update(panel, sections, selected_key)
  for _, section in ipairs(sections) do
    local selected = section.key == selected_key
    local section_panel = panel[get_section_name(section)]
    section_panel[get_header_name(section)][section.header_name].state = selected
    section_panel[get_body_name(section)].visible = selected
  end
end

return {
  get_definition = get_definition,
  get_content = get_content,
  get_visible_content = get_visible_content,
  has_sections = has_sections,
  update = update,
}
