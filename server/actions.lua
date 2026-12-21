local actions = {}

local MAXIMUM_LEVEL = 100

function actions.collect(state, actor, config)
    if not actor.isOwner and not config.allowTheft then
        return false, 'not_owner'
    end
    local amount = math.floor(state.cash)
    if amount < 1 then
        return false, 'nothing_to_collect'
    elseif not actor.canCarry(config.items.reward, amount) then
        return false, 'cannot_carry'
    end
    state.cash = state.cash - amount
    if not actor.give(config.items.reward, amount) then
        state.cash = state.cash + amount
        return false, 'cannot_carry'
    end
    return true, 'collected', amount
end

function actions.refill(state, actor, config)
    if state.ink >= MAXIMUM_LEVEL then
        return false, 'ink_full'
    elseif not actor.take(config.items.ink, 1) then
        return false, 'no_ink'
    end
    state.ink = MAXIMUM_LEVEL
    return true, 'refilled'
end

function actions.load(state, actor, config)
    if state.paper >= MAXIMUM_LEVEL then
        return false, 'paper_full'
    elseif not actor.take(config.items.paper, 1) then
        return false, 'no_paper'
    end
    state.paper = MAXIMUM_LEVEL
    return true, 'loaded'
end

function actions.cool(state, actor, config)
    if state.heat <= 0 then
        return false, 'already_cold'
    elseif not actor.take(config.items.coolant, 1) then
        return false, 'no_coolant'
    end
    state.heat = math.max(state.heat - config.machine.coolantEffect, 0)
    return true, 'cooled'
end

function actions.upgrade(state, actor, config, name)
    local upgrade = type(name) == 'string' and config.upgrades[name]
    if not upgrade then
        return false, 'unknown_action'
    elseif not actor.isOwner then
        return false, 'not_owner'
    end
    local price = upgrade.prices[state.upgrades[name] + 1]
    if not price then
        return false, 'upgrade_maximum'
    elseif not actor.take(config.items.payment, price) then
        return false, 'not_enough_money'
    end
    state.upgrades[name] = state.upgrades[name] + 1
    return true, 'upgraded'
end

function actions.checkPickup(state, actor, config, metadata)
    if not actor.isOwner then
        return false, 'not_owner'
    elseif state.cash >= 1 then
        return false, 'collect_first'
    elseif not actor.canCarry(config.items.printer, 1, metadata) then
        return false, 'cannot_carry'
    end
    return true
end

return actions
