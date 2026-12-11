Kit = {}

function Kit.present(resource)
    if type(resource) ~= 'string' or resource == '' then return false end
    local state = GetResourceState(resource)
    return state == 'started' or state == 'starting'
end

function Kit.running(resource)
    if type(resource) ~= 'string' or resource == '' then return false end
    return GetResourceState(resource) == 'started'
end

function Kit.callable(value)
    local kind = type(value)
    if kind == 'function' then return true end
    if kind ~= 'table' then return false end
    local meta = getmetatable(value)
    return type(meta) == 'table' and meta.__call ~= nil
end

function Kit.invoke(resource, method, ...)
    if not Kit.running(resource) or type(method) ~= 'string' then return false end
    local handle = exports[resource]
    local found, fn = pcall(function()
        return handle[method]
    end)
    if not found or not Kit.callable(fn) then return false end
    local result = table.pack(pcall(fn, handle, ...))
    if not result[1] then
        Log.trace(('%s:%s failed: %s'):format(resource, method, tostring(result[2])))
        return false
    end
    return true, table.unpack(result, 2, result.n)
end

function Kit.call(resource, method, ...)
    local result = table.pack(Kit.invoke(resource, method, ...))
    if not result[1] then return nil end
    return table.unpack(result, 2, result.n)
end

function Kit.first(resource, methods, ...)
    for _, method in ipairs(methods or {}) do
        local value = Kit.call(resource, method, ...)
        if value ~= nil then return value end
    end
    return nil
end

function Kit.safe(fn, fallback, ...)
    if not Kit.callable(fn) then return fallback end
    local result = table.pack(pcall(fn, ...))
    if not result[1] then
        Log.trace(('call failed: %s'):format(tostring(result[2])))
        return fallback
    end
    if result.n < 2 or result[2] == nil then return fallback end
    return table.unpack(result, 2, result.n)
end

function Kit.amount(value)
    value = tonumber(value)
    if not value or value ~= value or value <= 0 then return nil end
    return value
end

function Kit.key(value)
    return (tostring(value or ''):lower():gsub('[%s_%-]', ''))
end

function Kit.bare(name)
    if type(name) ~= 'string' then return '' end
    return (name:gsub('%.png$', ''):gsub('%.jpe?g$', ''):gsub('%.webp$', ''))
end

function Kit.plate(value)
    if type(value) ~= 'string' then return nil end
    local trimmed = value:gsub('^%s+', ''):gsub('%s+$', '')
    if trimmed == '' then return nil end
    return trimmed
end

function Kit.same(left, right)
    if left == right then return true end
    if type(left) ~= 'table' or type(right) ~= 'table' then return false end
    for key, value in pairs(left) do
        if not Kit.same(value, right[key]) then return false end
    end
    for key in pairs(right) do
        if left[key] == nil then return false end
    end
    return true
end

function Kit.decode(value, fallback)
    if type(value) == 'table' then return value end
    if type(value) ~= 'string' or value == '' then return fallback end
    local ok, result = pcall(json.decode, value)
    if ok and result ~= nil then return result end
    return fallback
end

local function component(value, key)
    local ok, result = pcall(function()
        return value[key]
    end)
    if ok then return result end
    return nil
end

function Kit.point(value)
    value = Kit.decode(value, value)
    if value == nil or type(value) == 'string' or type(value) == 'number' or type(value) == 'boolean' then return nil end
    local x, y, z = tonumber(component(value, 'x')), tonumber(component(value, 'y')), tonumber(component(value, 'z'))
    if not x or not y or not z then return nil end
    local w = tonumber(component(value, 'w')) or tonumber(component(value, 'a')) or tonumber(component(value, 'h'))
        or tonumber(component(value, 'heading')) or 0.0
    return { x = x + 0.0, y = y + 0.0, z = z + 0.0, w = w + 0.0 }
end

function Kit.sequence(value)
    if type(value) ~= 'table' then return {} end
    if #value > 0 then return value end
    local list = {}
    for _, entry in pairs(value) do
        list[#list + 1] = entry
    end
    return list
end
