Parts = Parts or {}

local FUEL = {
    {
        id = 'ox_fuel',
        resources = { 'ox_fuel' },
        read = function(vehicle)
            return Entity(vehicle).state.fuel
        end,
        write = function(vehicle, level)
            Entity(vehicle).state:set('fuel', level, true)
        end,
    },
    { id = 'LegacyFuel', resources = { 'LegacyFuel' } },
    { id = 'cdn-fuel', resources = { 'cdn-fuel' } },
    { id = 'ps-fuel', resources = { 'ps-fuel' } },
    { id = 'qb-fuel', resources = { 'qb-fuel' } },
    { id = 'lj-fuel', resources = { 'lj-fuel' } },
    { id = 'Renewed-Fuel', resources = { 'Renewed-Fuel' } },
    { id = 'qs-fuelstations', resources = { 'qs-fuelstations' } },
    { id = 'okokGasStation', resources = { 'okokGasStation' } },
    { id = 'BigDaddy-Fuel', resources = { 'BigDaddy-Fuel' } },
    { id = 'x-fuel', resources = { 'x-fuel' } },
    { id = 'lc_fuel', resources = { 'lc_fuel' } },
    { id = 'savana-fuel', resources = { 'savana-fuel' } },
    { id = 'esx-sna-fuel', resources = { 'esx-sna-fuel' } },
    { id = 'rcore_fuel', resources = { 'rcore_fuel' }, get = 'GetVehicleFuelPercentage', set = 'SetVehicleFuel' },
    { id = 'ti_fuel', resources = { 'ti_fuel' }, get = 'getFuel', set = 'setFuel' },
    { id = 'native', fallback = true },
}

local function qbLocalKeys(_, plate)
    TriggerEvent('qb-vehiclekeys:client:AddKeys', plate)
end

local function qbStyleKeys(id, quiet)
    return {
        id = id,
        resources = { id },
        give = function(_, plate)
            TriggerServerEvent('qb-vehiclekeys:server:AcquireVehicleKeys', plate)
        end,
        quiet = quiet,
        take = function(_, plate)
            TriggerEvent('qb-vehiclekeys:client:RemoveKeys', plate)
        end,
    }
end

local KEYS = {
    qbStyleKeys('qbx_vehiclekeys'),
    qbStyleKeys('qb-vehiclekeys', qbLocalKeys),
    { id = 'qs-vehiclekeys', resources = { 'qs-vehiclekeys' }, giveExport = 'GiveKeys', takeExport = 'RemoveKeys' },
    { id = 'Renewed-Vehiclekeys', resources = { 'Renewed-Vehiclekeys' }, giveExport = 'addKey', takeExport = 'removeKey' },
    {
        id = 'wasabi_carlock',
        resources = { 'wasabi_carlock' },
        give = function(_, plate)
            TriggerServerEvent('wasabi_carlock:giveKey', plate)
        end,
        take = function(_, plate)
            TriggerServerEvent('wasabi_carlock:removeKey', plate)
        end,
    },
    { id = 'okokGarage', resources = { 'okokGarage' }, giveExport = 'GiveKeys', takeExport = 'RemoveKeys' },
    { id = 'cd_garage', resources = { 'cd_garage' }, giveExport = 'GiveKeys', takeExport = 'RemoveKeys' },
    { id = 'mk_vehiclekeys', resources = { 'mk_vehiclekeys' }, giveExport = 'AddKey', takeExport = 'RemoveKey' },
    {
        id = 'native',
        fallback = true,
        give = function(vehicle)
            SetVehicleDoorsLocked(vehicle, 1)
        end,
    },
}

function Parts.vehicle()
    local fuel = Pick.service('fuel', BridgeConfig.Systems.Fuel, FUEL)
    local keys = Pick.service('vehicle keys', BridgeConfig.Systems.Keys, KEYS)

    local function real(vehicle)
        return type(vehicle) == 'number' and vehicle ~= 0 and DoesEntityExist(vehicle)
    end

    local function plateOf(vehicle, plate)
        return Kit.plate(plate) or Kit.plate(GetVehicleNumberPlateText(vehicle))
    end

    local api = {}

    function api.fuelSystem()
        return fuel.id
    end

    function api.keySystem()
        return keys.id
    end

    function api.fuel(vehicle)
        if not real(vehicle) then return 0.0 end

        local entry = fuel.entry
        local level
        if entry and not entry.fallback then
            if entry.read then
                level = Kit.safe(entry.read, nil, vehicle)
            else
                level = Kit.call(fuel.resource, entry.get or 'GetFuel', vehicle)
            end
        end

        level = tonumber(level) or GetVehicleFuelLevel(vehicle)
        return level + 0.0
    end

    function api.setFuel(vehicle, level)
        level = tonumber(level)
        if not real(vehicle) or not level then return false end

        local entry = fuel.entry
        if entry and not entry.fallback then
            if entry.write then
                pcall(entry.write, vehicle, level + 0.0)
            else
                Kit.invoke(fuel.resource, entry.set or 'SetFuel', vehicle, level + 0.0)
            end
        end

        SetVehicleFuelLevel(vehicle, level + 0.0)
        return true
    end

    function api.giveKeys(vehicle, plate, quiet)
        if not real(vehicle) then return false end
        plate = plateOf(vehicle, plate)

        local entry = keys.entry
        if not entry then return false end
        local give = quiet and entry.quiet or entry.give
        if give then
            local ok = pcall(give, vehicle, plate)
            return ok
        end

        local ok = Kit.invoke(keys.resource, entry.giveExport, plate)
        return ok
    end

    function api.removeKeys(vehicle, plate)
        if not real(vehicle) then return false end
        plate = plateOf(vehicle, plate)

        local entry = keys.entry
        if not entry then return false end
        if entry.take then
            local ok = pcall(entry.take, vehicle, plate)
            return ok
        end

        if not entry.takeExport then return false end
        local ok = Kit.invoke(keys.resource, entry.takeExport, plate)
        return ok
    end

    return api
end
