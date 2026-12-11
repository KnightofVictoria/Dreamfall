Parts = Parts or {}

local PLACEHOLDER = 'data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSI2NCIgaGVpZ2h0PSI2NCIgdmlld0JveD0iMCAwIDY0IDY0Ij48cmVjdCB3aWR0aD0iNjQiIGhlaWdodD0iNjQiIHJ4PSIxMiIgZmlsbD0iIzE0MTcxYyIvPjxwYXRoIGQ9Ik0yMCAyNS41IDMyIDE5bDEyIDYuNXYxM0wzMiA0NWwtMTItNi41eiIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjNWI2NTczIiBzdHJva2Utd2lkdGg9IjMiIHN0cm9rZS1saW5lam9pbj0icm91bmQiLz48cGF0aCBkPSJNMjAgMjUuNSAzMiAzMmwxMi02LjVNMzIgMzJ2MTMiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzViNjU3MyIgc3Ryb2tlLXdpZHRoPSIzIiBzdHJva2UtbGluZWpvaW49InJvdW5kIi8+PC9zdmc+'

local function withExtension(file)
    if file:find('%.%w+$') then return file end
    return file .. '.png'
end

local function reshapeQs(list)
    if type(list) ~= 'table' then return nil end
    local items = {}
    for _, entry in pairs(list) do
        if type(entry) == 'table' then
            items[#items + 1] = {
                name = entry.name,
                label = entry.label,
                count = entry.amount or entry.count,
                slot = entry.slot,
                metadata = entry.info or entry.metadata or {},
                weight = entry.weight,
            }
        end
    end
    return items
end

function Parts.inventory(core)
    local catalog = {
        {
            id = 'ox_inventory',
            resources = { 'ox_inventory' },
            list = { 'Items' },
            carried = { 'GetPlayerItems' },
            roots = { 'web/images/' },
            declared = function(name)
                local data = Kit.call('ox_inventory', 'Items', name)
                return type(data) == 'table' and data.client and data.client.image or nil
            end,
        },
        {
            id = 'qb-inventory',
            resources = { 'qb-inventory' },
            list = {},
            carried = {},
            roots = { 'html/images/' },
            declared = function(name)
                local data = Kit.safe(core.catalog, {})[name]
                return type(data) == 'table' and data.image or nil
            end,
        },
        {
            id = 'qs-inventory',
            resources = { 'qs-inventory' },
            list = { 'GetItemList' },
            carried = { 'getUserInventory' },
            roots = { 'html/images/' },
            reshape = reshapeQs,
        },
        {
            id = 'ps-inventory',
            resources = { 'ps-inventory' },
            list = { 'GetItems' },
            carried = { 'GetPlayerInventory' },
            roots = { 'html/images/', 'images/' },
        },
        {
            id = 'codem-inventory',
            resources = { 'codem-inventory' },
            list = { 'GetItems' },
            carried = { 'GetPlayerInventory' },
            roots = { 'images/', 'html/images/' },
        },
        {
            id = 'core_inventory',
            resources = { 'core_inventory' },
            list = { 'GetItems', 'getItemsList' },
            carried = { 'GetPlayerInventory', 'getInventory' },
            roots = { 'images/', 'html/images/' },
        },
        {
            id = 'origen_inventory',
            resources = { 'origen_inventory' },
            list = { 'Items', 'GetItems' },
            carried = { 'GetPlayerInventory', 'GetInventory' },
            roots = { 'images/', 'html/images/' },
        },
        {
            id = 'tgiann-inventory',
            resources = { 'tgiann-inventory' },
            list = { 'GetItemList', 'GetItems' },
            carried = { 'GetPlayerInventory', 'GetPlayerItems' },
            roots = { 'images/', 'html/images/' },
        },
        {
            id = 'jpr-inventory',
            resources = { 'jpr-inventory' },
            list = { 'GetItems' },
            carried = { 'GetPlayerInventory' },
            roots = { 'images/', 'html/images/' },
        },
        {
            id = 'one_inventory',
            resources = { 'one_inventory' },
            list = { 'GetAllItemDefinitions' },
            carried = { 'GetInventoryItems' },
            roots = { 'web/images/' },
        },
        { id = 'framework', fallback = true, list = {}, carried = {}, roots = {} },
    }

    local service = Pick.service('inventory', BridgeConfig.Systems.Inventory, catalog)
    local pictures = {}

    service.onChange = function()
        pictures = {}
    end

    local api = {}

    function api.system()
        return service.id
    end

    function api.list()
        local entry = service.entry
        if entry and not entry.fallback and service.resource then
            local found = Kit.first(service.resource, entry.list)
            if type(found) == 'table' then return found end
        end
        return Kit.safe(core.catalog, {})
    end

    function api.carried()
        local entry = service.entry
        if entry and not entry.fallback and service.resource then
            local found = Kit.first(service.resource, entry.carried)
            if entry.reshape then found = entry.reshape(found) end
            if type(found) == 'table' then return found end
        end
        return Kit.safe(core.carried, {})
    end

    function api.image(name)
        if type(name) ~= 'string' or name == '' then return PLACEHOLDER end

        local cached = pictures[name]
        if cached then return cached end

        local entry, resource = service.entry, service.resource
        local path = PLACEHOLDER

        if entry and not entry.fallback and resource then
            local files = {}
            local declared = entry.declared and Kit.safe(entry.declared, nil, name)
            if type(declared) == 'string' and declared ~= '' then files[#files + 1] = declared end
            files[#files + 1] = Kit.bare(name)

            for _, file in ipairs(files) do
                if file:find('^nui://') or file:find('^https?://') then
                    path = file
                    break
                end

                local found
                for _, root in ipairs(entry.roots) do
                    local candidate = root .. withExtension(file)
                    if LoadResourceFile(resource, candidate) then
                        found = ('nui://%s/%s'):format(resource, candidate)
                        break
                    end
                end

                if found then
                    path = found
                    break
                end
            end
        end

        pictures[name] = path
        return path
    end

    return api
end
