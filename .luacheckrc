std = 'lua54'
max_line_length = 110

local shared = {
    'lib', 'cache', 'locale', 'exports', 'CreateThread', 'Wait', 'AddEventHandler',
    'GetEntityCoords', 'GetGameTimer',
}

local function extend(names)
    local merged = {}
    for _, list in ipairs({ shared, names }) do
        for _, name in ipairs(list) do
            merged[#merged + 1] = name
        end
    end
    return merged
end

files['server/*.lua'] = {
    read_globals = extend({
        'MySQL', 'TriggerClientEvent', 'GetPlayerPed', 'GetEntityHealth', 'GetPlayerRoutingBucket',
        'GetPlayerIdentifierByType', 'source',
    }),
}
files['client/*.lua'] = {
    globals = { 'Effects', 'Display', 'Parts', 'Placement', 'Panel' },
    read_globals = extend({
        'vec3', 'joaat', 'RegisterNetEvent', 'RegisterNUICallback', 'SendNUIMessage', 'SetNuiFocus',
        'CreateObjectNoOffset', 'DeleteEntity', 'FreezeEntityPosition', 'SetEntityAlpha',
        'SetEntityCollision', 'SetEntityCoordsNoOffset', 'SetEntityHeading', 'SetEntityInvincible',
        'GetEntityHeading', 'IsEntityDead', 'GetModelDimensions', 'SetModelAsNoLongerNeeded',
        'DisableControlAction', 'IsDisabledControlJustPressed', 'UseParticleFxAsset',
        'StartParticleFxLoopedAtCoord', 'StartParticleFxNonLoopedAtCoord', 'StopParticleFxLooped',
        'ShakeGameplayCam', 'SetPedToRagdoll', 'ApplyDamageToPed', 'SetEntityRotation',
        'SetEntityVisible', 'GetFrameTime', 'DrawLightWithRange', 'DrawSpritePoly',
    }),
}
files['tests/*.lua'] = { global = false, self = false }
files['fxmanifest.lua'] = { global = false }
