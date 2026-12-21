local check = require 'tests.check'
local motion = require 'client.motion'

local tests = {}

function tests.notes_leave_the_slot_and_land_flat_on_the_stack()
    local start, landed = motion.placeNote(0, 0.5), motion.placeNote(0.9999999, 0.5)
    check.near(start.y, -0.112)
    check.near(start.z, 0.2255)
    check.equal(math.abs(landed.z - motion.placeStack(0.5).z - 0.002) < 0.0001, true)
    check.equal(math.abs(landed.pitch) < 0.001, true)
end

function tests.notes_never_jump_or_climb_during_a_cycle()
    local previous = motion.placeNote(0, 0)
    for step = 1, 999 do
        local current = motion.placeNote(step / 1000, 0)
        check.equal(current.z <= previous.z, true)
        check.equal(math.abs(current.z - previous.z) < 0.002, true)
        check.equal(math.abs(current.y - previous.y) < 0.002, true)
        previous = current
    end
end

function tests.the_stack_grows_with_the_cash()
    check.near(motion.placeStack(0).z, 0.064)
    check.near(motion.placeStack(1).z, 0.114)
end

function tests.a_faster_printer_moves_faster()
    check.near(motion.advance(0, 1.2, 1), 0.5)
    check.near(motion.advance(0, 1.2, 2), 1)
    check.near(motion.advance(5.5, 2.4, 1), 0.5)
end

function tests.offsets_follow_the_heading()
    local world = motion.toWorld({ x = 10, y = 20, z = 30, heading = 90 }, { x = 1, y = 2, z = 3 })
    check.near(world.x, 8)
    check.near(world.y, 21)
    check.near(world.z, 33)
end

return tests
