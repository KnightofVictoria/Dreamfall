Parts = Parts or {}

local MODS = {
    [0] = 'modSpoilers', 'modFrontBumper', 'modRearBumper', 'modSideSkirt', 'modExhaust', 'modFrame', 'modGrille',
    'modHood', 'modFender', 'modRightFender', 'modRoof', 'modEngine', 'modBrakes', 'modTransmission', 'modHorns',
    'modSuspension', 'modArmor', nil, nil, nil, nil, nil, nil, 'modFrontWheels', 'modBackWheels', 'modPlateHolder',
    'modVanityPlate', 'modTrimA', 'modOrnaments', 'modDashboard', 'modDial', 'modDoorSpeaker', 'modSeats',
    'modSteeringWheel', 'modShifterLeavers', 'modAPlate', 'modSpeakers', 'modTrunk', 'modHydrolic', 'modEngineBlock',
    'modAirFilter', 'modStruts', 'modArchCover', 'modAerials', 'modTrimB', 'modTank', 'modWindows', 'modDoorR',
    'modLivery', 'modLightbar',
}

local TOGGLES = {
    [17] = 'modNitrous',
    [18] = 'modTurbo',
    [19] = 'modSubwoofer',
    [20] = 'modSmokeEnabled',
    [21] = 'modHydraulics',
    [22] = 'modXenon',
}

local ALIASES = {
    modKit17 = 'modNitrous',
    modKit19 = 'modSubwoofer',
    modKit21 = 'modHydraulics',
    modKit47 = 'modDoorR',
    modKit49 = 'modLightbar',
}

local TYRES = { 0, 1, 2, 3, 4, 5, 45, 47 }

local function rgb(r, g, b)
    return { tonumber(r) or 0, tonumber(g) or 0, tonumber(b) or 0 }
end

local function colour(value)
    if type(value) ~= 'table' then return nil end
    local r = value[1] or value.r
    local g = value[2] or value.g
    local b = value[3] or value.b
    if r == nil or g == nil or b == nil then return nil end
    return math.floor(tonumber(r) or 0), math.floor(tonumber(g) or 0), math.floor(tonumber(b) or 0)
end

local function flag(value)
    return value == true or value == 1 or value == '1' or value == 'true'
end

local function condition(vehicle)
    local windows, doors, tyres = {}, {}, {}

    for index = 0, 7 do
        if not IsVehicleWindowIntact(vehicle, index) then windows[#windows + 1] = index end
    end

    for index = 0, 5 do
        if DoesVehicleHaveDoor(vehicle, index) and IsVehicleDoorDamaged(vehicle, index) then doors[#doors + 1] = index end
    end

    for _, index in ipairs(TYRES) do
        if IsVehicleTyreBurst(vehicle, index, false) then
            tyres[tostring(index)] = IsVehicleTyreBurst(vehicle, index, true) and 2 or 1
        end
    end

    return {
        bodyHealth = math.floor(GetVehicleBodyHealth(vehicle) * 10 + 0.5) / 10,
        engineHealth = math.floor(GetVehicleEngineHealth(vehicle) * 10 + 0.5) / 10,
        tankHealth = math.floor(GetVehiclePetrolTankHealth(vehicle) * 10 + 0.5) / 10,
        dirtLevel = math.floor(GetVehicleDirtLevel(vehicle) * 10 + 0.5) / 10,
        oilLevel = math.floor(GetVehicleOilLevel(vehicle) * 10 + 0.5) / 10,
        windows = windows,
        doors = doors,
        tyres = tyres,
    }
end

local function applyCondition(vehicle, props)
    if tonumber(props.bodyHealth) then SetVehicleBodyHealth(vehicle, props.bodyHealth + 0.0) end
    if tonumber(props.engineHealth) then SetVehicleEngineHealth(vehicle, props.engineHealth + 0.0) end
    if tonumber(props.tankHealth) then SetVehiclePetrolTankHealth(vehicle, props.tankHealth + 0.0) end
    if tonumber(props.dirtLevel) then SetVehicleDirtLevel(vehicle, props.dirtLevel + 0.0) end
    if tonumber(props.oilLevel) then SetVehicleOilLevel(vehicle, props.oilLevel + 0.0) end

    if type(props.windows) == 'table' then
        for _, index in pairs(props.windows) do
            if tonumber(index) then SmashVehicleWindow(vehicle, tonumber(index)) end
        end
    end

    if type(props.doors) == 'table' then
        for _, index in pairs(props.doors) do
            if tonumber(index) then SetVehicleDoorBroken(vehicle, tonumber(index), true) end
        end
    end

    if type(props.tyres) == 'table' then
        for index, state in pairs(props.tyres) do
            if tonumber(index) then SetVehicleTyreBurst(vehicle, tonumber(index), tonumber(state) == 2, 1000.0) end
        end
    end
end

local function nativeRead(vehicle)
    local primary, secondary = GetVehicleColours(vehicle)
    local pearl, wheelColor = GetVehicleExtraColours(vehicle)
    local paintType1 = GetVehicleModColor_1(vehicle)
    local paintType2 = GetVehicleModColor_2(vehicle)

    if GetIsVehiclePrimaryColourCustom(vehicle) then primary = rgb(GetVehicleCustomPrimaryColour(vehicle)) end
    if GetIsVehicleSecondaryColourCustom(vehicle) then secondary = rgb(GetVehicleCustomSecondaryColour(vehicle)) end

    local extras = {}
    for index = 0, 20 do
        if DoesExtraExist(vehicle, index) then
            extras[tostring(index)] = IsVehicleExtraTurnedOn(vehicle, index) and 0 or 1
        end
    end

    local livery = GetVehicleMod(vehicle, 48)
    if livery == -1 then livery = GetVehicleLivery(vehicle) end

    local props = {
        model = GetEntityModel(vehicle),
        plate = GetVehicleNumberPlateText(vehicle),
        plateIndex = GetVehicleNumberPlateTextIndex(vehicle),
        fuelLevel = math.floor(GetVehicleFuelLevel(vehicle) * 10 + 0.5) / 10,
        paintType1 = paintType1,
        paintType2 = paintType2,
        color1 = primary,
        color2 = secondary,
        pearlescentColor = pearl,
        wheelColor = wheelColor,
        interiorColor = GetVehicleInteriorColor(vehicle),
        dashboardColor = GetVehicleDashboardColor(vehicle),
        wheels = GetVehicleWheelType(vehicle),
        wheelWidth = GetVehicleWheelWidth(vehicle),
        wheelSize = GetVehicleWheelSize(vehicle),
        windowTint = GetVehicleWindowTint(vehicle),
        xenonColor = GetVehicleXenonLightsColor(vehicle),
        neonEnabled = {
            IsVehicleNeonLightEnabled(vehicle, 0),
            IsVehicleNeonLightEnabled(vehicle, 1),
            IsVehicleNeonLightEnabled(vehicle, 2),
            IsVehicleNeonLightEnabled(vehicle, 3),
        },
        neonColor = rgb(GetVehicleNeonLightsColour(vehicle)),
        tyreSmokeColor = rgb(GetVehicleTyreSmokeColor(vehicle)),
        extras = extras,
        modLivery = livery,
        modRoofLivery = GetVehicleRoofLivery(vehicle),
        modCustomTiresF = GetVehicleModVariation(vehicle, 23),
        modCustomTiresR = GetVehicleModVariation(vehicle, 24),
        bulletProofTyres = not GetVehicleTyresCanBurst(vehicle),
        driftTyres = GetDriftTyresEnabled and GetDriftTyresEnabled(vehicle) or nil,
    }

    for index, key in pairs(MODS) do
        if index ~= 48 then props[key] = GetVehicleMod(vehicle, index) end
    end

    for index, key in pairs(TOGGLES) do
        props[key] = IsToggleModOn(vehicle, index)
    end

    for key, value in pairs(condition(vehicle)) do
        props[key] = value
    end

    return props
end

local function nativeWrite(vehicle, props)
    for alias, key in pairs(ALIASES) do
        if props[key] == nil and props[alias] ~= nil then props[key] = props[alias] end
    end

    SetVehicleModKit(vehicle, 0)

    if props.plate then SetVehicleNumberPlateText(vehicle, tostring(props.plate)) end
    if tonumber(props.plateIndex) then SetVehicleNumberPlateTextIndex(vehicle, tonumber(props.plateIndex)) end
    if tonumber(props.fuelLevel) then SetVehicleFuelLevel(vehicle, props.fuelLevel + 0.0) end
    if tonumber(props.wheels) then SetVehicleWheelType(vehicle, tonumber(props.wheels)) end
    if tonumber(props.windowTint) then SetVehicleWindowTint(vehicle, tonumber(props.windowTint)) end

    local primary, secondary = GetVehicleColours(vehicle)
    local pearl, wheelColor = GetVehicleExtraColours(vehicle)

    if tonumber(props.paintType1) then SetVehicleModColor_1(vehicle, tonumber(props.paintType1), 0, 0) end
    if tonumber(props.paintType2) then SetVehicleModColor_2(vehicle, tonumber(props.paintType2), 0) end

    if type(props.color1) == 'table' then
        ClearVehicleCustomPrimaryColour(vehicle)
        SetVehicleCustomPrimaryColour(vehicle, colour(props.color1))
    elseif tonumber(props.color1) then
        ClearVehicleCustomPrimaryColour(vehicle)
        primary = tonumber(props.color1)
    end

    if type(props.color2) == 'table' then
        ClearVehicleCustomSecondaryColour(vehicle)
        SetVehicleCustomSecondaryColour(vehicle, colour(props.color2))
    elseif tonumber(props.color2) then
        ClearVehicleCustomSecondaryColour(vehicle)
        secondary = tonumber(props.color2)
    end

    if type(props.color1) ~= 'table' or type(props.color2) ~= 'table' then
        SetVehicleColours(vehicle, primary, secondary)
    end

    SetVehicleExtraColours(vehicle, tonumber(props.pearlescentColor) or pearl, tonumber(props.wheelColor) or wheelColor)
    if tonumber(props.interiorColor) then SetVehicleInteriorColor(vehicle, tonumber(props.interiorColor)) end
    if tonumber(props.dashboardColor) then SetVehicleDashboardColor(vehicle, tonumber(props.dashboardColor)) end

    for index, key in pairs(MODS) do
        local value = tonumber(props[key])
        if value and index ~= 48 then
            local custom = (index == 23 and flag(props.modCustomTiresF)) or (index == 24 and flag(props.modCustomTiresR))
            SetVehicleMod(vehicle, index, value, custom == true)
        end
    end

    for index, key in pairs(TOGGLES) do
        if props[key] ~= nil then ToggleVehicleMod(vehicle, index, flag(props[key])) end
    end

    if tonumber(props.xenonColor) then SetVehicleXenonLightsColor(vehicle, tonumber(props.xenonColor)) end

    if tonumber(props.modLivery) then
        SetVehicleMod(vehicle, 48, tonumber(props.modLivery), false)
        SetVehicleLivery(vehicle, tonumber(props.modLivery))
    end
    if tonumber(props.modRoofLivery) then SetVehicleRoofLivery(vehicle, tonumber(props.modRoofLivery)) end

    if type(props.extras) == 'table' then
        for index, state in pairs(props.extras) do
            index = tonumber(index)
            if index and DoesExtraExist(vehicle, index) then
                local on = state == true or tonumber(state) == 0
                SetVehicleExtra(vehicle, index, not on)
            end
        end
    end

    if type(props.neonEnabled) == 'table' then
        for index = 1, 4 do
            SetVehicleNeonLightEnabled(vehicle, index - 1, flag(props.neonEnabled[index]))
        end
    end
    if colour(props.neonColor) then SetVehicleNeonLightsColour(vehicle, colour(props.neonColor)) end
    if colour(props.tyreSmokeColor) then SetVehicleTyreSmokeColor(vehicle, colour(props.tyreSmokeColor)) end

    if tonumber(props.wheelWidth) then SetVehicleWheelWidth(vehicle, props.wheelWidth + 0.0) end
    if tonumber(props.wheelSize) then SetVehicleWheelSize(vehicle, props.wheelSize + 0.0) end
    if props.bulletProofTyres ~= nil then SetVehicleTyresCanBurst(vehicle, not flag(props.bulletProofTyres)) end
    if props.driftTyres ~= nil and SetDriftTyresEnabled then SetDriftTyresEnabled(vehicle, flag(props.driftTyres)) end

    applyCondition(vehicle, props)
end

local SYSTEMS = {
    {
        id = 'qb-core',
        resources = { 'qb-core' },
        read = function()
            local QBCore = exports['qb-core']:GetCoreObject()
            return QBCore.Functions.GetVehicleProperties
        end,
        write = function()
            local QBCore = exports['qb-core']:GetCoreObject()
            return QBCore.Functions.SetVehicleProperties
        end,
    },
    {
        id = 'es_extended',
        resources = { 'es_extended' },
        read = function()
            local ESX = exports.es_extended:getSharedObject()
            return ESX.Game.GetVehicleProperties
        end,
        write = function()
            local ESX = exports.es_extended:getSharedObject()
            return ESX.Game.SetVehicleProperties
        end,
    },
    { id = 'native', fallback = true },
}

function Parts.properties(frameworkId)
    local configured = BridgeConfig.Systems.VehicleProps or 'auto'
    if Kit.key(configured) == 'auto' and frameworkId ~= 'qb' and frameworkId ~= 'esx' then configured = 'native' end
    local system = Pick.service('vehicle properties', configured, SYSTEMS)

    local function real(vehicle)
        return type(vehicle) == 'number' and vehicle ~= 0 and DoesEntityExist(vehicle)
    end

    local function framework(kind)
        local entry = system.entry
        if not entry or entry.fallback then return nil end
        local fn = Kit.safe(entry[kind], nil)
        if Kit.callable(fn) then return fn end
        return nil
    end

    local api = {}

    function api.system()
        return system.id
    end

    function api.read(vehicle)
        if not real(vehicle) then return nil end

        local reader = framework('read')
        local props = reader and Kit.safe(reader, nil, vehicle)
        if type(props) ~= 'table' then
            local ok, result = pcall(nativeRead, vehicle)
            if not ok then
                Log.trace(('vehicle properties read failed: %s'):format(tostring(result)))
                return nil
            end
            props = result
        end

        local ok, state = pcall(condition, vehicle)
        if ok then
            for key, value in pairs(state) do
                if props[key] == nil then props[key] = value end
            end
        end

        props.model = props.model or GetEntityModel(vehicle)
        props.plate = Kit.plate(props.plate) or Kit.plate(GetVehicleNumberPlateText(vehicle))
        return props
    end

    function api.write(vehicle, props)
        props = Kit.decode(props, nil)
        if not real(vehicle) or type(props) ~= 'table' then return false end

        local writer = framework('write')
        local done = false
        if writer then
            done = pcall(writer, vehicle, props)
        end

        if not done then
            local ok, err = pcall(nativeWrite, vehicle, props)
            if not ok then
                Log.trace(('vehicle properties write failed: %s'):format(tostring(err)))
                return false
            end
            return true
        end

        pcall(applyCondition, vehicle, props)
        return true
    end

    return api
end
