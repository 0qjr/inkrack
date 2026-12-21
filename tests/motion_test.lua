local check = require 'tests.check'
local motion = require 'client.motion'

local BILL_HEIGHT = 0.052
local tests = {}

function tests.rows_land_flat_on_the_stack()
    local landed = motion.placeRow(1.9999999, 0.5)
    check.equal(math.abs(landed.z - motion.placeStack(0.5).z - 0.002) < 0.0001, true)
    check.equal(math.abs(landed.roll) < 0.001, true)
end

function tests.rows_never_jump_or_climb()
    local previous = motion.placeRow(0, 0)
    for step = 1, 1999 do
        local current = motion.placeRow(step / 1000, 0)
        check.equal(current.z <= previous.z, true)
        check.equal(math.abs(current.z - previous.z) < 0.002, true)
        check.equal(math.abs(current.x - previous.x) < 0.002, true)
        previous = current
    end
end

function tests.the_sheet_advances_without_a_seam()
    for step = 0, 3999 do
        local phase = step / 1000
        local variant, offset = motion.placeSheet(phase, { x = 1, z = 0 })
        local travelled = offset.x + (variant - 1) * BILL_HEIGHT / 4
        check.near(travelled, phase % 1 * BILL_HEIGHT)
        check.equal(offset.x < BILL_HEIGHT / 4, true)
    end
end

function tests.rollers_turn_once_for_all_their_bills()
    check.near(motion.turnRoller(1, 4), 90)
    check.near(motion.turnRoller(1, 5), 72)
    check.near(motion.turnRoller(20, 4), 0)
    check.near(motion.turnRoller(20, 5), 0)
end

function tests.a_faster_printer_moves_faster()
    check.near(motion.advance(0, 1.2, 1), 1)
    check.near(motion.advance(0, 1.2, 2), 2)
    check.near(motion.advance(19.5, 1.2, 1), 0.5)
end

function tests.the_stack_grows_with_the_cash()
    check.near(motion.placeStack(0).z, 0.05)
    check.near(motion.placeStack(1).z, 0.095)
end

function tests.the_roll_shrinks_until_it_is_gone()
    for paper, size in pairs({ [100] = 3, [67] = 3, [66] = 2, [33] = 1, [0.1] = 1, [0] = 0 }) do
        check.equal(motion.chooseRoll(paper), size)
    end
end

function tests.the_screen_leans_back()
    local corners = motion.placeScreen()
    check.near(corners.topRight.x - corners.topLeft.x, 0.30)
    check.equal(corners.topLeft.z > corners.bottomLeft.z, true)
    check.equal(corners.topLeft.y > corners.bottomLeft.y, true)
end

function tests.offsets_follow_the_heading()
    local world = motion.toWorld({ x = 10, y = 20, z = 30, heading = 90 }, { x = 1, y = 2, z = 3 })
    check.near(world.x, 8)
    check.near(world.y, 21)
    check.near(world.z, 33)
end

return tests
