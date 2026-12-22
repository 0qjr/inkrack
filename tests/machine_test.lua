local check = require 'tests.check'
local config = require 'config'
local machine = require 'shared.machine'

local START = 1800000000
local MINUTE = 60
local tests = {}

local function create(saved)
    saved = saved or {}
    saved.ink = saved.ink or 100
    saved.paper = saved.paper or 100
    return machine.create(saved, START, config)
end

function tests.a_new_printer_is_empty_and_waits()
    local state = machine.create(nil, START, config)
    check.equal(state.ink, 0)
    check.equal(state.paper, 0)
    machine.advance(state, START + 60 * MINUTE, config)
    check.equal(state.cash, 0)
    check.equal(state.heat, 0)
    check.equal(machine.getStage(state, config), 'idle')
end

function tests.prints_heats_and_uses_ink()
    local state = create()
    check.equal(machine.advance(state, START + 10 * MINUTE, config), false)
    check.near(state.cash, 400)
    check.near(state.heat, 40)
    check.near(state.ink, 75)
    check.near(state.paper, 68)
end

function tests.explodes_when_nobody_cools_it()
    local state = create()
    check.equal(machine.advance(state, START + 24 * MINUTE, config), false)
    check.equal(machine.advance(state, START + 25 * MINUTE, config), true)
end

function tests.steps_give_the_same_result_as_one_long_wait()
    local once, often = create({ ink = 30 }), create({ ink = 30 })
    machine.advance(once, START + 20 * MINUTE, config)
    for second = 5, 20 * MINUTE, 5 do
        machine.advance(often, START + second, config)
    end
    check.near(once.cash, often.cash)
    check.near(once.heat, often.heat)
    check.equal(once.ink, 0)
    check.equal(often.ink, 0)
end

function tests.stops_and_cools_when_the_ink_is_empty()
    local state = create({ ink = 25 })
    machine.advance(state, START + 15 * MINUTE, config)
    check.near(state.cash, 400)
    check.equal(state.ink, 0)
    check.near(state.heat, 10)
    check.equal(machine.getStage(state, config), 'idle')
end

function tests.stops_and_cools_when_the_paper_is_empty()
    local state = create({ paper = 32 })
    machine.advance(state, START + 15 * MINUTE, config)
    check.near(state.cash, 400)
    check.equal(state.paper, 0)
    check.near(state.ink, 75)
    check.near(state.heat, 10)
    check.equal(machine.isPrinting(state, config), false)
end

function tests.stops_when_the_tray_is_full()
    local state = create({ cash = 1480 })
    check.equal(machine.advance(state, START + 600 * MINUTE, config), false)
    check.equal(state.cash, 1500)
    check.equal(state.heat, 0)
    check.equal(machine.isPrinting(state, config), false)
end

function tests.a_paused_printer_does_not_change()
    local state = create({ cash = 10, heat = 90 })
    state.isPaused = true
    check.equal(machine.advance(state, START + 1000 * MINUTE, config), false)
    check.equal(state.cash, 10)
    check.equal(state.heat, 90)
    state.isPaused = false
    machine.advance(state, START + 1001 * MINUTE, config)
    check.near(state.cash, 50)
end

function tests.a_clock_that_goes_back_changes_nothing()
    local state = create()
    machine.advance(state, START - 100, config)
    check.equal(state.cash, 0)
    check.equal(state.updatedAt, START)
end

function tests.upgrades_change_the_rates()
    local rates = machine.describe(create({ speed = 2, cooling = 1, capacity = 3, silencer = 2 }), config)
    check.near(rates.cashPerMinute, 68)
    check.near(rates.heatPerMinute, 4 * 1.3 * 0.8)
    check.equal(rates.capacity, 3750)
    check.near(rates.soundDistance, 7.5)
end

function tests.stages_follow_the_heat()
    for heat, stage in pairs({ [0] = 'running', [59] = 'running', [60] = 'hot', [85] = 'critical' }) do
        check.equal(machine.getStage(create({ heat = heat }), config), stage)
    end
end

function tests.invalid_saved_values_are_corrected()
    local state = create({ cash = -5, heat = 0 / 0, ink = 900, speed = 99, cooling = 1.7, capacity = 'a' })
    check.equal(state.cash, 0)
    check.equal(state.heat, 0)
    check.equal(state.ink, 100)
    check.equal(state.upgrades.speed, 3)
    check.equal(state.upgrades.cooling, 1)
    check.equal(state.upgrades.capacity, 0)
end

function tests.a_picked_up_printer_keeps_its_wear_and_upgrades()
    local restored = create(machine.pack(create({ heat = 99.9, ink = 12.5, paper = 8.9, speed = 2 })))
    check.equal(restored.heat, 99)
    check.equal(restored.ink, 12)
    check.equal(restored.paper, 8)
    check.equal(restored.upgrades.speed, 2)
    check.equal(restored.cash, 0)
end

return tests
