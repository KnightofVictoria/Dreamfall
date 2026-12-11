Parts = Parts or {}

local NOTIFY = {
    qb = { inform = 'primary', success = 'success', error = 'error', warning = 'error' },
    qbx = { inform = 'inform', success = 'success', error = 'error', warning = 'warning' },
    esx = { inform = 'info', success = 'success', error = 'error', warning = 'error' },
}

local function qbFamily(port)
    function port.job()
        local job = port.data().job
        return job and job.name or 'unemployed'
    end

    function port.jobInfo()
        local job = port.data().job or {}
        local grade = job.grade or {}
        return {
            jobName = job.name,
            jobLabel = job.label,
            gradeName = grade.name,
            gradeLabel = grade.label or grade.name,
            gradeRank = grade.level,
            boss = job.isboss == true,
            onDuty = job.onduty == true,
        }
    end

    function port.gang()
        local gang = port.data().gang
        if not gang or not gang.name or gang.name == '' or gang.name == 'none' then return nil end
        local grade = gang.grade or {}
        return gang.name, gang.label or gang.name, grade.label or grade.name, grade.level
    end

    function port.gangInfo()
        local gang = port.data().gang
        if not gang or not gang.name or gang.name == '' or gang.name == 'none' then return {} end
        local grade = gang.grade or {}
        return {
            gangName = gang.name,
            gangLabel = gang.label or gang.name,
            gradeName = grade.name,
            gradeLabel = grade.label or grade.name,
            gradeRank = grade.level,
            boss = gang.isboss == true,
        }
    end

    function port.money(account)
        local money = port.data().money or {}
        return tonumber(money[account == 'bank' and 'bank' or 'cash']) or 0
    end

    function port.meta(key)
        local meta = port.data().metadata or {}
        if key == nil then return meta end
        return meta[key]
    end

    function port.dead()
        local meta = port.data().metadata or {}
        return meta.isdead == true or meta.inlaststand == true
    end

    function port.name()
        local info = port.data().charinfo or {}
        return tostring(info.firstname or ''), tostring(info.lastname or '')
    end

    function port.carried()
        return port.data().items or {}
    end

    function port.watch(on)
        RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
            Wait(1500)
            on.loaded()
        end)

        RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
            on.unloaded()
        end)

        RegisterNetEvent('QBCore:Client:OnJobUpdate', function(job)
            job = job or {}
            local grade = job.grade or {}
            on.job(job.name, job.label, grade.label or grade.name, grade.level)
        end)

        RegisterNetEvent('QBCore:Client:OnGangUpdate', function(gang)
            gang = gang or {}
            local grade = gang.grade or {}
            on.gang(gang.name, gang.label or gang.name, grade.label or grade.name, grade.level)
        end)
    end

    return port
end

local builders = {}

function builders.qb()
    local QBCore = exports['qb-core']:GetCoreObject()
    local port = {}

    function port.data()
        return QBCore.Functions.GetPlayerData() or {}
    end

    function port.loaded()
        return LocalPlayer.state.isLoggedIn == true
    end

    function port.notify(text, kind, duration)
        QBCore.Functions.Notify(text, NOTIFY.qb[kind] or 'primary', duration)
    end

    function port.catalog()
        return QBCore.Shared and QBCore.Shared.Items or {}
    end

    return qbFamily(port)
end

function builders.qbx()
    local core = exports.qbx_core
    local port = {}

    function port.data()
        return core:GetPlayerData() or {}
    end

    function port.loaded()
        return LocalPlayer.state.isLoggedIn == true
    end

    function port.notify(text, kind, duration)
        core:Notify(text, NOTIFY.qbx[kind] or 'inform', duration)
    end

    function port.catalog()
        return {}
    end

    return qbFamily(port)
end

function builders.esx()
    local ESX = exports.es_extended:getSharedObject()
    local port = {}

    function port.data()
        return ESX.GetPlayerData() or {}
    end

    function port.loaded()
        return ESX.IsPlayerLoaded() == true
    end

    function port.notify(text, kind, duration)
        ESX.ShowNotification(text, NOTIFY.esx[kind] or 'info', duration)
    end

    function port.catalog()
        return {}
    end

    function port.job()
        local job = port.data().job
        return job and job.name or 'unemployed'
    end

    function port.jobInfo()
        local job = port.data().job or {}
        return {
            jobName = job.name,
            jobLabel = job.label,
            gradeName = job.grade_name,
            gradeLabel = job.grade_label,
            gradeRank = job.grade,
            boss = job.grade_name == 'boss',
            onDuty = job.onDuty ~= false,
        }
    end

    function port.money(account)
        local wanted = account == 'bank' and 'bank' or 'money'
        for _, entry in pairs(port.data().accounts or {}) do
            if entry.name == wanted then return tonumber(entry.money) or 0 end
        end
        return 0
    end

    function port.meta(key)
        local meta = port.data().metadata or {}
        if key == nil then return meta end
        return meta[key]
    end

    function port.dead()
        return port.data().dead == true
    end

    function port.name()
        local data = port.data()
        if data.firstName or data.lastName then
            return tostring(data.firstName or ''), tostring(data.lastName or '')
        end
        local full = tostring(data.name or '')
        local first, last = full:match('^(%S+)%s*(.*)$')
        return first or full, last or ''
    end

    function port.carried()
        return port.data().inventory or {}
    end

    function port.watch(on)
        RegisterNetEvent('esx:playerLoaded', function()
            Wait(1500)
            on.loaded()
        end)

        RegisterNetEvent('esx:onPlayerLogout', function()
            on.unloaded()
        end)

        RegisterNetEvent('esx:setJob', function(job)
            job = job or {}
            on.job(job.name, job.label, job.grade_label, job.grade)
        end)
    end

    return port
end

function builders.standalone()
    local port = {}

    function port.data()
        return {}
    end

    function port.loaded()
        return NetworkIsPlayerActive(PlayerId())
    end

    function port.job()
        return 'unemployed'
    end

    function port.jobInfo()
        return {}
    end

    function port.money()
        return 0
    end

    function port.meta()
        return nil
    end

    function port.dead()
        return IsEntityDead(PlayerPedId())
    end

    function port.name()
        return GetPlayerName(PlayerId()), ''
    end

    function port.catalog()
        return {}
    end

    function port.carried()
        return {}
    end

    function port.watch(on)
        AddEventHandler('playerSpawned', function()
            on.loaded()
        end)
    end

    return port
end

function Parts.framework(id)
    local build = builders[id] or builders.standalone
    local ok, port = pcall(build)
    if ok and type(port) == 'table' then return port end
    Log.fail(('could not read the %s framework: %s'):format(tostring(id), tostring(port)))
    return builders.standalone()
end
