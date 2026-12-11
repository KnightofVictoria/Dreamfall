local LIST_URL = 'https://raw.githubusercontent.com/svgAPOLLO/version-checker/main/version.txt'
local LIST_NAME = 'solid-bridge'

local function numbers(version)
    local result = {}
    for part in tostring(version):gmatch('%d+') do result[#result + 1] = tonumber(part) end
    return result
end

local function older(current, latest)
    local a, b = numbers(current), numbers(latest)
    for index = 1, math.max(#a, #b) do
        local left, right = a[index] or 0, b[index] or 0
        if left ~= right then return left < right end
    end
    return false
end

local function published(body)
    local found = false
    for raw in body:gmatch('[^\r\n]+') do
        local line = raw:match('^%s*(.-)%s*$')
        if found then return line:match('^%d[%w%.%-]*$') end
        found = line == '[' .. LIST_NAME .. ']'
    end
end

CreateThread(function()
    Wait(4000)
    local current = GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or '0.0.0'
    PerformHttpRequest(LIST_URL, function(status, body)
        if status ~= 200 or type(body) ~= 'string' then
            Log.trace('could not check for updates right now')
            return
        end
        local latest = published(body)
        if not latest then
            Log.trace(('no published version found for %s'):format(LIST_NAME))
            return
        end
        if older(current, latest) then
            Log.warn(('update available: %s -> %s'):format(current, latest))
            Log.warn('download it from portal.cfx.re > Assets > Granted Assets')
            Log.warn('need help? discord.gg/cCypB2QcMv')
        else
            Log.ok(('running the latest version (%s)'):format(current))
        end
    end, 'GET')
end)
