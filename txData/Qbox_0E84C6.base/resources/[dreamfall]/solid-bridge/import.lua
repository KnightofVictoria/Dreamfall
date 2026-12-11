local BRIDGE = 'solid-bridge'
local current

local function fetch()
    if current then return current end
    if GetResourceState(BRIDGE) ~= 'started' then return nil end

    local ok, api = pcall(function()
        return exports[BRIDGE]:api()
    end)

    if ok and type(api) == 'table' then current = api end
    return current
end

AddEventHandler('onResourceStart', function(resource)
    if resource == BRIDGE then current = nil end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource == BRIDGE then current = nil end
end)

local helpers = {}

function helpers.ready()
    return fetch() ~= nil
end

function helpers.await(timeout)
    local limit = GetGameTimer() + (tonumber(timeout) or 30000)
    while not fetch() do
        if GetGameTimer() > limit then return false end
        Wait(100)
    end
    return true
end

SOLID = setmetatable({}, {
    __index = function(_, key)
        local helper = helpers[key]
        if helper then return helper end
        local api = fetch()
        return api and api[key] or nil
    end,
})
