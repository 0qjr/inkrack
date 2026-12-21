local motion = require 'client.motion'

local MAXIMUM_DISPLAYS = 4
local PAGE = ('https://cfx-nui-%s/web/display.html'):format(cache.resource)
local SIZE = { width = 640, height = 360 }
local TEXT_KEYS = {
    'capacity', 'paper', 'ink', 'heat', 'status_printing', 'status_hot', 'status_danger',
    'status_paused', 'status_no_ink', 'status_no_paper', 'status_full',
}
local CORNERS = motion.placeScreen()
local CORNER_TEXTURE = {
    topLeft = { 0.0, 0.0 },
    topRight = { 1.0, 0.0 },
    bottomRight = { 1.0, 1.0 },
    bottomLeft = { 0.0, 1.0 },
}
local TRIANGLES = {
    { 'topLeft', 'bottomLeft', 'bottomRight' },
    { 'topLeft', 'bottomRight', 'topRight' },
}

Display = {}
local freeDisplays = {}
local createdCount = 0
local texts = nil

local function getTexts()
    if not texts then
        texts = {}
        for _, key in ipairs(TEXT_KEYS) do
            texts[key] = locale(key)
        end
    end
    return texts
end

local function take()
    local display = table.remove(freeDisplays)
    if not display and createdCount < MAXIMUM_DISPLAYS then
        createdCount = createdCount + 1
        display = lib.dui:new({ url = PAGE, width = SIZE.width, height = SIZE.height })
    end
    return display
end

function Display.release(printer)
    if printer.display then
        freeDisplays[#freeDisplays + 1] = printer.display
        printer.display = nil
    end
end

function Display.assign(printers, coords)
    local candidates = {}
    for _, printer in pairs(printers) do
        local position = printer.position
        if printer.parts then
            local distance = #(coords - vec3(position.x, position.y, position.z))
            candidates[#candidates + 1] = { printer = printer, distance = distance }
        else
            Display.release(printer)
        end
    end
    table.sort(candidates, function(first, second)
        return first.distance < second.distance
    end)
    for index = MAXIMUM_DISPLAYS + 1, #candidates do
        Display.release(candidates[index].printer)
    end
    for index = 1, math.min(#candidates, MAXIMUM_DISPLAYS) do
        local printer = candidates[index].printer
        printer.display = printer.display or take()
    end
end

function Display.show(printer)
    if printer.display then
        printer.display:sendMessage({ view = printer.view, texts = getTexts() })
    end
end

local function drawTriangle(display, corners, first, second, third)
    local a, b, c = corners[first], corners[second], corners[third]
    local mapA, mapB, mapC = CORNER_TEXTURE[first], CORNER_TEXTURE[second], CORNER_TEXTURE[third]
    DrawSpritePoly(
        a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, 255, 255, 255, 255,
        display.dictName, display.txtName,
        mapA[1], mapA[2], 1.0, mapB[1], mapB[2], 1.0, mapC[1], mapC[2], 1.0
    )
end

function Display.draw(printer)
    if not printer.display then
        return
    end
    local corners = {}
    for name, offset in pairs(CORNERS) do
        corners[name] = motion.toWorld(printer.position, offset)
    end
    for _, triangle in ipairs(TRIANGLES) do
        drawTriangle(printer.display, corners, triangle[1], triangle[2], triangle[3])
        drawTriangle(printer.display, corners, triangle[3], triangle[2], triangle[1])
    end
end
