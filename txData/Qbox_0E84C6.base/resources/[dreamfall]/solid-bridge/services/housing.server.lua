Parts = Parts or {}

local function sandbox(resource, file)
    local raw = LoadResourceFile(resource, file)
    if not raw then return nil end
    local env = setmetatable({}, { __index = _G })
    local chunk = load(raw, ('@@%s/%s'):format(resource, file), 't', env)
    if not chunk or not pcall(chunk) then return nil end
    return env
end

local function flag(value)
    return value == true or tonumber(value) == 1
end

function Parts.housing(frameworkId, core)
    local qb = frameworkId == 'qb'
    local apartmentsCache

    local function apartments()
        if not qb or not Kit.running('qb-apartments') then return nil end
        if apartmentsCache == nil then
            local env = sandbox('qb-apartments', 'config.lua')
            apartmentsCache = env and type(env.Apartments) == 'table' and env.Apartments or false
        end
        return apartmentsCache or nil
    end

    AddEventHandler('onResourceStart', function(resource)
        if resource == 'qb-apartments' then apartmentsCache = nil end
    end)

    local api = {}

    function api.system()
        local found = {}
        if qb and Kit.running('qb-apartments') then found[#found + 1] = 'qb-apartments' end
        if qb and Kit.running('qb-houses') then found[#found + 1] = 'qb-houses' end
        return #found > 0 and table.concat(found, '+') or 'none'
    end

    function api.owned(src)
        local list = {}
        src = tonumber(src)
        if not qb or not src then return list end

        local citizen = Kit.safe(core.identifier, nil, src)
        if not citizen then return list end

        if Kit.running('qb-houses') then
            local rows = Db.query('SELECT ph.house AS house, hl.label AS label, hl.coords AS coords FROM player_houses ph LEFT JOIN houselocations hl ON hl.name = ph.house WHERE ph.citizenid = ?', { citizen })
            for _, row in ipairs(rows) do
                local coords = Kit.decode(row.coords, {})
                local point = Kit.point(coords.enter)
                if point then
                    list[#list + 1] = {
                        kind = 'house',
                        id = row.house,
                        label = row.label or row.house,
                        coords = point,
                    }
                end
            end
        end

        local config = apartments()
        if config then
            local rows = Db.query('SELECT name, type, label FROM apartments WHERE citizenid = ?', { citizen })
            for _, row in ipairs(rows) do
                local location = type(config.Locations) == 'table' and config.Locations[row.type]
                local point = location and location.coords and Kit.point(location.coords.enter)
                if point then
                    list[#list + 1] = {
                        kind = 'apartment',
                        id = row.name,
                        type = row.type,
                        label = row.label or location.label or row.type,
                        coords = point,
                    }
                end
            end
        end

        return list
    end

    function api.starter(src)
        local config = apartments()
        if not config or config.Starting ~= true then return {} end

        src = tonumber(src)
        local citizen = src and Kit.safe(core.identifier, nil, src)
        if citizen and Db.scalar('SELECT name FROM apartments WHERE citizenid = ? LIMIT 1', { citizen }) then
            return {}
        end

        local list = {}
        for key, location in pairs(type(config.Locations) == 'table' and config.Locations or {}) do
            local point = location.coords and Kit.point(location.coords.enter)
            if point then
                list[#list + 1] = {
                    kind = 'starter',
                    id = key,
                    label = location.label or key,
                    coords = point,
                }
            end
        end
        table.sort(list, function(a, b)
            return tostring(a.label) < tostring(b.label)
        end)
        return list
    end

    function api.prepare(src)
        src = tonumber(src)
        if not qb or not src or not Kit.running('qb-houses') then return false end

        local houses, garages = {}, {}
        for _, row in ipairs(Db.query('SELECT * FROM houselocations')) do
            local garage = Kit.decode(row.garage, {})
            houses[row.name] = {
                coords = Kit.decode(row.coords, {}),
                owned = flag(row.owned),
                price = row.price,
                locked = true,
                adress = row.label,
                tier = row.tier,
                garage = garage,
                decorations = {},
            }
            garages[row.name] = {
                label = row.label,
                takeVehicle = garage,
            }
        end

        TriggerClientEvent('qb-garages:client:houseGarageConfig', src, garages)
        TriggerClientEvent('qb-houses:client:setHouseConfig', src, houses)
        return true
    end

    return api
end
