local placement = {}

local MAXIMUM_COORDINATE = 20000

local function isFinite(value)
    return type(value) == 'number' and value == value and math.abs(value) < MAXIMUM_COORDINATE
end

function placement.measure(first, second)
    local x, y, z = first.x - second.x, first.y - second.y, first.z - second.z
    return math.sqrt(x * x + y * y + z * z)
end

function placement.isValid(position)
    return type(position) == 'table'
        and isFinite(position.x)
        and isFinite(position.y)
        and isFinite(position.z)
        and isFinite(position.heading)
end

function placement.check(position, playerPosition, owner, printers, config)
    if not placement.isValid(position) then
        return false, 'unknown_action'
    elseif placement.measure(position, playerPosition) > config.distances.place then
        return false, 'too_far'
    end
    local count = 0
    for _, printer in pairs(printers) do
        if printer.owner == owner then
            count = count + 1
        end
        if placement.measure(position, printer.position) < config.distances.spacing then
            return false, 'too_close'
        end
    end
    if count >= config.printersPerPlayer then
        return false, 'too_many'
    end
    return true
end

return placement
