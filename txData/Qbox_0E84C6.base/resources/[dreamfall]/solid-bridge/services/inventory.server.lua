Parts = Parts or {}

local function modern(resource)
    local value = GetResourceMetadata(resource, 'version', 0)
    local major = value and tonumber(tostring(value):match('^(%d+)'))
    return major ~= nil and major >= 2
end

local function family(resource, root, overrides)
    local entry = {
        id = resource,
        resources = { resource },
        root = root,
        add = function(inv, src, item, count, slot, meta)
            return inv:AddItem(src, item, count, slot, meta)
        end,
        remove = function(inv, src, item, count, slot, meta)
            return inv:RemoveItem(src, item, count, slot, meta)
        end,
        has = function(inv, src, item, count)
            return inv:HasItem(src, item, count)
        end,
        count = function(inv, src, item, meta)
            return inv:GetItemCount(src, item, meta)
        end,
        canCarry = function(inv, src, item, count)
            return inv:CanCarryItem(src, item, count)
        end,
        info = function(inv, item)
            return inv:GetItemInfo(item)
        end,
    }

    for key, value in pairs(overrides or {}) do
        entry[key] = value
    end

    return entry
end

local function withExtension(file)
    if file:find('%.%w+$') then return file end
    return file .. '.png'
end

function Parts.inventory(core)
    local function catalogEntry(item)
        return Kit.safe(core.catalog, {})[item]
    end

    local catalog = {
        {
            id = 'ox_inventory',
            resources = { 'ox_inventory' },
            root = 'web/images/',
            add = function(inv, src, item, count, slot, meta)
                if not inv:CanCarryItem(src, item, count, meta) then return false end
                return inv:AddItem(src, item, count, meta, slot)
            end,
            remove = function(inv, src, item, count, slot, meta)
                return inv:RemoveItem(src, item, count, meta, slot)
            end,
            count = function(inv, src, item, meta)
                return inv:GetItemCount(src, item, meta, false)
            end,
            canCarry = function(inv, src, item, count)
                return inv:CanCarryItem(src, item, count)
            end,
            info = function(inv, item)
                local data = inv:Items(item)
                if type(data) ~= 'table' then return nil end
                return {
                    name = data.name or item,
                    label = data.label,
                    weight = data.weight,
                    stack = data.stack,
                    description = data.description,
                    image = data.client and data.client.image or nil,
                }
            end,
        },
        family('qb-inventory', 'html/images/', {
            add = function(inv, src, item, count, slot, meta)
                if modern('qb-inventory') and not inv:CanAddItem(src, item, count) then return false end
                local done = inv:AddItem(src, item, count, slot, meta, 'solid-bridge')
                if done then
                    TriggerClientEvent('qb-inventory:client:ItemBox', src, catalogEntry(item), 'add', count)
                end
                return done
            end,
            remove = function(inv, src, item, count, slot)
                local done = inv:RemoveItem(src, item, count, slot, 'solid-bridge')
                if done then
                    TriggerClientEvent('qb-inventory:client:ItemBox', src, catalogEntry(item), 'remove', count)
                end
                return done
            end,
            count = false,
            canCarry = function(inv, src, item, count)
                if not modern('qb-inventory') then return true end
                return inv:CanAddItem(src, item, count)
            end,
            info = false,
        }),
        family('qs-inventory', 'html/images/', {
            has = false,
            count = function(inv, src, item, meta)
                if meta ~= nil then return nil end
                return inv:GetItemTotalAmount(src, item)
            end,
            info = function(inv, item)
                local list = inv:GetItemList()
                return type(list) == 'table' and list[item] or nil
            end,
        }),
        family('ps-inventory', 'html/images/'),
        family('codem-inventory', 'images/', {
            canCarry = function(inv, src, item, count)
                return inv:CanCarry(src, item, count)
            end,
        }),
        family('core_inventory', 'images/'),
        family('origen_inventory', 'images/'),
        family('tgiann-inventory', 'images/'),
        family('jpr-inventory', 'images/'),
        family('one_inventory', 'web/images/', {
            add = function(inv, src, item, count, slot, meta)
                return inv:AddItem(src, item, count, meta, slot)
            end,
            remove = function(inv, src, item, count, slot, meta)
                return inv:RemoveItem(src, item, count, meta, slot)
            end,
            has = function(inv, src, item, count)
                return inv:HasItem(src, item, count, nil) == true
            end,
            info = function(inv, item)
                return inv:GetItemDefinition(item)
            end,
        }),
        { id = 'framework', fallback = true },
    }

    local service = Pick.service('inventory', BridgeConfig.Systems.Inventory, catalog)

    local function run(op, ...)
        local entry = service.entry
        if not entry or entry.fallback or type(entry[op]) ~= 'function' or not service.resource then
            return 'missing'
        end

        local result = table.pack(pcall(entry[op], exports[service.resource], ...))
        if result[1] then return 'ok', result[2] end

        local message = tostring(result[2])
        Log.trace(('%s %s failed: %s'):format(service.id, op, message))
        if message:find('No such export', 1, true) then return 'missing' end
        return 'failed'
    end

    local function changed(src, action, item, count, slot, meta)
        TriggerClientEvent('solid-bridge:inventoryChanged', src, {
            action = action,
            item = item,
            count = count,
            slot = slot,
            metadata = meta,
        })
    end

    local function picture(file)
        if type(file) ~= 'string' or file == '' then return nil end
        if file:find('^nui://') or file:find('^https?://') then return file end
        local entry = service.entry
        if not entry or entry.fallback or not service.resource then return withExtension(file) end
        return ('nui://%s/%s%s'):format(service.resource, entry.root or 'images/', withExtension(file))
    end

    local function shape(data, item)
        local stack
        if data.stack ~= nil then
            stack = data.stack ~= false
        else
            stack = data.unique ~= true
        end

        return {
            name = data.name or item,
            label = data.label or item,
            weight = tonumber(data.weight) or 0,
            stack = stack,
            description = data.description or '',
            image = picture(data.image or item),
        }
    end

    local api = {}

    function api.system()
        return service.id
    end

    function api.add(src, item, count, slot, meta)
        src, count = tonumber(src), Kit.amount(count)
        if not src or type(item) ~= 'string' or not count then return false end

        local state, result = run('add', src, item, count, slot, meta)
        local done = false
        if state == 'ok' then
            done = result and true or false
        elseif state == 'missing' then
            done = Kit.safe(core.addItem, false, src, item, count, slot, meta) == true
        end

        if done then changed(src, 'add', item, count, slot, meta) end
        return done
    end

    function api.remove(src, item, count, slot, meta)
        src, count = tonumber(src), Kit.amount(count)
        if not src or type(item) ~= 'string' or not count then return false end

        local state, result = run('remove', src, item, count, slot, meta)
        local done = false
        if state == 'ok' then
            done = result and true or false
        elseif state == 'missing' then
            done = Kit.safe(core.removeItem, false, src, item, count, slot) == true
        end

        if done then changed(src, 'remove', item, count, slot, meta) end
        return done
    end

    function api.count(src, item, meta)
        src = tonumber(src)
        if not src or type(item) ~= 'string' then return 0 end

        local state, result = run('count', src, item, meta)
        if state == 'ok' and result ~= nil then return tonumber(result) or 0 end
        return tonumber(Kit.safe(core.itemCount, 0, src, item, meta)) or 0
    end

    function api.has(src, item, amount)
        src, amount = tonumber(src), Kit.amount(amount) or 1
        if not src or type(item) ~= 'string' then return false end

        local state, result = run('has', src, item, amount)
        if state == 'ok' and result == true then return true end
        return api.count(src, item) >= amount
    end

    function api.canCarry(src, item, count)
        src, count = tonumber(src), Kit.amount(count) or 1
        if not src or type(item) ~= 'string' then return false end

        local state, result = run('canCarry', src, item, count)
        if state == 'ok' and result ~= nil then return result == true end
        return Kit.safe(core.canCarry, true, src, item, count) == true
    end

    function api.info(item)
        if type(item) ~= 'string' or item == '' then return {} end

        local state, result = run('info', item)
        local data = state == 'ok' and type(result) == 'table' and result or nil
        if not data then data = Kit.safe(core.itemInfo, nil, item) end
        if type(data) ~= 'table' then return {} end
        return shape(data, item)
    end

    function api.weapons()
        local list = {}

        if Kit.running('ox_inventory') then
            local raw = LoadResourceFile('ox_inventory', 'data/weapons.lua')
            local chunk = raw and load(raw, '@@ox_inventory/data/weapons.lua', 't', {})
            local ok, data = false, nil
            if chunk then ok, data = pcall(chunk) end
            if ok and type(data) == 'table' and type(data.Weapons) == 'table' then
                for name, item in pairs(data.Weapons) do
                    local key = tostring(name):upper()
                    if key:find('^WEAPON_') then
                        list[key] = {
                            label = type(item) == 'table' and type(item.label) == 'string' and item.label or key,
                            ammo = type(item) == 'table' and item.ammoname or nil,
                        }
                    end
                end
            end
        end

        for name, item in pairs(Kit.safe(core.catalog, {})) do
            if type(item) == 'table' then
                local key = tostring(item.name or name):upper()
                if key:find('^WEAPON_') and not list[key] then
                    list[key] = {
                        label = type(item.label) == 'string' and item.label or key,
                        ammo = item.ammotype or item.ammoname,
                    }
                end
            end
        end

        return list
    end

    return api
end
