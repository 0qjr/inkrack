local machine = {}

local MAXIMUM_LEVEL = 100
local HOT_LEVEL = 60
local CRITICAL_LEVEL = 85

local function clamp(value, minimum, maximum)
    return math.max(minimum, math.min(maximum, value))
end

local function readNumber(value, default, minimum, maximum)
    if type(value) ~= 'number' or value ~= value then
        return default
    end
    return clamp(value, minimum, maximum)
end

function machine.create(saved, now, config)
    saved = saved or {}
    local state = {
        cash = readNumber(saved.cash, 0, 0, math.huge),
        heat = readNumber(saved.heat, 0, 0, MAXIMUM_LEVEL),
        ink = readNumber(saved.ink, MAXIMUM_LEVEL, 0, MAXIMUM_LEVEL),
        paper = readNumber(saved.paper, MAXIMUM_LEVEL, 0, MAXIMUM_LEVEL),
        updatedAt = now,
        isPaused = false,
        upgrades = {},
    }
    for name, upgrade in pairs(config.upgrades) do
        state.upgrades[name] = math.floor(readNumber(saved[name], 0, 0, #upgrade.prices))
    end
    return state
end

function machine.describe(state, config)
    local settings, upgrades, levels = config.machine, config.upgrades, state.upgrades
    local speed = 1 + levels.speed * upgrades.speed.effect
    local extraHeat = 1 + levels.speed * upgrades.speed.extraHeat
    local cooling = clamp(1 - levels.cooling * upgrades.cooling.effect, 0, 1)
    local silence = clamp(1 - levels.silencer * upgrades.silencer.effect, 0, 1)
    return {
        cashPerMinute = settings.cashPerMinute * speed,
        heatPerMinute = settings.heatPerMinute * extraHeat * cooling,
        inkPerMinute = settings.inkPerMinute,
        paperPerMinute = settings.paperPerMinute,
        capacity = math.floor(settings.capacity * (1 + levels.capacity * upgrades.capacity.effect)),
        soundDistance = config.distances.sound * silence,
    }
end

local function minutesUntil(remaining, perMinute)
    return perMinute > 0 and math.max(remaining, 0) / perMinute or math.huge
end

function machine.isPrinting(state, config)
    local capacity = machine.describe(state, config).capacity
    local isSupplied = state.ink > 0 and state.paper > 0
    return not state.isPaused and isSupplied and state.cash < capacity
end

function machine.advance(state, now, config)
    local minutes = math.max(now - state.updatedAt, 0) / 60
    state.updatedAt = math.max(now, state.updatedAt)
    if state.isPaused then
        return false
    end

    local rates = machine.describe(state, config)
    local untilNoInk = minutesUntil(state.ink, rates.inkPerMinute)
    local untilNoPaper = minutesUntil(state.paper, rates.paperPerMinute)
    local untilFull = minutesUntil(rates.capacity - state.cash, rates.cashPerMinute)
    local untilOverheat = minutesUntil(MAXIMUM_LEVEL - state.heat, rates.heatPerMinute)
    local printing = math.min(minutes, untilNoInk, untilNoPaper, untilFull)
    local isOverheated = untilOverheat <= printing
    printing = math.min(printing, untilOverheat)

    state.ink = printing == untilNoInk and 0 or state.ink - printing * rates.inkPerMinute
    state.paper = printing == untilNoPaper and 0 or state.paper - printing * rates.paperPerMinute
    state.cash = state.cash + printing * rates.cashPerMinute
    if printing == untilFull then
        state.cash = math.max(state.cash, rates.capacity)
    end
    state.heat = math.min(state.heat + printing * rates.heatPerMinute, MAXIMUM_LEVEL)
    if isOverheated then
        return true
    end

    local resting = minutes - printing
    state.heat = math.max(state.heat - resting * config.machine.idleCoolingPerMinute, 0)
    return false
end

function machine.getStage(state, config)
    if state.isPaused then
        return 'idle'
    elseif state.heat >= CRITICAL_LEVEL then
        return 'critical'
    elseif state.heat >= HOT_LEVEL then
        return 'hot'
    end
    return machine.isPrinting(state, config) and 'running' or 'idle'
end

function machine.pack(state)
    local saved = {
        ink = math.floor(state.ink),
        paper = math.floor(state.paper),
        heat = math.floor(state.heat),
    }
    for name, level in pairs(state.upgrades) do
        saved[name] = level
    end
    return saved
end

return machine
