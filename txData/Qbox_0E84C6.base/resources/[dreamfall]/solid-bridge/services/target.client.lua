Parts = Parts or {}

local CATALOG = {
    {
        id = 'ox_target',
        resources = { 'ox_target' },
        style = 'ox',
        calls = {
            entity = 'addLocalEntity',
            clearEntity = 'removeLocalEntity',
            model = 'addModel',
            clearModel = 'removeModel',
            box = 'addBoxZone',
            sphere = 'addSphereZone',
            clearZone = 'removeZone',
        },
    },
    {
        id = 'sleepless_interact',
        resources = { 'sleepless_interact' },
        style = 'ox',
        calls = {
            entity = 'addLocalEntity',
            clearEntity = 'removeLocalEntity',
            model = 'addModel',
            clearModel = 'removeModel',
            box = 'addCoords',
            sphere = 'addSphereZone',
            clearZone = 'removeZone',
            clearCoords = 'removeCoords',
        },
    },
    {
        id = 'qb-target',
        resources = { 'qb-target' },
        style = 'qb',
        calls = {
            entity = 'AddTargetEntity',
            clearEntity = 'RemoveTargetEntity',
            model = 'AddTargetModel',
            clearModel = 'RemoveTargetModel',
            box = 'AddBoxZone',
            sphere = 'AddCircleZone',
            clearZone = 'RemoveZone',
        },
    },
    { id = 'none', fallback = true, calls = {} },
}

local function throttle(check)
    local memory, size = {}, 0
    return function(...)
        local key = (...) or 'any'
        local now = GetGameTimer()
        local seen = memory[key]
        if seen and now - seen.at < 500 then return seen.verdict end

        local ok, result = pcall(check, ...)
        local verdict = ok and result and true or false

        if not seen then
            size = size + 1
            if size > 256 then
                memory, size = {}, 1
            end
        end

        memory[key] = { at = now, verdict = verdict }
        return verdict
    end
end

local function shape(style, options)
    local shaped, reach = {}, 0.0
    if type(options) ~= 'table' then return shaped, 2.0 end
    if options.label or options.name then options = { options } end

    for _, option in ipairs(Kit.sequence(options)) do
        if type(option) == 'table' then
            local copy = {}
            for key, value in pairs(option) do
                copy[key] = value
            end

            local action = copy.onSelect or copy.action
            if action then
                local run = function(target)
                    if type(target) == 'table' then return action(target.entity) end
                    return action(target)
                end

                if style == 'ox' then
                    copy.onSelect, copy.action = run, nil
                else
                    copy.action, copy.onSelect = run, nil
                end
            end

            if style == 'ox' then
                if copy.serverEvent then
                    copy.event = nil
                elseif copy.event and copy.type == 'server' and not action then
                    copy.serverEvent, copy.event, copy.type = copy.event, nil, nil
                end
                copy.groups = copy.groups or copy.job
                copy.items = copy.items or copy.item
            else
                if copy.serverEvent then
                    copy.type, copy.event, copy.serverEvent = 'server', copy.serverEvent, nil
                elseif copy.event and not copy.type then
                    copy.type = 'client'
                end
                copy.job = copy.job or copy.groups
                copy.item = copy.item or copy.items
            end

            if copy.canInteract then
                copy.canInteract = throttle(copy.canInteract)
            end

            reach = math.max(reach, tonumber(copy.distance) or 0.0)
            shaped[#shaped + 1] = copy
        end
    end

    return shaped, reach > 0 and reach or 2.0
end

function Parts.target()
    local service = Pick.service('target', BridgeConfig.Systems.Target, CATALOG)
    local owned = {}
    local zones = {}

    local function owner()
        return GetInvokingResource() or GetCurrentResourceName()
    end

    local function remember(kind, value)
        local name = owner()
        owned[name] = owned[name] or { entities = {}, models = {} }
        table.insert(owned[name][kind], value)
    end

    local function use(call, ...)
        local entry = service.entry
        local method = entry and entry.calls[call]
        if not method or not service.resource then return false end
        return Kit.invoke(service.resource, method, ...)
    end

    local function register(call, subject, options, bucket)
        local entry = service.entry
        if not entry or entry.fallback then return false end

        local shaped, reach = shape(entry.style, options)
        if #shaped == 0 then return false end

        local ok
        if entry.style == 'qb' then
            ok = use(call, subject, { options = shaped, distance = reach })
        else
            ok = use(call, subject, shaped)
        end

        if ok then remember(bucket, subject) end
        return ok == true
    end

    local api = {}

    function api.system()
        return service.id
    end

    function api.entity(entities, options)
        return register('entity', entities, options, 'entities')
    end

    function api.clearEntity(entities, labels)
        local ok = use('clearEntity', entities, labels)
        return ok == true
    end

    function api.model(models, options)
        return register('model', models, options, 'models')
    end

    function api.clearModel(models, labels)
        local ok = use('clearModel', models, labels)
        return ok == true
    end

    function api.box(name, coords, size, heading, options, debug)
        local entry = service.entry
        if not entry or entry.fallback or not coords then return false end

        local shaped, reach = shape(entry.style, options)
        if #shaped == 0 then return false end

        size = size or vector3(2.0, 2.0, 2.0)
        local ok, handle
        local kind = 'zone'

        if entry.id == 'ox_target' then
            ok, handle = use('box', {
                coords = coords,
                size = size,
                rotation = heading or 0.0,
                debug = debug == true,
                options = shaped,
            })
        elseif entry.id == 'sleepless_interact' then
            kind = 'coords'
            ok, handle = use('box', { coords = coords, options = shaped })
        else
            ok = use('box', name, coords, size.x, size.y, {
                name = name,
                heading = heading or 0.0,
                debugPoly = debug == true,
                minZ = coords.z - size.z / 2,
                maxZ = coords.z + size.z / 2,
            }, { options = shaped, distance = reach })
            handle = name
        end

        if not ok or handle == nil then return false end
        zones[#zones + 1] = { name = name, handle = handle, kind = kind, owner = owner() }
        return handle
    end

    function api.sphere(name, coords, radius, options, debug)
        local entry = service.entry
        if not entry or entry.fallback or not coords then return false end

        local shaped, reach = shape(entry.style, options)
        if #shaped == 0 then return false end

        radius = tonumber(radius) or 2.0
        local ok, handle

        if entry.id == 'ox_target' then
            ok, handle = use('sphere', { coords = coords, radius = radius, debug = debug == true, options = shaped })
        elseif entry.id == 'sleepless_interact' then
            ok, handle = use('sphere', { coords = coords, radius = radius, name = name, debug = debug == true, options = shaped })
        else
            ok = use('sphere', name, coords, radius, { name = name, debugPoly = debug == true }, { options = shaped, distance = reach })
            handle = name
        end

        if not ok or handle == nil then return false end
        zones[#zones + 1] = { name = name, handle = handle, kind = 'zone', owner = owner() }
        return handle
    end

    local function drop(zone)
        local entry = service.entry
        if not entry or entry.fallback then return false end

        local ok
        if entry.id == 'sleepless_interact' and zone.kind == 'coords' then
            ok = use('clearCoords', zone.handle)
        elseif entry.style == 'qb' then
            ok = use('clearZone', zone.name)
        else
            ok = use('clearZone', zone.handle)
        end
        return ok == true
    end

    function api.clearZone(name)
        for index = #zones, 1, -1 do
            local zone = zones[index]
            if zone.name == name or zone.handle == name then
                table.remove(zones, index)
                return drop(zone)
            end
        end
        return false
    end

    AddEventHandler('onResourceStop', function(resource)
        local everything = resource == GetCurrentResourceName()

        for index = #zones, 1, -1 do
            local zone = zones[index]
            if everything or zone.owner == resource then
                drop(zone)
                table.remove(zones, index)
            end
        end

        for name, list in pairs(owned) do
            if everything or name == resource then
                for _, entities in ipairs(list.entities) do
                    api.clearEntity(entities)
                end
                for _, models in ipairs(list.models) do
                    api.clearModel(models)
                end
                owned[name] = nil
            end
        end
    end)

    return api
end
