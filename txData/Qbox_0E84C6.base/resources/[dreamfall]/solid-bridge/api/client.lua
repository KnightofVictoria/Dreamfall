local frameworkId = Pick.framework()
local core = Parts.framework(frameworkId)
local inventory = Parts.inventory(core)
local vehicle = Parts.vehicle()
local properties = Parts.properties(frameworkId)
local target = Parts.target()
local screen = Parts.screen(core, frameworkId)
local appearance = Parts.appearance()
local housing = Parts.housing(frameworkId, core)
local charactersSupported = frameworkId == 'qb' or frameworkId == 'qbx' or frameworkId == 'esx'

SOLID = {
    framework = function()
        return frameworkId
    end,

    player = {
        data = function()
            return Kit.safe(core.data, {})
        end,
        loaded = function()
            return Kit.safe(core.loaded, false) == true
        end,
        dead = function()
            return Kit.safe(core.dead, false) == true
        end,
        job = function()
            return Kit.safe(core.job, 'unemployed')
        end,
        jobInfo = function()
            return Kit.safe(core.jobInfo, {})
        end,
        gang = function()
            return Kit.safe(core.gang, nil)
        end,
        gangInfo = function()
            return Kit.safe(core.gangInfo, {})
        end,
        money = function(account)
            return tonumber(Kit.safe(core.money, 0, account)) or 0
        end,
        meta = function(key)
            return Kit.safe(core.meta, nil, key)
        end,
        name = function()
            return Kit.safe(core.name, '')
        end,
    },

    items = {
        list = inventory.list,
        inventory = inventory.carried,
        image = inventory.image,
        system = inventory.system,
    },

    vehicle = {
        fuel = vehicle.fuel,
        setFuel = vehicle.setFuel,
        giveKeys = vehicle.giveKeys,
        removeKeys = vehicle.removeKeys,
        fuelSystem = vehicle.fuelSystem,
        keySystem = vehicle.keySystem,
        properties = properties.read,
        setProperties = properties.write,
        propertiesSystem = properties.system,
    },

    target = {
        entity = target.entity,
        clearEntity = target.clearEntity,
        model = target.model,
        clearModel = target.clearModel,
        box = target.box,
        sphere = target.sphere,
        clearZone = target.clearZone,
        system = target.system,
    },

    ui = {
        showText = screen.showText,
        hideText = screen.hideText,
        progress = screen.progress,
        textSystem = screen.textSystem,
        progressSystem = screen.progressSystem,
    },

    appearance = {
        apply = appearance.apply,
        model = appearance.model,
        creator = appearance.creator,
        busy = appearance.busy,
        system = appearance.system,
    },

    housing = {
        enter = housing.enter,
        resume = housing.resume,
        claimStarter = housing.claimStarter,
        clearInside = housing.clearInside,
        system = housing.system,
    },

    characters = {
        supported = function()
            return charactersSupported
        end,
        spawned = function()
            if not charactersSupported then return false end
            if frameworkId == 'esx' then
                TriggerServerEvent('esx:onPlayerSpawn')
                TriggerEvent('esx:onPlayerSpawn')
                TriggerEvent('esx:restoreLoadout')
                return true
            end
            TriggerServerEvent('QBCore:Server:OnPlayerLoaded')
            TriggerEvent('QBCore:Client:OnPlayerLoaded')
            return true
        end,
    },

    notify = screen.notify,
}

exports('api', function()
    return SOLID
end)

if core.watch then
    local ok, err = pcall(core.watch, {
        loaded = function()
            TriggerEvent('solid-bridge:playerLoaded')
        end,
        unloaded = function()
            TriggerEvent('solid-bridge:playerUnloaded')
        end,
        job = function(name, label, gradeLabel, grade)
            TriggerEvent('solid-bridge:jobChanged', name, label, gradeLabel, grade)
        end,
        gang = function(name, label, gradeLabel, grade)
            TriggerEvent('solid-bridge:gangChanged', name, label, gradeLabel, grade)
        end,
    })
    if not ok then Log.fail(('could not listen to framework events: %s'):format(tostring(err))) end
end

RegisterNetEvent('solid-bridge:notify', function(message, kind, duration)
    SOLID.notify(message, kind, duration)
end)

Log.ok(('client ready | framework %s | inventory %s | target %s | text %s | progress %s | fuel %s | keys %s | vehicle props %s | appearance %s | housing %s'):format(
    frameworkId,
    inventory.system(),
    target.system(),
    screen.textSystem(),
    screen.progressSystem(),
    vehicle.fuelSystem(),
    vehicle.keySystem(),
    properties.system(),
    appearance.system(),
    housing.system()
))
