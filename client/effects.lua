local PARTICLE_ASSET = 'core'
local LOOPED_EFFECTS = {
    hot = { 'ent_amb_generator_smoke' },
    critical = { 'ent_amb_smoke_general', 'ent_amb_fbi_fire_sm' },
}
local EXPLOSION_EFFECTS = { 'exp_grd_grenade', 'exp_grd_grenade_smoke' }
local EFFECT_HEIGHT = 0.5
local EFFECT_SCALE = 0.6
local SHAKE_DISTANCE = 20.0

Effects = {}

function Effects.stop(printer)
    for _, handle in ipairs(printer.effects or {}) do
        StopParticleFxLooped(handle, false)
    end
    printer.effects = {}
end

function Effects.start(printer)
    Effects.stop(printer)
    local position = printer.position
    for _, name in ipairs(LOOPED_EFFECTS[printer.view.stage] or {}) do
        lib.requestNamedPtfxAsset(PARTICLE_ASSET)
        UseParticleFxAsset(PARTICLE_ASSET)
        local handle = StartParticleFxLoopedAtCoord(
            name, position.x, position.y, position.z + EFFECT_HEIGHT,
            0.0, 0.0, 0.0, EFFECT_SCALE, false, false, false, false
        )
        printer.effects[#printer.effects + 1] = handle
    end
end

function Effects.explode(position, explosion)
    local center = vec3(position.x, position.y, position.z)
    local distance = #(GetEntityCoords(cache.ped) - center)
    lib.requestNamedPtfxAsset(PARTICLE_ASSET)
    for _, name in ipairs(EXPLOSION_EFFECTS) do
        UseParticleFxAsset(PARTICLE_ASSET)
        StartParticleFxNonLoopedAtCoord(
            name, center.x, center.y, center.z, 0.0, 0.0, 0.0, 1.0, false, false, false
        )
    end
    if distance < SHAKE_DISTANCE then
        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.3 * (1 - distance / SHAKE_DISTANCE))
    end
    if distance < explosion.radius then
        SetPedToRagdoll(cache.ped, 1500, 1500, 0, false, false, false)
        ApplyDamageToPed(cache.ped, explosion.damage, false)
    end
end
