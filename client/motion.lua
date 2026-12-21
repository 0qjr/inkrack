local motion = {}

local TRAY = { x = 0.11, y = -0.30, z = 0.064, depth = 0.05 }
local SLOT = { y = -0.112, z = 0.2255 }
local CHUTE = { length = 0.158, slope = 0.14, angle = 8 }
local SLIDE_SHARE = 0.62
local FALL_SWING = 22
local NOTE_CLEARANCE = 0.002
local CYCLE_SECONDS = 2.4

function motion.advance(phase, seconds, pace)
    return (phase + seconds * pace / CYCLE_SECONDS) % 6
end

function motion.placeStack(fill)
    return { x = TRAY.x, y = TRAY.y, z = TRAY.z + TRAY.depth * fill }
end

local function slide(share)
    local distance = CHUTE.length * share
    return {
        x = TRAY.x,
        y = SLOT.y - distance,
        z = SLOT.z - distance * CHUTE.slope,
        pitch = CHUTE.angle,
    }
end

local function fall(share, fill)
    local start, landing = slide(1), motion.placeStack(fill)
    local ground = landing.z + NOTE_CLEARANCE
    return {
        x = TRAY.x,
        y = start.y + (landing.y - start.y) * share,
        z = start.z + (ground - start.z) * share * share,
        pitch = CHUTE.angle * (1 - share) + FALL_SWING * math.sin(share * math.pi),
    }
end

function motion.placeNote(phase, fill)
    local progress = phase % 1
    if progress < SLIDE_SHARE then
        return slide(progress / SLIDE_SHARE)
    end
    return fall((progress - SLIDE_SHARE) / (1 - SLIDE_SHARE), fill)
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
