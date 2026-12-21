local motion = require 'client.motion'

local BUNDLED_MODEL = 'inkrack_printer'
local WHEELS = {
    { model = 'inkrack_drum', offset = { x = 0, y = -0.085, z = 0.282 }, degrees = -240 },
    { model = 'inkrack_gear', offset = { x = 0.31, y = -0.105, z = 0.183 }, degrees = 310 },
    { model = 'inkrack_gear', offset = { x = 0.31, y = 0.0137, z = 0.3175 }, degrees = 310 },
    { model = 'inkrack_fan', offset = { x = 0, y = 0.055, z = 0.243 }, degrees = 1440 },
}
local STATUS_MODELS = {
    running = 'inkrack_status_running',
    hot = 'inkrack_status_hot',
    critical = 'inkrack_status_critical',
}
local LIGHTS = {
    running = { 56, 224, 60 },
    hot = { 255, 138, 18 },
    critical = { 255, 28, 16 },
}
local LAMP = { x = -0.265, y = -0.055, z = 0.43 }
local LIGHT_RANGE = 0.8
local LIGHT_INTENSITY = 1.5
local NOTE_MODEL = 'inkrack_note'
local STACK_MODEL = 'inkrack_stack'
local NOTE_COUNT = 2
local ORIGIN = { x = 0, y = 0, z = 0 }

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

local function move(object, position, offset, pitch)
    local coords = motion.toWorld(position, offset)
    SetEntityCoordsNoOffset(object, coords.x, coords.y, coords.z, false, false, false)
    SetEntityRotation(object, pitch, 0.0, position.heading, 2, false)
end

local function createAll(position)
    local parts = { wheels = {}, notes = {}, statuses = {} }
    for index, wheel in ipairs(WHEELS) do
        parts.wheels[index] = create(wheel.model, position, wheel.offset)
    end
    for index = 1, NOTE_COUNT do
        parts.notes[index] = create(NOTE_MODEL, position, motion.placeNote(0, 0))
    end
    for stage, model in pairs(STATUS_MODELS) do
        parts.statuses[stage] = create(model, position, ORIGIN)
    end
    parts.stack = create(STACK_MODEL, position, motion.placeStack(0))
    return parts
end

local function deleteAll(parts)
    for _, group in ipairs({ parts.wheels, parts.notes, parts.statuses, { parts.stack } }) do
        for _, object in pairs(group) do
            DeleteEntity(object)
        end
    end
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
    Parts.refresh(printer)
end

local function shine(printer)
    local color = LIGHTS[printer.stage]
    local coords = motion.toWorld(printer.position, LAMP)
    DrawLightWithRange(
        coords.x, coords.y, coords.z, color[1], color[2], color[3], LIGHT_RANGE, LIGHT_INTENSITY
    )
end

local function animate(printer)
    local parts = printer.parts
    if not parts or printer.stage == 'idle' then
        return
    end
    local phase = motion.advance(printer.phase or 0, GetFrameTime(), printer.pace)
    printer.phase = phase
    for index, wheel in ipairs(WHEELS) do
        move(parts.wheels[index], printer.position, wheel.offset, phase * wheel.degrees % 360)
    end
    for index, note in ipairs(parts.notes) do
        local spot = motion.placeNote(phase + index / NOTE_COUNT, printer.fill)
        move(note, printer.position, spot, spot.pitch)
    end
    shine(printer)
end

function Parts.refresh(printer)
    local parts = printer.parts
    if not parts then
        return
    end
    for _, note in ipairs(parts.notes) do
        SetEntityVisible(note, printer.stage ~= 'idle', false)
    end
    for stage, object in pairs(parts.statuses) do
        SetEntityVisible(object, stage == printer.stage, false)
    end
    SetEntityVisible(parts.stack, printer.fill > 0, false)
    move(parts.stack, printer.position, motion.placeStack(printer.fill), 0.0)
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
