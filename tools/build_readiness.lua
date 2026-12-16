-- Run from the repository root with Lua 5.1. This offline tool builds two
-- 128px sprites so neither the artwork nor the gradient depends on a UI skin.
local function byte(value)
    return string.char(math.floor(value + 0.5))
end

local function pixel(r, g, b, a)
    return byte(b) .. byte(g) .. byte(r) .. byte(a)
end

-- Radius, red, green, blue, opacity. The luminous line sits at radius 40.
-- Keep the middle clear and fade to transparent before the sprite boundary.
local stops = {
    { 26, 255, 101,   0,   0 },
    { 34, 255, 105,   0,  60 },
    { 37, 255, 136,   4, 220 },
    { 39, 255, 228, 104, 255 },
    { 41, 255, 236, 129, 255 },
    { 43, 255, 162,   4, 246 },
    { 46, 255, 104,   0, 172 },
    { 51, 255,  88,   0,  74 },
    { 57, 255,  83,   0,  17 },
    { 61, 255,  80,   0,   0 },
}

local function halo(radius)
    if radius <= stops[1][1] then return pixel(255, 101, 0, 0) end
    for i = 2, #stops do
        local a, b = stops[i-1], stops[i]
        if radius <= b[1] then
            local t = (radius - a[1]) / (b[1] - a[1])
            local function lerp(k) return a[k] + (b[k] - a[k]) * t end
            return pixel(lerp(2), lerp(3), lerp(4), lerp(5))
        end
    end
    return pixel(255, 80, 0, 0)
end

-- Give the small badge a dark keyline and a bold, font-independent mark.
local function badge(radius, x, y)
    if radius > 61 then return pixel(29, 10, 1, 0) end
    if radius > 54 then return pixel(29, 10, 1, 255) end
    if radius > 49 then return pixel(255, 208 - y * 0.8, 87 - y, 255) end
    local stem = y >= -36 and y <= 9 and math.abs(x) < 10 - y * 0.085
    local dot = x*x + (y-26)^2 < 110
    if stem or dot then return pixel(35, 13, 1, 255) end
    return pixel(255, 186 - y * 1.10, 39 - y * 0.72, 255)
end

-- Uncompressed 256 x 128 BGRA TGA, bottom row first, eight bits of alpha.
local rows = {string.char(0, 0, 2) .. string.rep("\0", 9) .. string.char(0, 1, 128, 0, 32, 8)}
for y = 63.5, -63.5, -1 do
    local left, right = {}, {}
    for x = -63.5, 63.5 do
        local radius = math.sqrt(x*x + y*y)
        left[#left + 1] = halo(radius)
        right[#right + 1] = badge(radius, x, y)
    end
    rows[#rows + 1] = table.concat(left) .. table.concat(right)
end
local file = assert(io.open(arg[1] or "ForeverPetModes/Media/Readiness.tga", "wb"))
assert(file:write(table.concat(rows)))
assert(file:close())
