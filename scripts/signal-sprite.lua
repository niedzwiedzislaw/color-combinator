
local signal_sprite = {}

local sprite_prefixes = {
  virtual = "virtual-signal",
}

local function get_prefix(signal_id)
  local signal_type = signal_id.type or "item"
  return sprite_prefixes[signal_type] or signal_type
end

function signal_sprite.get(signal_id)
  return get_prefix(signal_id) .. "/" .. signal_id.name
end

function signal_sprite.rich_text(signal_id)
  local quality = signal_id.quality
  local quality_text = quality and quality ~= "normal" and (",quality=" .. quality) or ""
  return "[" .. get_prefix(signal_id) .. "=" .. signal_id.name .. quality_text .. "]"
end

return signal_sprite
