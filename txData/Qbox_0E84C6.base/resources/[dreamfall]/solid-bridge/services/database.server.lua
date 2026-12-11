Db = {}

local RESOURCE = GetCurrentResourceName()

local function call(method, sql, params)
    if GetResourceState('oxmysql') ~= 'started' then return nil end

    local pending = promise.new()
    local ok, err = pcall(function()
        exports.oxmysql[method](nil, sql, params or {}, function(result, failure)
            if failure then
                Log.trace(('database %s failed: %s'):format(method, tostring(failure)))
                pending:resolve(nil)
                return
            end
            pending:resolve(result)
        end, RESOURCE, true)
    end)

    if not ok then
        Log.trace(('database %s failed: %s'):format(method, tostring(err)))
        return nil
    end

    return Citizen.Await(pending)
end

function Db.ready()
    return GetResourceState('oxmysql') == 'started'
end

function Db.query(sql, params)
    local rows = call('query', sql, params)
    return type(rows) == 'table' and rows or {}
end

function Db.single(sql, params)
    local row = call('single', sql, params)
    return type(row) == 'table' and row or nil
end

function Db.scalar(sql, params)
    return call('scalar', sql, params)
end

function Db.update(sql, params)
    return tonumber(call('update', sql, params)) or 0
end

function Db.insert(sql, params)
    return tonumber(call('insert', sql, params))
end

function Db.transaction(queries)
    return call('transaction', queries, {}) == true
end
