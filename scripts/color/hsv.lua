local flib_math = require("__flib__.math")

local hsv = {}

function hsv.hue_difference(start_hue, target_hue)
  local difference = (target_hue - start_hue) % 360
  if difference > 180 then
    difference = difference - 360
  end
  return difference
end

function hsv.to_rgb(h, s, v)
  h = flib_math.clamp(h, 0, 359)
  s = flib_math.clamp(s, 0, 100) / 100
  v = flib_math.clamp(v, 0, 100) / 100

  local chroma = v * s
  local hue_sector = h / 60
  local secondary = chroma * (1 - math.abs(hue_sector % 2 - 1))
  local match = v - chroma

  local red
  local green
  local blue

  if hue_sector < 1 then
    red, green, blue = chroma, secondary, 0
  elseif hue_sector < 2 then
    red, green, blue = secondary, chroma, 0
  elseif hue_sector < 3 then
    red, green, blue = 0, chroma, secondary
  elseif hue_sector < 4 then
    red, green, blue = 0, secondary, chroma
  elseif hue_sector < 5 then
    red, green, blue = secondary, 0, chroma
  else
    red, green, blue = chroma, 0, secondary
  end

  local function to_rgb_component(component)
    return math.floor((component + match) * 255 + 0.5)
  end

  return {
    red = to_rgb_component(red),
    green = to_rgb_component(green),
    blue = to_rgb_component(blue),
  }
end

function hsv.interpolate(start, target, progress)
  local hue = (start.hue + hsv.hue_difference(start.hue, target.hue) * progress) % 360
  return {
    hue = hue,
    saturation = start.saturation + (target.saturation - start.saturation) * progress,
    value = start.value + (target.value - start.value) * progress,
  }
end

return hsv
