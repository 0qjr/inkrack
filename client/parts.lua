local motion = require 'client.motion'

local BUNDLED_MODEL = 'inkrack_printer'
local ORIGIN = { x = 0, y = 0, z = 0 }
local SHEETS = {
    { model = 'inkrack_sheet_1', direction = { x = 0.999, z = 0.0442 } },
    { model = 'inkrack_sheet_2', direction = { x = 0.2594, z = -0.9658 } },
    { model = 'inkrack_sheet_3', direction = { x = 0.3371, z = 0.9415 } },
    { model = 'inkrack_sheet_4', direction = { x = 0, z = -1 } },
}
local SHEET_SUFFIXES = { 'a', 'b', 'c', 'd' }
local ROLLERS = {
    { model = 'inkrack_roller_1', offset = { x = 0.02, y = 0, z = 0.47 }, billsPerTurn = 5, sense = 1 },
    { model = 'inkrack_roller_2', offset = { x = 0.14, y = 0, z = 0.315 }, billsPerTurn = 4, sense = -1 },
    { model = 'inkrack_roller_3', offset = { x = 0.285, y = 0, z = 0.52 }, billsPerTurn = 4, sense = 1 },
}
local FAN = { model = 'inkrack_fan', offset = { x = 0, y = 0.04, z = 0.36 }, degreesPerBill = 720 }
local STACK_MODEL = 'inkrack_stack'
local ROW_MODEL = 'inkrack_row'
local ROW_COUNT = 2
local SCREEN_LIGHT = { x = -0.245, y = -0.47, z = 0.5, range = 0.9, intensity = 0.8 }
local LIGHT_COLORS = {
    idle = { 120, 135, 150 },
    running = { 40, 110, 255 },
    hot = { 255, 130, 20 },
    critical = { 255, 30, 20 },
}

Parts = {}

local function create(model, position, offset)
    lib.requestModel(model)
    local coords = motion.toWorld(position, offset)
    local object = CreateObjectNoOffset(model, coords.x, coords.y, coords.z, false, false, false)
    SetEntityHeading(object, position.heading)
    SetEntityCollision(object, false, false)
    FreezeEntityPosition(object, true)
    SetModelAsNoLongerNeeded(model)
    return object
end

local function move(object, position, offset, pitch, roll)
    local coords = motion.toWorld(position, offset)
    SetEntityCoordsNoOffset(object, coords.x, coords.y, coords.z, false, false, false)
    SetEntityRotation(object, pitch, roll, position.heading, 2, false)
end

local function createAll(position)
    local parts = { sheets = {}, rollers = {}, rows = {} }
    for index, sheet in ipairs(SHEETS) do
        parts.sheets[index] = {}
        for variant, suffix in ipairs(SHEET_SUFFIXES) do
            parts.sheets[index][variant] = create(sheet.model .. suffix, position, ORIGIN)
        end
    end
    for index, roller in ipairs(ROLLERS) do
        parts.rollers[index] = create(roller.model, position, roller.offset)
    end
    for index = 1, ROW_COUNT do
        parts.rows[index] = create(ROW_MODEL, position, motion.placeRow(0, 0))
    end
    parts.fan = create(FAN.model, position, FAN.offset)
    parts.stack = create(STACK_MODEL, position, motion.placeStack(0))
    return parts
end

local function deleteAll(parts)
    for _, variants in ipairs(parts.sheets) do
        for _, object in ipairs(variants) do
            DeleteEntity(object)
        end
    end
    for _, group in ipairs({ parts.rollers, parts.rows, { parts.fan, parts.stack } }) do
        for _, object in ipairs(group) do
            DeleteEntity(object)
        end
    end
end

local function moveSheets(parts, position, phase)
    for index, sheet in ipairs(SHEETS) do
        local shown, offset = motion.placeSheet(phase, sheet.direction)
        for variant, object in ipairs(parts.sheets[index]) do
            SetEntityVisible(object, variant == shown, false)
        end
        move(parts.sheets[index][shown], position, offset, 0.0, 0.0)
    end
end

local function moveMachine(parts, position, phase, fill)
    moveSheets(parts, position, phase)
    for index, roller in ipairs(ROLLERS) do
        local angle = roller.sense * motion.turnRoller(phase, roller.billsPerTurn)
        move(parts.rollers[index], position, roller.offset, 0.0, angle)
    end
    for index, row in ipairs(parts.rows) do
        local spot = motion.placeRow(phase + index, fill)
        move(row, position, spot, 0.0, spot.roll)
    end
    move(parts.fan, position, FAN.offset, phase * FAN.degreesPerBill % 360, 0.0)
end

local function shine(position, stage)
    local color = LIGHT_COLORS[stage]
    local coords = motion.toWorld(position, SCREEN_LIGHT)
    DrawLightWithRange(
        coords.x, coords.y, coords.z, color[1], color[2], color[3],
        SCREEN_LIGHT.range, SCREEN_LIGHT.intensity
    )
end

local function hide(printer)
    printer.isNear = false
    if printer.parts then
        deleteAll(printer.parts)
        printer.parts = nil
    end
end

local function show(printer)
    printer.isNear = true
    local parts = createAll(printer.position)
    if not printer.isNear or printer.parts then
        deleteAll(parts)
        return
    end
    printer.parts = parts
    moveMachine(parts, printer.position, printer.phase or 0, 0)
end

local function animate(printer)
    local parts, view = printer.parts, printer.view
    if not parts or not view then
        return
    end
    Display.draw(printer)
    shine(printer.position, view.stage)
    if view.isPrinting then
        printer.phase = motion.advance(printer.phase or 0, GetFrameTime(), view.pace)
        moveMachine(parts, printer.position, printer.phase, view.fill)
    end
end

function Parts.refresh(printer)
    local parts, view = printer.parts, printer.view
    if not parts then
        return
    end
    for _, row in ipairs(parts.rows) do
        SetEntityVisible(row, view.isPrinting, false)
    end
    SetEntityVisible(parts.stack, view.cash > 0, false)
    move(parts.stack, printer.position, motion.placeStack(view.fill), 0.0, 0.0)
end

function Parts.attach(printer, config)
    if config.model ~= BUNDLED_MODEL then
        return
    end
    local position = printer.position
    printer.partsPoint = lib.points.new({
        coords = vec3(position.x, position.y, position.z),
        distance = config.distances.animated,
        onEnter = function()
            show(printer)
        end,
        onExit = function()
            hide(printer)
        end,
        nearby = function()
            animate(printer)
        end,
    })
end

function Parts.detach(printer)
    if printer.partsPoint then
        printer.partsPoint:remove()
        printer.partsPoint = nil
    end
    hide(printer)
end
