local GROUND_AND_OBJECTS = 17
local FLAT_SURFACE = 0.9
local ROTATION_STEP = 7.5
local VALID_OPACITY = 200
local INVALID_OPACITY = 90
local CONTROLS = { confirm = 38, cancel = 177, rotateLeft = 241, rotateRight = 242 }
local BLOCKED_CONTROLS = { 14, 15, 16, 17, 24, 25, 37, 38, 140, 141, 142, 177, 200, 241, 242, 257 }

Placement = {}
local isPlacing = false

local function createGhost(model)
    lib.requestModel(model)
    local coords = GetEntityCoords(cache.ped)
    local ghost = CreateObjectNoOffset(model, coords.x, coords.y, coords.z, false, false, false)
    SetEntityCollision(ghost, false, false)
    FreezeEntityPosition(ghost, true)
    SetModelAsNoLongerNeeded(model)
    return ghost
end

local function findSpot(ghost, heading, bottom, maximumDistance)
    local isHit, _, coords, normal = lib.raycast.fromCamera(GROUND_AND_OBJECTS, 4, 10.0)
    if not isHit then
        SetEntityAlpha(ghost, 0, false)
        return nil
    end
    local spot = { x = coords.x, y = coords.y, z = coords.z - bottom, heading = heading }
    SetEntityCoordsNoOffset(ghost, spot.x, spot.y, spot.z, false, false, false)
    SetEntityHeading(ghost, heading)
    local distance = #(GetEntityCoords(cache.ped) - vec3(spot.x, spot.y, spot.z))
    local isValid = normal.z >= FLAT_SURFACE and distance <= maximumDistance
    SetEntityAlpha(ghost, isValid and VALID_OPACITY or INVALID_OPACITY, false)
    return isValid and spot or nil
end

local function blockControls()
    for _, control in ipairs(BLOCKED_CONTROLS) do
        DisableControlAction(0, control, true)
    end
end

local function chooseSpot(ghost, model, maximumDistance)
    local bottom = GetModelDimensions(model).z
    local heading = GetEntityHeading(cache.ped)
    while not IsEntityDead(cache.ped) and not cache.vehicle do
        blockControls()
        local spot = findSpot(ghost, heading, bottom, maximumDistance)
        if IsDisabledControlJustPressed(0, CONTROLS.cancel) then
            return nil
        elseif spot and IsDisabledControlJustPressed(0, CONTROLS.confirm) then
            return spot
        elseif IsDisabledControlJustPressed(0, CONTROLS.rotateLeft) then
            heading = (heading + ROTATION_STEP) % 360
        elseif IsDisabledControlJustPressed(0, CONTROLS.rotateRight) then
            heading = (heading - ROTATION_STEP) % 360
        end
    end
    return nil
end

function Placement.start(slotId, config)
    if isPlacing or cache.vehicle then
        return
    end
    isPlacing = true
    local model = joaat(config.model)
    local ghost = createGhost(model)
    lib.showTextUI(locale('placement_help'))
    local spot = chooseSpot(ghost, model, config.distances.place)
    lib.hideTextUI()
    DeleteEntity(ghost)
    isPlacing = false
    if spot then
        lib.callback.await('inkrack:place', false, slotId, spot)
    end
end
