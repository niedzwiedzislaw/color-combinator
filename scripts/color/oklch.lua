local flib_math = require("__flib__.math")

local oklch = {}

local GAMUT_ITERATIONS = 32

local function linear_srgb_to_oklab(linear_red, linear_green, linear_blue)
  local l = 0.4122214708 * linear_red + 0.5363325363 * linear_green + 0.0514459929 * linear_blue
  local m = 0.2119034982 * linear_red + 0.6806995451 * linear_green + 0.1073969566 * linear_blue
  local s = 0.0883024619 * linear_red + 0.2817188376 * linear_green + 0.6299787005 * linear_blue

  local l_root = l ^ (1 / 3)
  local m_root = m ^ (1 / 3)
  local s_root = s ^ (1 / 3)

  return {
    lightness = 0.2104542553 * l_root + 0.7936177850 * m_root - 0.0040720468 * s_root,
    a = 1.9779984951 * l_root - 2.4285922050 * m_root + 0.4505937099 * s_root,
    b = 0.0259040371 * l_root + 0.7827717662 * m_root - 0.8086757660 * s_root,
  }
end

local function oklab_to_linear_srgb(lightness, a, b)
  local l_root = lightness + 0.3963377774 * a + 0.2158037573 * b
  local m_root = lightness - 0.1055613458 * a - 0.0638541728 * b
  local s_root = lightness - 0.0894841775 * a - 1.2914855480 * b

  local l = l_root * l_root * l_root
  local m = m_root * m_root * m_root
  local s = s_root * s_root * s_root

  return {
    red = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
    green = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
    blue = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
  }
end

local function in_srgb_gamut(rgb)
  return rgb.red >= 0 and rgb.red <= 1
    and rgb.green >= 0 and rgb.green <= 1
    and rgb.blue >= 0 and rgb.blue <= 1
end

local function linear_srgb_to_rgb_component(component)
  local gamma_corrected
  if component <= 0.0031308 then
    gamma_corrected = 12.92 * component
  else
    gamma_corrected = 1.055 * (component ^ (1 / 2.4)) - 0.055
  end
  return math.floor(flib_math.clamp(gamma_corrected, 0, 1) * 255 + 0.5)
end

local function gamut_mapped_chroma(lightness, cos_hue, sin_hue, fraction)
  if lightness == 0 or lightness == 1 then
    return 0
  end

  local l = 0.3963377774 * cos_hue + 0.2158037573 * sin_hue
  local m = -0.1055613458 * cos_hue - 0.0638541728 * sin_hue
  local s = -0.0894841775 * cos_hue - 1.2914855480 * sin_hue
  local matrices = {
    {4.0767416621, -3.3077115913, 0.2309699292},
    {-1.2684380046, 2.6097574011, -0.3413193965},
    {-0.0041960863, -0.7034186147, 1.7076147010},
  }
  local search_bound = 4
  local boundaries = {0, search_bound}
  for _, row in ipairs(matrices) do
    local c0 = lightness ^ 3 * (row[1] + row[2] + row[3])
    local c1 = 3 * lightness ^ 2 * (row[1] * l + row[2] * m + row[3] * s)
    local c2 = 3 * lightness * (row[1] * l * l + row[2] * m * m + row[3] * s * s)
    local c3 = row[1] * l ^ 3 + row[2] * m ^ 3 + row[3] * s ^ 3
    local function channel(chroma)
      return ((c3 * chroma + c2) * chroma + c1) * chroma + c0
    end
    local critical = {0, search_bound}
    local discriminant = 4 * c2 * c2 - 12 * c3 * c1
    if math.abs(c3) < 1e-14 then
      if math.abs(c2) >= 1e-14 then
        critical[#critical + 1] = -c1 / (2 * c2)
      end
    elseif discriminant >= 0 then
      local root = math.sqrt(discriminant)
      critical[#critical + 1] = (-2 * c2 - root) / (6 * c3)
      critical[#critical + 1] = (-2 * c2 + root) / (6 * c3)
    end
    table.sort(critical)
    for i = 1, #critical - 1 do
      local left = math.max(0, critical[i])
      local right = math.min(search_bound, critical[i + 1])
      if left < right then
        for _, limit in ipairs({0, 1}) do
          local left_value = channel(left) - limit
          local right_value = channel(right) - limit
          if left_value * right_value < 0 then
            local low, high = left, right
            for _ = 1, GAMUT_ITERATIONS do
              local mid = (low + high) / 2
              if (channel(mid) - limit) * left_value > 0 then
                low = mid
              else
                high = mid
              end
            end
            boundaries[#boundaries + 1] = (low + high) / 2
          end
        end
      end
    end
  end

  table.sort(boundaries)
  local function is_in_gamut(chroma)
    return in_srgb_gamut(oklab_to_linear_srgb(lightness, chroma * cos_hue, chroma * sin_hue))
  end
  local function highest_in_gamut(limit)
    for i = #boundaries - 1, 1, -1 do
      local upper = math.min(boundaries[i + 1], limit)
      if upper > boundaries[i] then
        if is_in_gamut(upper) then return upper end
        local lower = (boundaries[i] + upper) / 2
        if is_in_gamut(lower) then
          for _ = 1, GAMUT_ITERATIONS do
            local candidate = (lower + upper) / 2
            if is_in_gamut(candidate) then
              lower = candidate
            else
              upper = candidate
            end
          end
          return lower
        end
      end
    end
    return 0
  end

  local target = highest_in_gamut(search_bound) * fraction
  if is_in_gamut(target) then
    return target
  end
  return highest_in_gamut(target)
end

function oklch.to_rgb(lightness, chroma, hue)
  lightness = flib_math.clamp(lightness, 0, 100) / 100
  chroma = flib_math.clamp(chroma, 0, 100) / 100
  hue = flib_math.clamp(hue, 0, 360) % 360

  local hue_radians = hue * math.pi / 180
  local cos_hue = math.cos(hue_radians)
  local sin_hue = math.sin(hue_radians)
  if chroma > 0 then
    chroma = gamut_mapped_chroma(lightness, cos_hue, sin_hue, chroma)
  end

  local rgb = oklab_to_linear_srgb(lightness, chroma * cos_hue, chroma * sin_hue)

  return {
    red = linear_srgb_to_rgb_component(rgb.red),
    green = linear_srgb_to_rgb_component(rgb.green),
    blue = linear_srgb_to_rgb_component(rgb.blue),
  }
end

function oklch.hue_difference(start_hue, target_hue)
  local difference = (target_hue - start_hue) % 360
  if difference > 180 then
    difference = difference - 360
  end
  return difference
end

function oklch.interpolate(start, target, progress)
  local hue = (start.hue + oklch.hue_difference(start.hue, target.hue) * progress) % 360
  return {
    hue = hue,
    lightness = start.lightness + (target.lightness - start.lightness) * progress,
    chroma = start.chroma + (target.chroma - start.chroma) * progress,
  }
end

return oklch
