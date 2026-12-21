local config = require 'config'
local mirror = require 'client.mirror'

local REFRESH_MILLISECONDS = 250
local SMASH_ANIMATION = {
    dict = 'melee@large_wpn@streamed_core',
    clip = 'ground_attack_on_spot',
    flag = 1,
}

local printers = {}
local model = joaat(config.model)

local function smash(id)
    if not lib.callback.await('inkrack:startSmash', false, id) then
        return
    end
    local isFinished = lib.progressCircle({
        duration = config.smashSeconds * 1000,
        label = locale('smashing'),
        position = 'bottom',
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = SMASH_ANIMATION,
    })
    if isFinished then
        lib.callback.await('inkrack:finishSmash', false, id)
    end
end

local function createTargets(id)
    return {
        {
            name = 'inkrack:open',
            icon = 'fa-solid fa-print',
            label = locale('target_open'),
            distance = config.distances.use,
            onSelect = function()
                Panel.open(printers[id])
            end,
        },
        {
            name = 'inkrack:smash',
            icon = 'fa-solid fa-hammer',
            label = locale('target_smash'),
            distance = config.distances.use,
            onSelect = function()
                smash(id)
            end,
        },
    }
end

local function spawn(printer)
    lib.requestModel(model)
    if printer.object or printers[printer.id] ~= printer then
        return
    end
    local position = printer.position
    local object = CreateObjectNoOffset(
        model, position.x, position.y, position.z, false, false, false
    )
    SetEntityHeading(object, position.heading)
    FreezeEntityPosition(object, true)
    SetEntityInvincible(object, true)
    SetModelAsNoLongerNeeded(model)
    printer.object = object
    exports.ox_target:addLocalEntity(object, createTargets(printer.id))
end

local function despawn(printer)
    Effects.stop(printer)
    printer.view = nil
    if printer.object then
        exports.ox_target:removeLocalEntity(printer.object)
        DeleteEntity(printer.object)
        printer.object = nil
    end
end

local function addPrinter(printer)
    if printers[printer.id] then
        return
    end
    printers[printer.id] = printer
    mirror.receive(printer, printer)
    local position = printer.position
    printer.point = lib.points.new({
        coords = vec3(position.x, position.y, position.z),
        distance = config.distances.visible,
        onEnter = function()
            spawn(printer)
        end,
        onExit = function()
            despawn(printer)
        end,
    })
    Parts.attach(printer, config)
end

local function measureVolume(printer, coords)
    local position, view = printer.position, printer.view
    local distance = #(coords - vec3(position.x, position.y, position.z))
    if not view or view.stage == 'idle' or distance >= view.soundDistance then
        return 0
    end
    return (1 - distance / view.soundDistance) ^ 2
end

local function findLoudest(coords)
    local loudest, stage = 0, 'idle'
    for _, printer in pairs(printers) do
        local volume = measureVolume(printer, coords)
        if volume > loudest then
            loudest, stage = volume, printer.view.stage
        end
    end
    return loudest, stage
end

local function refresh(printer)
    if not printer.object then
        return
    end
    local previousStage = printer.view and printer.view.stage
    printer.view = mirror.describe(printer)
    if printer.view.stage ~= previousStage then
        Effects.start(printer)
    end
    Parts.refresh(printer)
    Display.show(printer)
    Panel.show(printer)
end

RegisterNetEvent('inkrack:added', addPrinter)

RegisterNetEvent('inkrack:changed', function(changed)
    local printer = printers[changed.id]
    if printer then
        mirror.receive(printer, changed)
        refresh(printer)
    end
end)

RegisterNetEvent('inkrack:removed', function(id, reason)
    local printer = printers[id]
    if not printer then
        return
    end
    local wasVisible = printer.object ~= nil
    printers[id] = nil
    printer.point:remove()
    Parts.detach(printer)
    Display.release(printer)
    despawn(printer)
    Panel.closeIfOpenedOn(id)
    if reason == 'explosion' and wasVisible then
        SendNUIMessage({ action = 'explode' })
        Effects.explode(printer.position, config.explosion)
    end
end)

exports('usePrinter', function(_, slot)
    CreateThread(function()
        Placement.start(slot.slot, config)
    end)
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= cache.resource then
        return
    end
    Panel.close()
    for _, printer in pairs(printers) do
        Parts.detach(printer)
        despawn(printer)
    end
end)

CreateThread(function()
    exports.ox_inventory:displayMetadata({
        ink = locale('ink'),
        paper = locale('paper'),
        heat = locale('heat'),
        speed = locale('upgrade_speed'),
        cooling = locale('upgrade_cooling'),
        capacity = locale('upgrade_capacity'),
        silencer = locale('upgrade_silencer'),
    })
    for _, printer in ipairs(lib.callback.await('inkrack:list', false)) do
        addPrinter(printer)
    end
    local previousVolume = 0
    while true do
        Wait(REFRESH_MILLISECONDS)
        local coords = GetEntityCoords(cache.ped)
        Display.assign(printers, coords)
        for _, printer in pairs(printers) do
            refresh(printer)
        end
        local volume, stage = findLoudest(coords)
        if volume > 0 or previousVolume > 0 then
            SendNUIMessage({ action = 'sound', volume = volume, stage = stage })
        end
        previousVolume = volume
    end
end)
