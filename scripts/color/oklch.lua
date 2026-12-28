local flib_math = require("__flib__.math")

local oklch = {}

function oklch.to_rgb(L, C, H)
  L = flib_math.clamp(L, 0, 100) / 100
  C = flib_math.clamp(C, 0, 100) / 100
  H = flib_math.clamp(H, 0, 360) % 360
  local a = math.cos(math.rad(H))
  local b = math.sin(math.rad(H))

  local function convert(chroma)
    local A = chroma * a
    local B = chroma * b

    local l = (L + 0.3963377774 * A + 0.2158037573 * B)^3
    local m = (L - 0.1055613458 * A - 0.0638541728 * B)^3
    local s = (L - 0.0894841775 * A - 1.2914855480 * B)^3

    return
    4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
    -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
    -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
  end

  local function in_gamut(r, g, b)
    return r >= 0 and r <= 1
    and g >= 0 and g <= 1
    and b >= 0 and b <= 1
  end

  local r, g, blue = convert(C)

  if not in_gamut(r, g, blue) then
    local low, high = 0, C

    for _ = 1, 30 do
      local mid = (low + high) / 2
      local mr, mg, mb = convert(mid)

      if in_gamut(mr, mg, mb) then
        low = mid
      else
        high = mid
      end
    end

    C = low
    r, g, blue = convert(C)
  end

  local function gamma(x)
    x = math.max(0, math.min(1, x))
    local gamma_corrected = 0
    if x <= 0.0031308 then
      gamma_corrected = 12.92 * x
    else
      gamma_corrected = 1.055 * x^(1 / 2.4) - 0.055
    end
    return math.floor(flib_math.clamp(gamma_corrected, 0, 1) * 255 + 0.5)
  end

  return
  {
    red = gamma(r), green = gamma(g), blue = gamma(blue)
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
