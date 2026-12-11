Log = {}

local RESOURCE = GetCurrentResourceName()
local SIDE = IsDuplicityVersion() and 'server' or 'client'

local function write(color, label, message)
    print(('^%s[%s|%s]^7 %s%s'):format(color, RESOURCE, SIDE, label, tostring(message)))
end

function Log.info(message)
    write('4', '', message)
end

function Log.ok(message)
    write('2', '', message)
end

function Log.warn(message)
    write('3', 'warning: ', message)
end

function Log.fail(message)
    write('1', 'error: ', message)
end

function Log.trace(message)
    if BridgeConfig and BridgeConfig.Debug then
        write('5', 'debug: ', message)
    end
end
