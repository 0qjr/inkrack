local check = require 'tests.check'
local config = require 'config'
local machine = require 'shared.machine'
local actions = require 'server.actions'

local tests = {}

local function createActor(items, isOwner)
    local actor = { isOwner = isOwner ~= false, items = items or {}, hasRoom = true, givesFail = false }
    actor.canCarry = function()
        return actor.hasRoom
    end
    actor.give = function(name, count)
        if actor.givesFail then
            return false
        end
        actor.items[name] = (actor.items[name] or 0) + count
        return true
    end
    actor.take = function(name, count)
        if (actor.items[name] or 0) < count then
            return false
        end
        actor.items[name] = actor.items[name] - count
        return true
    end
    return actor
end

local function create(saved)
    return machine.create(saved, 0, config)
end

function tests.collect_gives_whole_dollars_once()
    local state, actor = create({ cash = 120.75 }), createActor()
    local _, _, amount = actions.collect(state, actor, config)
    check.equal(amount, 120)
    check.equal(actor.items.black_money, 120)
    check.near(state.cash, 0.75)
    check.equal(select(2, actions.collect(state, actor, config)), 'nothing_to_collect')
end

function tests.collect_keeps_the_money_when_the_inventory_refuses()
    local state, actor = create({ cash = 50 }), createActor()
    actor.givesFail = true
    check.equal(actions.collect(state, actor, config), false)
    actor.givesFail, actor.hasRoom = false, false
    check.equal(actions.collect(state, actor, config), false)
    check.equal(state.cash, 50)
end

function tests.theft_can_be_disabled()
    local state, thief = create({ cash = 50 }), createActor(nil, false)
    config.allowTheft = false
    local isDone, message = actions.collect(state, thief, config)
    config.allowTheft = true
    check.equal(isDone, false)
    check.equal(message, 'not_owner')
    check.equal(actions.collect(state, thief, config), true)
end

function tests.refill_uses_one_cartridge_only_when_needed()
    local state, actor = create({ ink = 10 }), createActor({ printer_ink = 1 })
    check.equal(actions.refill(state, actor, config), true)
    check.equal(state.ink, 100)
    check.equal(actor.items.printer_ink, 0)
    check.equal(select(2, actions.refill(state, actor, config)), 'ink_full')
    state.ink = 10
    check.equal(select(2, actions.refill(state, actor, config)), 'no_ink')
end

function tests.loading_uses_one_roll_only_when_needed()
    local state, actor = create({ paper = 0 }), createActor({ printer_paper = 1 })
    check.equal(actions.load(state, actor, config), true)
    check.equal(state.paper, 100)
    check.equal(actor.items.printer_paper, 0)
    check.equal(select(2, actions.load(state, actor, config)), 'paper_full')
    state.paper = 0
    check.equal(select(2, actions.load(state, actor, config)), 'no_paper')
end

function tests.cooling_never_goes_below_zero()
    local state, actor = create({ heat = 30 }), createActor({ printer_coolant = 1 })
    check.equal(actions.cool(state, actor, config), true)
    check.equal(state.heat, 0)
    check.equal(select(2, actions.cool(state, actor, config)), 'already_cold')
end

function tests.upgrades_cost_money_up_to_the_maximum()
    local state, actor = create(), createActor({ money = 16500 })
    for level = 1, 3 do
        check.equal(actions.upgrade(state, actor, config, 'speed'), true)
        check.equal(state.upgrades.speed, level)
    end
    check.equal(actor.items.money, 0)
    check.equal(select(2, actions.upgrade(state, actor, config, 'speed')), 'upgrade_maximum')
    check.equal(select(2, actions.upgrade(state, actor, config, 'cooling')), 'not_enough_money')
    check.equal(state.upgrades.cooling, 0)
end

function tests.upgrades_refuse_strangers_and_unknown_names()
    local state = create()
    local rich = { money = 100000 }
    check.equal(select(2, actions.upgrade(state, createActor(rich, false), config, 'speed')), 'not_owner')
    for _, name in ipairs({ 'nothing', 5, {}, true }) do
        check.equal(select(2, actions.upgrade(state, createActor(rich), config, name)), 'unknown_action')
    end
end

function tests.pickup_needs_the_owner_an_empty_tray_and_room()
    local full, empty = create({ cash = 5 }), create()
    check.equal(select(2, actions.checkPickup(empty, createActor(nil, false), config, {})), 'not_owner')
    check.equal(select(2, actions.checkPickup(full, createActor(), config, {})), 'collect_first')
    local loaded = createActor()
    loaded.hasRoom = false
    check.equal(select(2, actions.checkPickup(empty, loaded, config, {})), 'cannot_carry')
    check.equal(actions.checkPickup(empty, createActor(), config, {}), true)
end

return tests
