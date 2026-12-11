local frameworkId = Pick.framework()
local core = Parts.framework(frameworkId)
local inventory = Parts.inventory(core)
local society = Parts.society()
local housing = Parts.housing(frameworkId, core)
local characters = Parts.characters(frameworkId, housing)
local vehicles = Parts.vehicles(frameworkId)

local function playerId(value)
    value = tonumber(value)
    if not value or value <= 0 then return nil end
    return math.floor(value)
end

local function isStaff(src, permission)
    src = playerId(src)
    if not src then return false end

    if type(permission) == 'string' and permission ~= '' and IsPlayerAceAllowed(src, permission) then
        return true
    end

    if core.staff then
        for _, group in ipairs(BridgeConfig.Staff.Groups or {}) do
            if Kit.safe(core.staff, false, src, group) == true then return true end
        end
    end

    for _, ace in ipairs(BridgeConfig.Staff.Aces or {}) do
        if IsPlayerAceAllowed(src, ace) then return true end
    end

    return false
end

local function coords(src)
    src = playerId(src)
    local ped = src and GetPlayerPed(src) or 0
    if not ped or ped == 0 then return vector3(0.0, 0.0, 0.0) end
    return GetEntityCoords(ped)
end

local function moneyChange(action, account)
    return function(src, amount, reason)
        src, amount = playerId(src), Kit.amount(amount)
        if not src or not amount then return false end
        return Kit.safe(core[action], false, src, account, amount, reason) == true
    end
end

local function moneyRead(account)
    return function(src)
        return tonumber(Kit.safe(core.balance, 0, playerId(src), account)) or 0
    end
end

SOLID = {
    framework = function()
        return frameworkId
    end,

    player = {
        identifier = function(src)
            return Kit.safe(core.identifier, nil, playerId(src))
        end,
        name = function(src)
            return Kit.safe(core.name, '', playerId(src))
        end,
        job = function(src)
            return Kit.safe(core.job, nil, playerId(src))
        end,
        jobInfo = function(src)
            return Kit.safe(core.jobInfo, {}, playerId(src))
        end,
        gang = function(src)
            return Kit.safe(core.gang, nil, playerId(src))
        end,
        onDuty = function(src)
            return Kit.safe(core.onDuty, false, playerId(src)) == true
        end,
        dead = function(src)
            return Kit.safe(core.dead, false, playerId(src)) == true
        end,
        meta = function(src, key)
            return Kit.safe(core.meta, nil, playerId(src), key)
        end,
        setMeta = function(src, key, value)
            src = playerId(src)
            if not src or type(key) ~= 'string' or key == '' then return false end
            return Kit.safe(core.setMeta, false, src, key, value) == true
        end,
        coords = coords,
        isStaff = isStaff,
    },

    money = {
        cash = moneyRead('cash'),
        bank = moneyRead('bank'),
        addCash = moneyChange('give', 'cash'),
        takeCash = moneyChange('take', 'cash'),
        addBank = moneyChange('give', 'bank'),
        takeBank = moneyChange('take', 'bank'),
    },

    society = {
        balance = society.balance,
        deposit = society.deposit,
        withdraw = society.withdraw,
        system = society.system,
    },

    items = {
        add = inventory.add,
        remove = inventory.remove,
        count = inventory.count,
        has = inventory.has,
        canCarry = inventory.canCarry,
        info = inventory.info,
        weapons = inventory.weapons,
        system = inventory.system,
    },

    characters = {
        list = characters.list,
        owns = characters.owns,
        find = characters.find,
        login = characters.login,
        create = characters.create,
        delete = characters.delete,
        forceDelete = characters.forceDelete,
        logout = characters.logout,
        skin = characters.skin,
        active = characters.active,
        position = characters.position,
        prepare = characters.prepare,
        system = characters.system,
    },

    housing = {
        owned = housing.owned,
        starter = housing.starter,
        system = housing.system,
    },

    vehicles = {
        list = vehicles.list,
        all = vehicles.all,
        count = vehicles.count,
        get = vehicles.get,
        exists = vehicles.exists,
        owner = vehicles.owner,
        add = vehicles.add,
        update = vehicles.update,
        setPlate = vehicles.setPlate,
        remove = vehicles.remove,
        system = vehicles.system,
    },

    notify = function(target, message, kind, duration)
        target = tonumber(target)
        if not target then return false end
        TriggerClientEvent('solid-bridge:notify', target, message, kind, duration)
        return true
    end,
}

exports('api', function()
    return SOLID
end)

Log.ok(('server ready | framework %s | inventory %s | society accounts %s | characters %s | housing %s'):format(
    frameworkId,
    inventory.system(),
    society.system(),
    characters.system(),
    housing.system()
))

CreateThread(function()
    Log.trace(('owned vehicles: %s'):format(vehicles.system()))
end)
