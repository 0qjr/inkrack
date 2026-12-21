local config = require 'config'
local machine = require 'shared.machine'

local mirror = {}

local function getSeconds()
    return GetGameTimer() / 1000
end

function mirror.receive(printer, public)
    printer.state = public.state
    printer.state.updatedAt = getSeconds() - public.age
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

function mirror.describe(printer)
    local state = printer.state
    machine.advance(state, getSeconds(), config)
    local rates = machine.describe(state, config)
    return {
        stage = machine.getStage(state, config),
        isPrinting = machine.isPrinting(state, config),
        isPaused = state.isPaused,
        cash = math.floor(state.cash),
        capacity = rates.capacity,
        fill = math.min(state.cash / rates.capacity, 1),
        cashPerMinute = math.floor(rates.cashPerMinute + 0.5),
        pace = rates.cashPerMinute / config.machine.cashPerMinute,
        heat = state.heat,
        ink = state.ink,
        paper = state.paper,
        soundDistance = rates.soundDistance,
        upgrades = describeUpgrades(state),
    }
end

return mirror
