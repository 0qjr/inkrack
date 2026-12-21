local REFRESH_MILLISECONDS = 1500

Panel = {}
local openedId = nil

local function show(view)
    SendNUIMessage({ action = 'show', view = view })
end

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

local function refreshWhileOpened(id)
    while openedId == id do
        Wait(REFRESH_MILLISECONDS)
        if openedId ~= id then
            return
        end
        local view = lib.callback.await('inkrack:view', false, id)
        if not view then
            Panel.closeIfOpenedOn(id)
        elseif openedId == id then
            show(view)
        end
    end
end

function Panel.open(id)
    local view = lib.callback.await('inkrack:view', false, id)
    if not view or openedId then
        return
    end
    openedId = id
    SendNUIMessage({ action = 'open', view = view, texts = lib.getLocales() })
    SetNuiFocus(true, true)
    CreateThread(function()
        refreshWhileOpened(id)
    end)
end

RegisterNUICallback('close', function(_, respond)
    Panel.close()
    respond({})
end)

RegisterNUICallback('act', function(data, respond)
    local id = openedId
    respond({})
    if not id then
        return
    end
    local view = lib.callback.await('inkrack:act', false, id, data.name, data.argument)
    if view and openedId == id then
        show(view)
    end
end)
