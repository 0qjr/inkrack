local config = require 'config'

local SOUND_REFRESH_MILLISECONDS = 250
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
                Panel.open(id)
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
    Effects.start(printer)
end

local function despawn(printer)
    Effects.stop(printer)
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
    local position = printer.position
    local distance = #(coords - vec3(position.x, position.y, position.z))
    if not printer.object or printer.stage == 'idle' or distance >= printer.soundDistance then
        return 0
    end
    return (1 - distance / printer.soundDistance) ^ 2
end

local function updateSound()
    local coords = GetEntityCoords(cache.ped)
    local loudest, stage = 0, 'idle'
    for _, printer in pairs(printers) do
        local volume = measureVolume(printer, coords)
        if volume > loudest then
            loudest, stage = volume, printer.stage
        end
    end
    return loudest, stage
end

RegisterNetEvent('inkrack:added', addPrinter)

RegisterNetEvent('inkrack:changed', function(changed)
    local printer = printers[changed.id]
    if not printer then
        return
    end
    local isNewStage = printer.stage ~= changed.stage
    printer.stage, printer.fill = changed.stage, changed.fill
    printer.pace, printer.soundDistance = changed.pace, changed.soundDistance
    if isNewStage and printer.object then
        Effects.start(printer)
    end
    Parts.refresh(printer)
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
        Wait(SOUND_REFRESH_MILLISECONDS)
        local volume, stage = updateSound()
        if volume > 0 or previousVolume > 0 then
            SendNUIMessage({ action = 'sound', volume = volume, stage = stage })
        end
        previousVolume = volume
    end
end)
