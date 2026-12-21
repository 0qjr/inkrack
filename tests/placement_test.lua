local check = require 'tests.check'
local config = require 'config'
local placement = require 'server.placement'

local PLAYER = { x = 100, y = 200, z = 30 }
local tests = {}

local function at(x, y, z)
    return { x = x, y = y, z = z, heading = 0 }
end

local function examine(position, printers)
    return select(2, placement.check(position, PLAYER, 'me', printers or {}, config))
end

function tests.a_close_free_spot_is_accepted()
    check.equal(placement.check(at(101, 200, 30), PLAYER, 'me', {}, config), true)
end

function tests.a_far_spot_is_refused()
    check.equal(examine(at(105, 200, 30)), 'too_far')
end

function tests.forged_positions_are_refused()
    local forged = {
        'text',
        {},
        at('100', 200, 30),
        at(0 / 0, 200, 30),
        at(math.huge, 200, 30),
        { x = 100, y = 200, z = 30 },
    }
    for _, position in ipairs(forged) do
        check.equal(examine(position), 'unknown_action')
    end
    check.equal(examine(nil), 'unknown_action')
end

function tests.two_printers_cannot_overlap()
    local others = { [7] = { owner = 'other', position = at(101.5, 200, 30) } }
    check.equal(examine(at(101, 200, 30), others), 'too_close')
    check.equal(examine(at(99, 200, 30), others), nil)
end

function tests.each_owner_has_a_limit()
    local mine = {
        [3] = { owner = 'me', position = at(0, 0, 0) },
        [9] = { owner = 'me', position = at(5, 0, 0) },
        [12] = { owner = 'other', position = at(9, 0, 0) },
    }
    check.equal(examine(at(101, 200, 30), mine), 'too_many')
    mine[9] = nil
    check.equal(examine(at(101, 200, 30), mine), nil)
end

return tests
