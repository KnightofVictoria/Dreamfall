Parts = Parts or {}

local helpText

local function showNative(message)
    local idle = helpText == nil
    helpText = message
    if not idle then return end

    CreateThread(function()
        while helpText do
            BeginTextCommandDisplayHelp('STRING')
            AddTextComponentSubstringPlayerName(helpText)
            EndTextCommandDisplayHelp(0, false, false, -1)
            Wait(0)
        end
    end)
end

local function hideNative()
    helpText = nil
    ClearAllHelpMessages()
end

local TEXT = {
    {
        id = 'ox_lib',
        resources = { 'ox_lib' },
        show = function(message, position)
            exports.ox_lib:showTextUI(message, { position = position or 'right-center' })
        end,
        hide = function()
            exports.ox_lib:hideTextUI()
        end,
    },
    {
        id = 'jg-textui',
        resources = { 'jg-textui' },
        show = function(message)
            exports['jg-textui']:DrawText(message)
        end,
        hide = function()
            exports['jg-textui']:HideText()
        end,
    },
    {
        id = 'okokTextUI',
        resources = { 'okokTextUI' },
        show = function(message, position)
            exports.okokTextUI:Open(message, 'darkblue', position or 'center', false)
        end,
        hide = function()
            exports.okokTextUI:Close()
        end,
    },
    {
        id = 'cd_drawtextui',
        resources = { 'cd_drawtextui' },
        show = function(message)
            TriggerEvent('cd_drawtextui:ShowUI', 'show', message)
        end,
        hide = function()
            TriggerEvent('cd_drawtextui:HideUI')
        end,
    },
    {
        id = 'lation_ui',
        resources = { 'lation_ui' },
        show = function(message, position)
            exports.lation_ui:showTextUI(message, position or 'left')
        end,
        hide = function()
            exports.lation_ui:hideTextUI()
        end,
    },
    { id = 'native', fallback = true, show = showNative, hide = hideNative },
}

local BARS = {
    { id = 'ox_lib', resources = { 'ox_lib' } },
    { id = 'lation_ui', resources = { 'lation_ui' } },
    { id = 'progressbar', resources = { 'progressbar' } },
    { id = 'native', fallback = true },
}

local KINDS = {
    inform = 'inform',
    info = 'inform',
    primary = 'inform',
    success = 'success',
    error = 'error',
    warning = 'warning',
}

local function fromQb(data)
    local disables = data.controlDisables or {}
    local animation = data.animation or {}
    local props = {}

    for _, prop in ipairs({ data.prop or false, data.propTwo or false }) do
        if type(prop) == 'table' and prop.model then
            props[#props + 1] = { model = prop.model, bone = prop.bone, pos = prop.coords, rot = prop.rotation }
        end
    end

    return {
        duration = data.duration,
        label = data.label,
        position = 'bottom',
        useWhileDead = data.useWhileDead,
        canCancel = data.canCancel,
        disable = {
            move = disables.disableMovement,
            car = disables.disableCarMovement,
            combat = disables.disableCombat,
            mouse = disables.disableMouse,
        },
        anim = animation.animDict and {
            dict = animation.animDict,
            clip = animation.anim,
            flag = animation.flags or 49,
        } or nil,
        prop = #props > 0 and props or nil,
    }
end

local function toQb(data)
    local disable = data.disable or {}
    local anim = data.anim or {}
    local props = data.prop
    if type(props) == 'table' and props.model then props = { props } end
    if type(props) ~= 'table' then props = {} end
    local first, second = props[1] or {}, props[2] or {}

    return {
        name = data.name or data.label or 'solid_progress',
        duration = data.duration,
        label = data.label,
        useWhileDead = data.useWhileDead,
        canCancel = data.canCancel,
        controlDisables = {
            disableMovement = disable.move,
            disableCarMovement = disable.car,
            disableMouse = disable.mouse,
            disableCombat = disable.combat,
        },
        animation = {
            animDict = anim.dict,
            anim = anim.clip,
            flags = anim.flag or 49,
        },
        prop = { model = first.model, bone = first.bone, coords = first.pos, rotation = first.rot },
        propTwo = { model = second.model, bone = second.bone, coords = second.pos, rotation = second.rot },
    }
end

local function hold(data)
    local ped = PlayerPedId()
    local anim = type(data.anim) == 'table' and data.anim or nil
    local playing = false

    if anim and anim.dict and anim.clip then
        RequestAnimDict(anim.dict)
        local limit = GetGameTimer() + 2000
        while not HasAnimDictLoaded(anim.dict) and GetGameTimer() < limit do
            Wait(10)
        end
        if HasAnimDictLoaded(anim.dict) then
            TaskPlayAnim(ped, anim.dict, anim.clip, 3.0, 3.0, -1, anim.flag or 49, 0.0, false, false, false)
            playing = true
        end
    end

    Wait(tonumber(data.duration) or 0)

    if playing then
        StopAnimTask(ped, anim.dict, anim.clip, 1.0)
        RemoveAnimDict(anim.dict)
    end

    return true
end

function Parts.screen(core, frameworkId)
    local text = Pick.service('text ui', BridgeConfig.Systems.TextUI, TEXT)
    local bars = Pick.service('progress', BridgeConfig.Systems.Progress, BARS)

    local api = {}

    function api.textSystem()
        return text.id
    end

    function api.progressSystem()
        return bars.id
    end

    function api.showText(message, position)
        if message == nil then return false end
        message = tostring(message)

        local entry = text.entry
        if not entry or not pcall(entry.show, message, position) then
            showNative(message)
        end
        return true
    end

    function api.hideText()
        local entry = text.entry
        if entry then pcall(entry.hide) end
        if helpText then hideNative() end
        return true
    end

    function api.progress(options, done, qbFormat)
        options = type(options) == 'table' and options or {}

        local id = bars.id
        local ok, result

        if id == 'ox_lib' then
            local data = qbFormat and fromQb(options) or options
            if data.style == 'circle' then
                ok, result = pcall(function()
                    return exports.ox_lib:progressCircle(data)
                end)
            else
                ok, result = pcall(function()
                    return exports.ox_lib:progressBar(data)
                end)
            end
        elseif id == 'lation_ui' then
            local data = qbFormat and fromQb(options) or options
            ok, result = pcall(function()
                return exports.lation_ui:progressBar(data)
            end)
        elseif id == 'progressbar' then
            local data = qbFormat and options or toQb(options)
            ok, result = pcall(function()
                local pending = promise.new()
                exports.progressbar:Progress(data, function(cancelled)
                    pending:resolve(not cancelled)
                end)
                return Citizen.Await(pending)
            end)
        else
            ok, result = pcall(hold, qbFormat and fromQb(options) or options)
        end

        local finished = ok and result == true
        if done then pcall(done, finished) end
        return finished
    end

    function api.notify(message, kind, duration)
        message = tostring(message or '')
        kind = KINDS[kind] or 'inform'

        if frameworkId ~= 'standalone' and core.notify and pcall(core.notify, message, kind, duration) then
            return true
        end

        if Kit.running('ox_lib') and pcall(function()
            exports.ox_lib:notify({ description = message, type = kind, duration = duration })
        end) then
            return true
        end

        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName(message)
        EndTextCommandThefeedPostTicker(false, true)
        return true
    end

    return api
end
