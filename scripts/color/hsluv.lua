local flib_math = require("__flib__.math")

local hsluv = {}

local REF_U = 0.19783000664283
local REF_V = 0.46831999493879
local KAPPA = 903.2962962
local XYZ_TO_LINEAR_SRGB = {
  {3.240969941904521, -1.537383177570093, -0.498610760293},
  {-0.96924363628087, 1.87596750150772, 0.041555057407175},
  {0.05563007969699366, -0.20397695888897, 1.0569715142428786},
}

local function luv_to_linear_srgb(lightness, u, v)
  if lightness == 0 then
    return {0, 0, 0}
  end

  local var_u = u / (13 * lightness) + REF_U
  local var_v = v / (13 * lightness) + REF_V
  local y = lightness <= 8
    and lightness / KAPPA
    or ((lightness + 16) / 116) ^ 3
  local x = 9 * y * var_u / (4 * var_v)
  local z = y * (12 - 3 * var_u - 20 * var_v) / (4 * var_v)

  return {
    XYZ_TO_LINEAR_SRGB[1][1] * x + XYZ_TO_LINEAR_SRGB[1][2] * y + XYZ_TO_LINEAR_SRGB[1][3] * z,
    XYZ_TO_LINEAR_SRGB[2][1] * x + XYZ_TO_LINEAR_SRGB[2][2] * y + XYZ_TO_LINEAR_SRGB[2][3] * z,
    XYZ_TO_LINEAR_SRGB[3][1] * x + XYZ_TO_LINEAR_SRGB[3][2] * y + XYZ_TO_LINEAR_SRGB[3][3] * z,
  }
end

local function maximum_chroma(lightness, cos_hue, sin_hue)
  local y = lightness <= 8
    and lightness / KAPPA
    or ((lightness + 16) / 116) ^ 3
  local maximum = math.huge

  for _, row in ipairs(XYZ_TO_LINEAR_SRGB) do
    local coefficient_u = (9 * row[1] - 3 * row[3]) * y / 4
    local constant = coefficient_u * REF_U
      + ((row[2] - 5 * row[3]) * y) * REF_V
      + 3 * row[3] * y
    for _, limit in ipairs({0, 1}) do
      local coefficient_v = (row[2] - 5 * row[3]) * y - limit
      local intersection = -(constant - limit * REF_V)
        / ((coefficient_u * cos_hue + coefficient_v * sin_hue) / (13 * lightness))
      if intersection > 0 then
        maximum = math.min(maximum, intersection)
      end
    end
  end

  return maximum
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

function hsluv.to_rgb(hue, saturation, lightness)
  hue = flib_math.clamp(hue, 0, 360) % 360
  saturation = flib_math.clamp(saturation, 0, 100) / 100
  lightness = flib_math.clamp(lightness, 0, 100)

  if lightness == 0 then
    return {red = 0, green = 0, blue = 0}
  elseif lightness == 100 then
    return {red = 255, green = 255, blue = 255}
  end

  local hue_radians = hue * math.pi / 180
  local chroma = maximum_chroma(lightness, math.cos(hue_radians), math.sin(hue_radians)) * saturation
  local luv = luv_to_linear_srgb(
    lightness,
    chroma * math.cos(hue_radians),
    chroma * math.sin(hue_radians)
  )

  return {
    red = linear_srgb_to_rgb_component(luv[1]),
    green = linear_srgb_to_rgb_component(luv[2]),
    blue = linear_srgb_to_rgb_component(luv[3]),
  }
end

return hsluv
