local function concat(...)
  local result = {}
  for index = 1, select("#", ...) do
    local list = select(index, ...)
    if type(list) ~= "table" then
      error("argument #" .. index .. " to concat must be a table", 2)
    end
    for _, value in ipairs(list) do
      result[#result + 1] = value
    end
  end
  return result
end

return {
  concat = concat,
}
