local CLOSING_MARGIN = 1.0

local config = require 'config'

Panel = {}
local openedId = nil

function Panel.close()
    if not openedId then
        return
    end
    openedId = nil
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'hide' })
end

function Panel.closeIfOpenedOn(id)
    if openedId == id then
        Panel.close()
    end
end

local function isInReach(position)
    local distance = #(GetEntityCoords(cache.ped) - vec3(position.x, position.y, position.z))
    return distance <= config.distances.use + CLOSING_MARGIN and not IsEntityDead(cache.ped)
end

function Panel.show(printer)
    if openedId ~= printer.id then
        return
    elseif not isInReach(printer.position) then
        Panel.close()
        return
    end
    SendNUIMessage({ action = 'show', view = printer.view })
end

function Panel.open(printer)
    if openedId or not printer or not printer.view then
        return
    end
    local access = lib.callback.await('inkrack:view', false, printer.id)
    if not access or openedId or not printer.view then
        return
    end
    openedId = printer.id
    SendNUIMessage({
        action = 'open', view = printer.view, isOwner = access.isOwner, texts = lib.getLocales(),
    })
    SetNuiFocus(true, true)
end

RegisterNUICallback('close', function(_, respond)
    Panel.close()
    respond({})
end)

RegisterNUICallback('act', function(data, respond)
    local id = openedId
    respond({})
    if id then
        lib.callback.await('inkrack:act', false, id, data.name, data.argument)
    end
end)
