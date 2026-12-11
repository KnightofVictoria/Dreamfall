Pick = {}

local FRAMEWORKS = {
    { id = 'qbx', resource = 'qbx_core' },
    { id = 'qb', resource = 'qb-core' },
    { id = 'esx', resource = 'es_extended' },
}

local FRAMEWORK_NAMES = {
    qb = 'qb',
    qbcore = 'qb',
    qbx = 'qbx',
    qbox = 'qbx',
    qbxcore = 'qbx',
    esx = 'esx',
    esextended = 'esx',
    standalone = 'standalone',
    none = 'standalone',
}

local function running(entry)
    for _, name in ipairs(entry.resources or {}) do
        if Kit.present(name) then return name end
    end
    return nil
end

local function matches(entry, wanted)
    if Kit.key(entry.id) == wanted then return true end
    for _, name in ipairs(entry.resources or {}) do
        if Kit.key(name) == wanted then return true end
    end
    return false
end

function Pick.framework()
    local configured = BridgeConfig.Framework or 'auto'
    local key = Kit.key(configured)
    local wanted = FRAMEWORK_NAMES[key]

    if key ~= 'auto' and key ~= '' and not wanted then
        Log.warn(('framework "%s" in config.lua is not supported, detecting it instead'):format(tostring(configured)))
    end

    if wanted == 'standalone' then
        Log.info('framework: standalone (set in config.lua)')
        return 'standalone'
    end

    local deadline = GetGameTimer() + 15000

    while true do
        local found, busy = nil, false

        for _, entry in ipairs(FRAMEWORKS) do
            if not wanted or wanted == entry.id then
                local state = GetResourceState(entry.resource)
                if state == 'starting' then
                    busy = true
                elseif state == 'started' and not found then
                    found = entry.id
                end
            end
        end

        if found and not busy then
            Log.ok(('framework: %s'):format(found))
            return found
        end

        if GetGameTimer() > deadline then
            Log.warn('no supported framework is running, carrying on in standalone mode')
            return 'standalone'
        end

        Wait(busy and 50 or 250)
    end
end

function Pick.choose(kind, configured, catalog)
    local wanted = Kit.key(configured or 'auto')

    if wanted ~= 'auto' and wanted ~= '' then
        for _, entry in ipairs(catalog) do
            if matches(entry, wanted) then
                if entry.fallback then
                    Log.ok(('%s: %s (set in config.lua)'):format(kind, entry.id))
                    return entry, nil
                end

                local resource = running(entry)
                if resource then
                    Log.ok(('%s: %s (set in config.lua)'):format(kind, entry.id))
                    return entry, resource
                end
            end
        end

        Log.warn(('%s "%s" from config.lua is not running, looking for another one'):format(kind, tostring(configured)))
    end

    for _, entry in ipairs(catalog) do
        if not entry.fallback then
            local resource = running(entry)
            if resource then
                Log.ok(('%s: %s'):format(kind, entry.id))
                return entry, resource
            end
        end
    end

    for _, entry in ipairs(catalog) do
        if entry.fallback then
            Log.trace(('%s: nothing installed, using %s'):format(kind, entry.id))
            return entry, nil
        end
    end

    return nil, nil
end

function Pick.service(kind, configured, catalog)
    local service = { id = 'none' }

    local function refresh()
        service.entry, service.resource = Pick.choose(kind, configured, catalog)
        service.id = service.entry and service.entry.id or 'none'
        if service.onChange then service.onChange() end
    end

    refresh()

    AddEventHandler('onResourceStart', function(resource)
        if service.entry and not service.entry.fallback then return end

        for _, entry in ipairs(catalog) do
            if not entry.fallback then
                for _, name in ipairs(entry.resources or {}) do
                    if name == resource then
                        SetTimeout(1000, refresh)
                        return
                    end
                end
            end
        end
    end)

    return service
end
