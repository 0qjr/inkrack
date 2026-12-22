local check = require 'tests.check'
local config = require 'config'
local machine = require 'shared.machine'

local START = 1800000000
local tests = {}

local function createPair(saved, age)
    saved = saved or {}
    saved.ink = saved.ink or 100
    saved.paper = saved.paper or 100
    local timer = { value = 500000 }
    GetGameTimer = function()
        return timer.value
    end
    local mirror = require 'client.mirror'
    local source = machine.create(saved, START, config)
    local copy = machine.create(saved, START, config)
    local printer = {}
    mirror.receive(printer, { state = copy, age = age or 0 })
    return mirror, printer, source, timer
end

function tests.the_screen_follows_the_server()
    local mirror, printer, source, timer = createPair({ speed = 1, ink = 60 })
    for _ = 1, 2400 do
        timer.value = timer.value + 250
        mirror.describe(printer)
    end
    machine.advance(source, START + 600, config)
    local view = mirror.describe(printer)
    check.equal(math.abs(printer.state.cash - source.cash) < 0.001, true)
    check.equal(math.abs(view.heat - source.heat) < 0.001, true)
    check.equal(math.abs(view.ink - source.ink) < 0.001, true)
end

function tests.the_screen_counts_every_dollar()
    local mirror, printer, _, timer = createPair()
    local previous = 0
    for _ = 1, 1000 do
        timer.value = timer.value + 250
        local cash = mirror.describe(printer).cash
        check.equal(cash == previous or cash == previous + 1, true)
        previous = cash
    end
    check.equal(previous, 166)
end

function tests.an_old_message_catches_up()
    local mirror, printer = createPair({}, 60)
    check.equal(mirror.describe(printer).cash, 40)
end

function tests.the_screen_shows_the_stage_and_the_prices()
    local mirror, printer = createPair({ heat = 90, silencer = 3 })
    local view = mirror.describe(printer)
    check.equal(view.stage, 'critical')
    check.equal(view.isPrinting, true)
    check.equal(view.upgrades.speed.price, config.upgrades.speed.prices[1])
    check.equal(view.upgrades.silencer.price, nil)
end

return tests
