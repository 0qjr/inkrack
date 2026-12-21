local config = require 'config'
local machine = require 'shared.machine'
local actions = require 'server.actions'
local placement = require 'server.placement'
local store = require 'server.store'

local TICK_MILLISECONDS = 5000
local TICKS_BETWEEN_SAVES = 12
local ACTION_INTERVAL_MILLISECONDS = 300
local REACH_MARGIN = 1.5
local SMASH_MARGIN_MILLISECONDS = 500

local inventory = exports.ox_inventory
local printers = {}
local connectedOwners = {}
local lastActions = {}
local placing = {}
local smashing = {}
local isLoaded = false

local function notify(source, key, kind, ...)
    TriggerClientEvent('ox_lib:notify', source, {
        title = locale('title'),
        description = locale(key, ...),
        type = kind,
    })
end

local function notifyOwner(printer, key, kind)
    for source, owner in pairs(connectedOwners) do
        if owner == printer.owner then
            notify(source, key, kind)
        end
    end
end

local function isOwnerConnected(owner)
    for _, connectedOwner in pairs(connectedOwners) do
        if connectedOwner == owner then
            return true
        end
    end
    return false
end

local function getPlayerPosition(source)
    local ped = GetPlayerPed(source)
    if ped == 0 or GetEntityHealth(ped) <= 0 or GetPlayerRoutingBucket(source) ~= 0 then
        return nil
    end
    local coords = GetEntityCoords(ped)
    return { x = coords.x, y = coords.y, z = coords.z }
end

local function isInReach(source, printer)
    local position = getPlayerPosition(source)
    local reach = config.distances.use + REACH_MARGIN
    return position ~= nil and placement.measure(position, printer.position) <= reach
end

local function isTooFast(source)
    local now = GetGameTimer()
    local previous = lastActions[source]
    if previous and now - previous < ACTION_INTERVAL_MILLISECONDS then
        return true
    end
    lastActions[source] = now
    return false
end

local function describePublic(printer)
    local rates = machine.describe(printer.state, config)
    return {
        id = printer.id,
        position = printer.position,
        stage = printer.stage,
        fill = machine.getFill(printer.state, config),
        pace = rates.cashPerMinute / config.machine.cashPerMinute,
        soundDistance = rates.soundDistance,
    }
end

local function describeUpgrades(state)
    local described = {}
    for name, upgrade in pairs(config.upgrades) do
        local level = state.upgrades[name]
        described[name] = {
            level = level,
            maximum = #upgrade.prices,
            price = upgrade.prices[level + 1],
        }
    end
    return described
end

local function describePrivate(printer, source)
    local state = printer.state
    local rates = machine.describe(state, config)
    return {
        cash = math.floor(state.cash),
        capacity = rates.capacity,
        cashPerMinute = math.floor(rates.cashPerMinute + 0.5),
        heat = state.heat,
        ink = state.ink,
        isPrinting = machine.isPrinting(state, config),
        isOwner = connectedOwners[source] == printer.owner,
        upgrades = describeUpgrades(state),
    }
end

local function removePrinter(printer, reason)
    printers[printer.id] = nil
    store.delete(printer.id)
    TriggerClientEvent('inkrack:removed', -1, printer.id, reason)
end

local function broadcastChange(printer)
    TriggerClientEvent('inkrack:changed', -1, describePublic(printer))
end

local function updateAppearance(printer)
    local stage = machine.getStage(printer.state, config)
    local fill = machine.getFill(printer.state, config)
    local isNewStage = stage ~= printer.stage
    if not isNewStage and fill == printer.fill then
        return
    end
    printer.stage, printer.fill = stage, fill
    broadcastChange(printer)
    if isNewStage and stage == 'critical' then
        notifyOwner(printer, 'overheating', 'warning')
    end
end

local function advancePrinter(printer)
    if machine.advance(printer.state, os.time(), config) then
        removePrinter(printer, 'explosion')
        notifyOwner(printer, 'exploded', 'error')
        return false
    end
    updateAppearance(printer)
    return true
end

local function setPaused(owner, isPaused)
    local changed = {}
    for _, printer in pairs(printers) do
        if printer.owner == owner and printer.state.isPaused ~= isPaused then
            if advancePrinter(printer) then
                printer.state.isPaused = isPaused
                updateAppearance(printer)
                changed[#changed + 1] = printer
            end
        end
    end
    store.save(changed)
end

local function saveActivePrinters()
    local active = {}
    for _, printer in pairs(printers) do
        if not printer.state.isPaused then
            active[#active + 1] = printer
        end
    end
    store.save(active)
end

local function createActor(source, printer)
    return {
        isOwner = connectedOwners[source] == printer.owner,
        canCarry = function(name, count, metadata)
            return inventory:CanCarryItem(source, name, count, metadata)
        end,
        give = function(name, count, metadata)
            return inventory:AddItem(source, name, count, metadata)
        end,
        take = function(name, count)
            return inventory:RemoveItem(source, name, count)
        end,
    }
end

local function pickUp(printer, actor)
    local metadata = machine.pack(printer.state)
    local isAllowed, message = actions.checkPickup(printer.state, actor, config, metadata)
    if not isAllowed then
        return false, message
    elseif not actor.give(config.items.printer, 1, metadata) then
        return false, 'cannot_carry'
    end
    removePrinter(printer, 'pickup')
    return true, 'picked_up'
end

local function perform(printer, actor, name, argument)
    if name == 'pickup' then
        return pickUp(printer, actor)
    elseif name ~= 'collect' and name ~= 'refill' and name ~= 'cool' and name ~= 'upgrade' then
        return false, 'unknown_action'
    end
    local isDone, message, amount = actions[name](printer.state, actor, config, argument)
    if isDone then
        store.save({ printer })
        updateAppearance(printer)
        if name == 'upgrade' then
            broadcastChange(printer)
        end
    end
    return isDone, message, amount
end

local function findReachablePrinter(source, id)
    local printer = printers[id]
    if printer and connectedOwners[source] and isInReach(source, printer) then
        return printer
    end
    return nil
end

lib.callback.register('inkrack:list', function(source)
    while not isLoaded do
        Wait(100)
    end
    local owner = GetPlayerIdentifierByType(source, 'license')
    if owner and not connectedOwners[source] then
        connectedOwners[source] = owner
        setPaused(owner, false)
    end
    local list = {}
    for _, printer in pairs(printers) do
        list[#list + 1] = describePublic(printer)
    end
    return list
end)

lib.callback.register('inkrack:view', function(source, id)
    local printer = findReachablePrinter(source, id)
    if not printer or not advancePrinter(printer) then
        return nil
    end
    return describePrivate(printer, source)
end)

lib.callback.register('inkrack:act', function(source, id, name, argument)
    if isTooFast(source) then
        return nil
    end
    local printer = findReachablePrinter(source, id)
    if not printer then
        notify(source, 'too_far', 'error')
        return nil
    elseif not advancePrinter(printer) then
        return nil
    end
    local actor = createActor(source, printer)
    local isDone, message, amount = perform(printer, actor, name, argument)
    notify(source, message, isDone and 'success' or 'error', amount)
    if isDone and name == 'collect' and not actor.isOwner then
        notifyOwner(printer, 'robbed', 'warning')
    end
    return printers[id] and describePrivate(printer, source) or nil
end)

local function placePrinter(source, slotId, position)
    local owner, playerPosition = connectedOwners[source], getPlayerPosition(source)
    if not owner or not playerPosition then
        return false, 'too_far'
    end
    local isAllowed, message = placement.check(position, playerPosition, owner, printers, config)
    if not isAllowed then
        return false, message
    end
    local slot = inventory:GetSlot(source, slotId)
    if not slot or slot.name ~= config.items.printer then
        return false, 'no_printer'
    end
    local metadata = slot.metadata
    if not inventory:RemoveItem(source, config.items.printer, 1, nil, slotId) then
        return false, 'no_printer'
    end

    local spot = { x = position.x, y = position.y, z = position.z, heading = position.heading }
    local state = machine.create(metadata, os.time(), config)
    state.cash = 0
    local printer = { owner = owner, position = spot, state = state, stage = 'idle', fill = 0 }
    local isSaved, result = pcall(store.insert, owner, spot, state)
    if not isSaved then
        inventory:AddItem(source, config.items.printer, 1, metadata)
        lib.print.error(result)
        return false, 'not_saved'
    end
    printer.id = result
    state.isPaused = not isOwnerConnected(owner)
    state.updatedAt = os.time()
    printer.stage = machine.getStage(state, config)
    printers[printer.id] = printer
    TriggerClientEvent('inkrack:added', -1, describePublic(printer))
    return true, 'placed'
end

lib.callback.register('inkrack:place', function(source, slotId, position)
    if placing[source] or isTooFast(source) then
        return
    end
    placing[source] = true
    local isPlaced, message = placePrinter(source, slotId, position)
    placing[source] = nil
    notify(source, message, isPlaced and 'success' or 'error')
end)

lib.callback.register('inkrack:startSmash', function(source, id)
    if not findReachablePrinter(source, id) then
        return false
    end
    smashing[source] = { id = id, startedAt = GetGameTimer() }
    return true
end)

lib.callback.register('inkrack:finishSmash', function(source, id)
    local attempt = smashing[source]
    smashing[source] = nil
    local printer = findReachablePrinter(source, id)
    if not attempt or attempt.id ~= id or not printer then
        return
    end
    local required = config.smashSeconds * 1000 - SMASH_MARGIN_MILLISECONDS
    if GetGameTimer() - attempt.startedAt < required then
        return
    end
    removePrinter(printer, 'smash')
    notify(source, 'smashed', 'success')
    if connectedOwners[source] ~= printer.owner then
        notifyOwner(printer, 'was_smashed', 'error')
    end
end)

AddEventHandler('playerDropped', function()
    local source = source
    local owner = connectedOwners[source]
    connectedOwners[source] = nil
    lastActions[source] = nil
    smashing[source] = nil
    placing[source] = nil
    if owner and not isOwnerConnected(owner) then
        setPaused(owner, true)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name == cache.resource then
        saveActivePrinters()
    end
end)

AddEventHandler('txAdmin:events:serverShuttingDown', saveActivePrinters)

local function loadPrinters()
    for _, row in ipairs(store.loadAll()) do
        local state = machine.create(row, os.time(), config)
        state.isPaused = true
        printers[row.id] = {
            id = row.id,
            owner = row.owner,
            position = { x = row.x, y = row.y, z = row.z, heading = row.heading },
            state = state,
            stage = 'idle',
            fill = machine.getFill(state, config),
        }
    end
    isLoaded = true
end

CreateThread(function()
    loadPrinters()
    local ticks = 0
    while true do
        Wait(TICK_MILLISECONDS)
        for _, printer in pairs(printers) do
            advancePrinter(printer)
        end
        ticks = ticks + 1
        if ticks % TICKS_BETWEEN_SAVES == 0 then
            saveActivePrinters()
        end
    end
end)
