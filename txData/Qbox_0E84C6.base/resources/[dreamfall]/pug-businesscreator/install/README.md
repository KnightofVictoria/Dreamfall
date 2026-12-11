# Pug Business Creator 3.0

**Support:** https://discord.gg/jYZuWYjfvq  
**Preview:** https://youtu.be/FiCqfxuHACY

---

## ⚙️ Installation Instructions
1. Add the items from `qb-items.md` or `ox-items.md` to:
   - `qb-core/shared/items.lua`
   - `ox_inventory/data/items.lua`
2. Add the item PNGs from `pug-businesscreator/install/items` into your inventory item image folder.

3. For the create custom items system to work you MUST use ox_inventory and follow the instructions here: `https://pugdocuments.gitbook.io/pug-development/scripts/business-creator/installation/ox_inventory`. 

[`OTHER INVENTORY SUPPORT FOR LIVE ITEM CREATION IS COMING IN A FEW DAYS! STAY TUNED!`]


## ox_inventory Install from the docs page
### Server
**File:** `ox_inventory/modules/items/server.lua`  
**Action:** Paste this near the bottom, right above the final `return Items`
```lua
-- File: ox_inventory/modules/items/server.lua
-- Action: Paste this near the bottom, right above the final return Items
-- PUG BUSINESS CREATOR: dynamic item registration (server)
-- Paste above: return Items
local function _pugTrim(v)
    if type(v) ~= 'string' then return nil end
    v = v:gsub('^%s+', ''):gsub('%s+$', '')
    if v == '' then return nil end
    return v
end

local function _pugQuote(v)
    return ('%q'):format(tostring(v or ''))
end

local function _pugNormalizeItem(payload)
    if type(payload) ~= 'table' then return nil end

    local name = payload.name or payload.item or payload.Item or payload.Name
    name = _pugTrim(type(name) == 'string' and name or nil)
    if not name then return nil end
    name = name:lower():gsub('%s+', '_')

    local label = payload.label or payload.Label or name
    label = tostring(label or name)

    local image = payload.image or payload.Image
    image = _pugTrim(type(image) == 'string' and image or nil) or (name .. '.png')

    local description = payload.description or payload.Description
    description = tostring(description or '')

    local unique = payload.unique == true or payload.Unique == true
    local stack = payload.stack
    if stack == nil then stack = not unique end

    local close = payload.close
    if close == nil then close = true end

    local weight = tonumber(payload.weight or payload.Weight or 0) or 0
    -- If payload.Weight is used (business creator style), treat as KG -> grams
    if payload.Weight ~= nil and payload.weight == nil then
        weight = math.ceil(weight * 1000)
    end
    weight = math.ceil(weight)

    local item = {
        name = name,
        label = label,
        weight = weight,
        stack = stack,
        close = close,
        description = description,
        client = { image = image },
    }

    return item
end

local function _pugFileHasItem(content, name)
    local esc = name:gsub('([^%w_])', '%%%1')
    return content:find('%[%s*["\']' .. esc .. '["\']%s*%]%s*=%s*%b{}') ~= nil
end

local function _pugUpsertItemsFile(item, overwrite)
    local res = GetCurrentResourceName()
    local path = 'data/items.lua'
    local content = LoadResourceFile(res, path)
    if not content then
        return false, ('Unable to read %s/%s'):format(res, path)
    end

    if _pugFileHasItem(content, item.name) and not overwrite then
        return true, 'exists'
    end

    local entry =
        ('\n\t[%s] = {\n\t\tlabel = %s,\n\t\tweight = %d,\n\t\tstack = %s,\n\t\tclose = %s,\n\t\tdescription = %s,\n\t\tclient = {\n\t\t\timage = %s,\n\t\t}\n\t},\n'):format(
            _pugQuote(item.name),
            _pugQuote(item.label),
            tonumber(item.weight) or 0,
            tostring(item.stack == true),
            tostring(item.close == true),
            _pugQuote(item.description or ''),
            _pugQuote(item.client and item.client.image or (item.name .. '.png'))
        )

    -- Try replace if overwrite=true (best-effort)
    if overwrite then
        local esc = item.name:gsub('([^%w_])', '%%%1')
        local pattern = '%[%s*["\']' .. esc .. '["\']%s*%]%s*=%s*%b{},?%s*'
        local replaced, n = content:gsub(pattern, entry, 1)
        if n > 0 then
            SaveResourceFile(res, path, replaced, -1)
            return true, 'overwritten'
        end
    end

    local insertPos = content:match('()%s*}%s*$')
    if not insertPos then
        return false, 'Unsupported data/items.lua format (missing final } )'
    end

    local newContent = content:sub(1, insertPos - 1) .. entry .. content:sub(insertPos)
    SaveResourceFile(res, path, newContent, -1)
    return true, 'written'
end

exports('PugRegisterItem', function(payload, opts)
    opts = type(opts) == 'table' and opts or {}

    local item = _pugNormalizeItem(payload)
    if not item then
        return false, 'invalid_payload'
    end

    -- Runtime: server ItemList does not use client data (matches ox_inventory design)
    ItemList[item.name] = {
        name = item.name,
        label = item.label,
        weight = item.weight,
        stack = item.stack,
        close = item.close,
        description = item.description,
    }

    -- Broadcast to clients so UI can resolve label/image immediately
    if opts.broadcast ~= false then
        TriggerClientEvent('ox_inventory:pugAddItem', -1, item)
    end

    -- Persist into ox_inventory/data/items.lua
    if opts.persist then
        local ok, msg = _pugUpsertItemsFile(item, opts.overwrite == true)
        if ok then return true, msg end
        return true, ('runtime_only:%s'):format(tostring(msg))
    end

    return true, 'registered'
end)
```

### Client
**File:** `ox_inventory/modules/items/client.lua`  
**Action:** Paste this near the bottom. Anywhere after `local Items = require 'modules.items.shared'` is fine.
```lua
-- File: ox_inventory/modules/items/client.lua
-- Action: Paste this near the bottom (anywhere after local Items = require 'modules.items.shared' is fine)
-- PUG BUSINESS CREATOR: receive runtime-added items (client)

local function _pugSetImagePath(path)
    if path then
        return path:match('^[%w]+://') and path or ('%s/%s'):format(client.imagepath, path)
    end
end

RegisterNetEvent('ox_inventory:pugAddItem', function(data)
    if type(data) ~= 'table' then return end

    local name = data.name
    if type(name) ~= 'string' then return end
    name = name:lower():gsub('%s+', '_')
    data.name = name

    data.weight = tonumber(data.weight) or 0
    if data.close == nil then data.close = true end
    if data.stack == nil then data.stack = true end

    data.server = nil
    data.count = 0

    data.client = data.client or {}
    if data.client.image then
        data.client.image = _pugSetImagePath(data.client.image)
    end

    Items[name] = data
end)
```