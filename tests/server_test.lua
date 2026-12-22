local check = require 'tests.check'
local config = require 'config'

local OWNER, THIEF, FAR = 1, 2, 3
local LICENSES = { 'license:owner', 'license:thief', 'license:far' }
local tests = {}

local function createInventory(world)
    local inventory = {}
    function inventory:GetSlot(source, slot)
        return world.slots[source] and world.slots[source][slot]
    end
    function inventory:CanCarryItem()
        return world.hasRoom
    end
    function inventory:AddItem(source, name, count, metadata)
        world.items[source][name] = (world.items[source][name] or 0) + count
        world.lastMetadata = metadata
        return true
    end
    function inventory:RemoveItem(source, name, count)
        local owned = world.items[source][name] or 0
        if owned < count then
            return false
        end
        world.items[source][name] = owned - count
        return true
    end
    return inventory
end

local function createDatabase(world)
    return {
        query = { await = function()
            return world.rows
        end },
        insert = { await = function()
            if world.isDatabaseBroken then
                error('database unavailable')
            end
            world.nextId = world.nextId + 1
            return world.nextId
        end },
        prepare = function(_, rows)
            for _, row in ipairs(rows) do
                world.saved[row[#row]] = row
            end
        end,
        update = function(_, values)
            world.deleted[values[1]] = true
        end,
    }
end

local function installGlobals(world)
    os.time = function()
        return world.time
    end
    exports = { ox_inventory = createInventory(world) }
    MySQL = createDatabase(world)
    cache = { resource = 'inkrack' }
    locale = function(key)
        return key
    end
    lib = {
        print = { error = function() end },
        callback = { register = function(name, handler)
            world.callbacks[name] = handler
        end },
    }
    GetGameTimer = function()
        return world.timer
    end
    GetPlayerPed = function(source)
        return source
    end
    GetEntityHealth = function(ped)
        return world.health[ped] or 200
    end
    GetPlayerRoutingBucket = function(source)
        return world.buckets[source] or 0
    end
    GetEntityCoords = function(ped)
        return world.positions[ped]
    end
    GetPlayerIdentifierByType = function(source)
        return LICENSES[source]
    end
    AddEventHandler = function(name, handler)
        world.handlers[name] = handler
    end
    TriggerClientEvent = function(name, target, data, reason)
        world.events[#world.events + 1] = { name = name, target = target, data = data, reason = reason }
    end
    Wait = coroutine.yield
    CreateThread = function(body)
        world.thread = coroutine.create(body)
        assert(coroutine.resume(world.thread))
    end
end

local function createWorld(rows)
    local world = {
        time = 1800000000, timer = 100000, nextId = 100, hasRoom = true, rows = rows or {},
        items = { { money_printer = 1 }, {}, {} },
        slots = { { [5] = { name = 'money_printer', metadata = { ink = 80, paper = 100, speed = 1 } } } },
        positions = { { x = 0, y = 0, z = 0 }, { x = 1, y = 0, z = 0 }, { x = 50, y = 0, z = 0 } },
        health = {}, buckets = {}, callbacks = {}, handlers = {}, events = {}, saved = {}, deleted = {},
    }
    installGlobals(world)
    assert(loadfile('server/main.lua'))()
    return world
end

local function call(world, name, ...)
    world.timer = world.timer + 1000
    return world.callbacks['inkrack:' .. name](...)
end

local function connectEveryone(world)
    for source = 1, 3 do
        call(world, 'list', source)
    end
end

local function wait(world, seconds)
    for _ = 1, seconds // 5 do
        world.time = world.time + 5
        assert(coroutine.resume(world.thread))
    end
end

local function hasEvent(world, name, target, text)
    for _, event in ipairs(world.events) do
        local content = type(event.data) == 'table' and event.data.description or event.reason
        if event.name == name and event.target == target and content == text then
            return true
        end
    end
    return false
end

local function hasNotice(world, target, text)
    return hasEvent(world, 'ox_lib:notify', target, text)
end

local function read(world, id)
    for _, printer in ipairs(call(world, 'list', THIEF)) do
        if printer.id == id then
            return printer.state
        end
    end
    return nil
end

local function placeOne()
    local world = createWorld()
    connectEveryone(world)
    call(world, 'place', OWNER, 5, { x = 1, y = 1, z = 0, heading = 90 })
    return world, 101
end

function tests.placing_uses_the_item_and_keeps_its_upgrades()
    local world, id = placeOne()
    check.equal(world.items[OWNER].money_printer, 0)
    local state = read(world, id)
    check.equal(state.ink, 80)
    check.equal(state.upgrades.speed, 1)
    check.equal(call(world, 'view', OWNER, id).isOwner, true)
    check.equal(call(world, 'view', THIEF, id).isOwner, false)
end

function tests.placing_checks_the_slot_and_the_position()
    local world = createWorld()
    connectEveryone(world)
    call(world, 'place', OWNER, 6, { x = 1, y = 1, z = 0, heading = 0 })
    check.equal(hasNotice(world, OWNER, 'no_printer'), true)
    call(world, 'place', OWNER, 5, { x = 30, y = 1, z = 0, heading = 0 })
    check.equal(hasNotice(world, OWNER, 'too_far'), true)
    check.equal(world.items[OWNER].money_printer, 1)
end

function tests.the_item_comes_back_when_the_database_fails()
    local world = createWorld()
    world.isDatabaseBroken = true
    connectEveryone(world)
    call(world, 'place', OWNER, 5, { x = 1, y = 1, z = 0, heading = 0 })
    check.equal(world.items[OWNER].money_printer, 1)
    check.equal(#call(world, 'list', OWNER), 0)
end

function tests.a_thief_takes_the_cash_and_the_owner_is_told()
    local world, id = placeOne()
    wait(world, 300)
    call(world, 'act', THIEF, id, 'collect')
    check.equal(world.items[THIEF].black_money, 270)
    check.equal(hasNotice(world, OWNER, 'robbed'), true)
    check.equal(world.saved[id][1] < 1, true)
end

function tests.nothing_works_from_far_away_dead_or_in_another_world()
    local world, id = placeOne()
    wait(world, 60)
    check.equal(call(world, 'view', FAR, id), nil)
    check.equal(call(world, 'act', FAR, id, 'collect'), nil)
    world.health[THIEF] = 0
    check.equal(call(world, 'act', THIEF, id, 'collect'), nil)
    world.health[THIEF], world.buckets[THIEF] = 200, 4
    check.equal(call(world, 'act', THIEF, id, 'collect'), nil)
    check.equal(call(world, 'startSmash', FAR, id), false)
end

function tests.repeated_and_unknown_actions_are_refused()
    local world, id = placeOne()
    wait(world, 60)
    call(world, 'act', OWNER, id, 'describe')
    check.equal(hasNotice(world, OWNER, 'unknown_action'), true)
    call(world, 'act', OWNER, id, 'collect')
    local collected = world.items[OWNER].black_money
    check.equal(world.callbacks['inkrack:act'](OWNER, id, 'collect'), nil)
    check.equal(world.items[OWNER].black_money, collected)
    check.equal(call(world, 'act', OWNER, { 'forged' }, 'collect'), nil)
    check.equal(call(world, 'act', OWNER, nil, 'collect'), nil)
end

function tests.a_forgotten_printer_warns_then_explodes_once()
    local world, id = placeOne()
    wait(world, 1500)
    check.equal(hasNotice(world, OWNER, 'overheating'), true)
    check.equal(hasNotice(world, OWNER, 'exploded'), true)
    check.equal(hasEvent(world, 'inkrack:removed', -1, 'explosion'), true)
    check.equal(world.deleted[id], true)
    check.equal(call(world, 'view', OWNER, id), nil)
end

function tests.every_action_shares_the_new_state()
    local world, id = placeOne()
    wait(world, 300)
    call(world, 'act', OWNER, id, 'collect')
    local last = world.events[#world.events - 1]
    check.equal(last.name, 'inkrack:changed')
    check.equal(last.target, -1)
    check.equal(last.data.id, id)
    check.equal(last.data.age, 0)
    check.equal(last.data.state.cash < 1, true)
end

function tests.printers_wait_for_their_owner()
    local world, id = placeOne()
    wait(world, 60)
    source = OWNER
    world.handlers.playerDropped()
    source = nil
    wait(world, 36000)
    check.near(read(world, id).cash, 54)
    call(world, 'list', OWNER)
    wait(world, 60)
    check.near(read(world, id).cash, 108)
end

function tests.saved_printers_come_back_after_a_restart()
    local row = {
        id = 7, owner = LICENSES[OWNER], x = 1, y = 0, z = 0, heading = 0,
        cash = 321.5, heat = 40, ink = 50, paper = 25, speed = 2, cooling = 0, capacity = 0, silencer = 1,
    }
    local world = createWorld({ row })
    connectEveryone(world)
    local state = read(world, 7)
    check.equal(state.cash, 321.5)
    check.equal(state.upgrades.speed, 2)
    world.handlers.onResourceStop('inkrack')
    check.equal(state.paper, 25)
    check.equal(world.saved[7][1], 321.5)
    check.equal(world.saved[7][4], 25)
end

function tests.pickup_returns_the_item_with_its_state()
    local world, id = placeOne()
    call(world, 'act', THIEF, id, 'pickup')
    check.equal(hasNotice(world, THIEF, 'not_owner'), true)
    call(world, 'act', OWNER, id, 'pickup')
    check.equal(world.items[OWNER].money_printer, 1)
    check.equal(world.lastMetadata.speed, 1)
    check.equal(world.deleted[id], true)
end

function tests.a_paper_roll_restarts_the_printer()
    local row = {
        id = 7, owner = LICENSES[OWNER], x = 1, y = 0, z = 0, heading = 0,
        cash = 0, heat = 0, ink = 100, paper = 0, speed = 0, cooling = 0, capacity = 0, silencer = 0,
    }
    local world = createWorld({ row })
    connectEveryone(world)
    world.items[OWNER].printer_paper = 1
    wait(world, 60)
    check.equal(read(world, 7).cash, 0)
    call(world, 'act', OWNER, 7, 'load')
    check.equal(world.items[OWNER].printer_paper, 0)
    wait(world, 60)
    check.near(read(world, 7).cash, 40)
end

function tests.smashing_takes_the_whole_time()
    local world, id = placeOne()
    call(world, 'finishSmash', THIEF, id)
    check.equal(world.deleted[id], nil)
    call(world, 'startSmash', THIEF, id)
    call(world, 'finishSmash', THIEF, id)
    check.equal(world.deleted[id], nil)
    call(world, 'startSmash', THIEF, id)
    world.timer = world.timer + config.smashSeconds * 1000
    call(world, 'finishSmash', THIEF, id)
    check.equal(world.deleted[id], true)
    check.equal(hasNotice(world, OWNER, 'was_smashed'), true)
end

return tests
