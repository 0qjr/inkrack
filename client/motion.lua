local motion = {}

local BILL_HEIGHT = 0.052
local SECONDS_PER_BILL = 1.2
local COMMON_TURN = 20
local SHEET_VARIANTS = 4
local TRAY = { x = 0.428, z = 0.05, depth = 0.045 }
local SLOT = { x = 0.325, z = 0.176 }
local CHUTE = { length = 0.075, slope = 0.21, angle = 12 }
local SLIDE_SHARE = 0.6
local FALL_SWING = 18
local ROW_CLEARANCE = 0.002
local ROW_CYCLE = 2
local ROLL_SIZES = 3
local SCREEN = { x = -0.245, y = -0.270, z = 0.395, width = 0.30, height = 0.169, tilt = 20 }
local SCREEN_CLEARANCE = 0.004

function motion.advance(phase, seconds, pace)
    return (phase + seconds * pace / SECONDS_PER_BILL) % COMMON_TURN
end

function motion.placeSheet(phase, direction)
    local step = 1 / SHEET_VARIANTS
    local share = phase % 1
    local variant = math.floor(share / step)
    local distance = (share - variant * step) * BILL_HEIGHT
    return variant + 1, { x = direction.x * distance, y = 0, z = direction.z * distance }
end

function motion.turnRoller(phase, billsPerTurn)
    return phase * 360 / billsPerTurn % 360
end

function motion.placeStack(fill)
    return { x = TRAY.x, y = 0, z = TRAY.z + TRAY.depth * fill }
end

local function slide(share)
    local distance = CHUTE.length * share
    return { x = SLOT.x + distance, y = 0, z = SLOT.z - distance * CHUTE.slope, roll = CHUTE.angle }
end

local function fall(share, fill)
    local start, landing = slide(1), motion.placeStack(fill)
    local ground = landing.z + ROW_CLEARANCE
    return {
        x = start.x + (landing.x - start.x) * share,
        y = 0,
        z = start.z + (ground - start.z) * share * share,
        roll = CHUTE.angle * (1 - share) + FALL_SWING * math.sin(share * math.pi),
    }
end

function motion.chooseRoll(paper)
    return math.ceil(math.min(paper, 100) * ROLL_SIZES / 100)
end

function motion.placeRow(phase, fill)
    local progress = phase % ROW_CYCLE / ROW_CYCLE
    if progress < SLIDE_SHARE then
        return slide(progress / SLIDE_SHARE)
    end
    return fall((progress - SLIDE_SHARE) / (1 - SLIDE_SHARE), fill)
end

local function placeCorner(side, level)
    local tilt = math.rad(SCREEN.tilt)
    local up = level * SCREEN.height / 2
    return {
        x = SCREEN.x + side * SCREEN.width / 2,
        y = SCREEN.y + up * math.sin(tilt) - SCREEN_CLEARANCE * math.cos(tilt),
        z = SCREEN.z + up * math.cos(tilt) + SCREEN_CLEARANCE * math.sin(tilt),
    }
end

function motion.placeScreen()
    return {
        topLeft = placeCorner(-1, 1),
        topRight = placeCorner(1, 1),
        bottomRight = placeCorner(1, -1),
        bottomLeft = placeCorner(-1, -1),
    }
end

function motion.toWorld(position, offset)
    local angle = math.rad(position.heading)
    local cosine, sine = math.cos(angle), math.sin(angle)
    return {
        x = position.x + offset.x * cosine - offset.y * sine,
        y = position.y + offset.x * sine + offset.y * cosine,
        z = position.z + offset.z,
    }
end

return motion
