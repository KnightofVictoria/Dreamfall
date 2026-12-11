Parts = Parts or {}

local function qbFamily(port)
    local function record(src)
        local player = port.player(src)
        return player and player.PlayerData
    end

    function port.identifier(src)
        local data = record(src)
        return data and data.citizenid or nil
    end

    function port.name(src)
        local data = record(src)
        local info = data and data.charinfo or {}
        return tostring(info.firstname or ''), tostring(info.lastname or '')
    end

    function port.job(src)
        local data = record(src)
        local job = data and data.job
        if not job then return nil end
        local grade = job.grade or {}
        return job.name, job.label, grade.label or grade.name, grade.level
    end

    function port.jobInfo(src)
        local data = record(src)
        local job = data and data.job
        if not job then return {} end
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

    function port.gang(src)
        local data = record(src)
        local gang = data and data.gang
        if not gang or not gang.name or gang.name == '' or gang.name == 'none' then return nil end
        local grade = gang.grade or {}
        return gang.name, gang.label or gang.name, grade.label or grade.name, grade.level
    end

    function port.onDuty(src)
        local data = record(src)
        return data ~= nil and data.job ~= nil and data.job.onduty == true
    end

    function port.dead(src)
        local data = record(src)
        local meta = data and data.metadata or {}
        return meta.isdead == true or meta.inlaststand == true
    end

    function port.meta(src, key)
        local data = record(src)
        local meta = data and data.metadata or {}
        if key == nil then return meta end
        return meta[key]
    end

    function port.setMeta(src, key, value)
        local player = port.player(src)
        if not player or not player.Functions or not player.Functions.SetMetaData then return false end
        player.Functions.SetMetaData(key, value)
        return true
    end

    function port.balance(src, account)
        local player = port.player(src)
        if not player then return 0 end
        if player.Functions and player.Functions.GetMoney then
            return tonumber(player.Functions.GetMoney(account)) or 0
        end
        local money = player.PlayerData and player.PlayerData.money or {}
        return tonumber(money[account]) or 0
    end

    function port.give(src, account, amount, reason)
        local player = port.player(src)
        if not player or not player.Functions or not player.Functions.AddMoney then return false end
        return player.Functions.AddMoney(account, amount, reason or 'solid-bridge') == true
    end

    function port.take(src, account, amount, reason)
        local player = port.player(src)
        if not player or not player.Functions or not player.Functions.RemoveMoney then return false end
        return player.Functions.RemoveMoney(account, amount, reason or 'solid-bridge') == true
    end

    function port.carried(src)
        local data = record(src)
        return data and data.items or {}
    end

    function port.itemCount(src, item, meta)
        local total = 0
        for _, entry in pairs(port.carried(src)) do
            if type(entry) == 'table' and entry.name == item then
                if meta == nil or Kit.same(entry.info or entry.metadata, meta) then
                    total = total + (tonumber(entry.amount or entry.count) or 0)
                end
            end
        end
        return total
    end

    function port.addItem(src, item, count, slot, meta)
        local player = port.player(src)
        if not player or not player.Functions or not player.Functions.AddItem then return false end
        return player.Functions.AddItem(item, count, slot, meta) == true
    end

    function port.removeItem(src, item, count, slot)
        local player = port.player(src)
        if not player or not player.Functions or not player.Functions.RemoveItem then return false end
        return player.Functions.RemoveItem(item, count, slot) == true
    end

    function port.canCarry()
        return true
    end

    function port.itemInfo(item)
        return port.catalog()[item]
    end

    return port
end

local builders = {}

function builders.qb()
    local QBCore = exports['qb-core']:GetCoreObject()
    local port = {}

    function port.player(src)
        return QBCore.Functions.GetPlayer(tonumber(src))
    end

    function port.staff(src, group)
        return QBCore.Functions.HasPermission(src, group) == true
    end

    function port.catalog()
        return QBCore.Shared and QBCore.Shared.Items or {}
    end

    return qbFamily(port)
end

function builders.qbx()
    local core = exports.qbx_core
    local port = {}

    function port.player(src)
        return core:GetPlayer(tonumber(src))
    end

    function port.catalog()
        return {}
    end

    return qbFamily(port)
end

function builders.esx()
    local ESX = exports.es_extended:getSharedObject()
    local port = {}

    function port.player(src)
        return ESX.GetPlayerFromId(tonumber(src))
    end

    function port.identifier(src)
        local player = port.player(src)
        return player and player.getIdentifier() or nil
    end

    function port.name(src)
        local player = port.player(src)
        if not player then return '', '' end
        local first = player.get and player.get('firstName') or player.firstName
        local last = player.get and player.get('lastName') or player.lastName
        if (first == nil or first == '') and player.getName then
            local full = tostring(player.getName() or '')
            local head, tail = full:match('^(%S+)%s*(.*)$')
            return head or full, tail or ''
        end
        return tostring(first or ''), tostring(last or '')
    end

    function port.job(src)
        local player = port.player(src)
        if not player then return nil end
        local job = player.getJob()
        return job.name, job.label, job.grade_label, job.grade
    end

    function port.jobInfo(src)
        local player = port.player(src)
        if not player then return {} end
        local job = player.getJob()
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

    function port.gang()
        return nil
    end

    function port.onDuty(src)
        local player = port.player(src)
        if not player then return false end
        return player.getJob().onDuty ~= false
    end

    function port.dead(src)
        local player = port.player(src)
        if not player or not player.get then return false end
        return player.get('isDead') == true or player.get('is_dead') == true
    end

    function port.meta(src, key)
        local player = port.player(src)
        if not player or not player.getMeta then return nil end
        return player.getMeta(key)
    end

    function port.setMeta(src, key, value)
        local player = port.player(src)
        if not player or not player.setMeta then return false end
        player.setMeta(key, value)
        return true
    end

    function port.balance(src, account)
        local player = port.player(src)
        if not player then return 0 end
        if account == 'cash' then return tonumber(player.getMoney()) or 0 end
        local entry = player.getAccount(account)
        return entry and tonumber(entry.money) or 0
    end

    function port.give(src, account, amount, reason)
        local player = port.player(src)
        if not player then return false end
        if account == 'cash' then
            player.addMoney(amount, reason)
        else
            player.addAccountMoney(account, amount, reason)
        end
        return true
    end

    function port.take(src, account, amount, reason)
        local player = port.player(src)
        if not player or port.balance(src, account) < amount then return false end
        if account == 'cash' then
            player.removeMoney(amount, reason)
        else
            player.removeAccountMoney(account, amount, reason)
        end
        return true
    end

    function port.carried(src)
        local player = port.player(src)
        return player and player.getInventory() or {}
    end

    function port.itemCount(src, item)
        local player = port.player(src)
        local entry = player and player.getInventoryItem(item)
        return entry and tonumber(entry.count) or 0
    end

    function port.addItem(src, item, count, _, meta)
        local player = port.player(src)
        if not player then return false end
        if player.canCarryItem and not player.canCarryItem(item, count) then return false end
        player.addInventoryItem(item, count, meta)
        return true
    end

    function port.removeItem(src, item, count)
        local player = port.player(src)
        if not player or port.itemCount(src, item) < count then return false end
        player.removeInventoryItem(item, count)
        return true
    end

    function port.canCarry(src, item, count)
        local player = port.player(src)
        if not player or not player.canCarryItem then return true end
        return player.canCarryItem(item, count) == true
    end

    function port.catalog()
        return ESX.Items or {}
    end

    function port.itemInfo(item)
        local entry = port.catalog()[item]
        if entry then return entry end
        local label = ESX.GetItemLabel and ESX.GetItemLabel(item)
        if not label then return nil end
        return { name = item, label = label }
    end

    function port.staff(src, group)
        local player = port.player(src)
        return player ~= nil and player.getGroup() == group
    end

    return port
end

function builders.standalone()
    local port = {}

    function port.player()
        return nil
    end

    function port.identifier(src)
        return GetPlayerIdentifierByType(src, 'license')
    end

    function port.name(src)
        return GetPlayerName(src) or '', ''
    end

    function port.job()
        return nil
    end

    function port.jobInfo()
        return {}
    end

    function port.gang()
        return nil
    end

    function port.onDuty()
        return false
    end

    function port.dead(src)
        local ped = GetPlayerPed(src)
        return ped ~= 0 and GetEntityHealth(ped) <= 0
    end

    function port.meta()
        return nil
    end

    function port.setMeta()
        return false
    end

    function port.balance()
        return 0
    end

    function port.give()
        return false
    end

    function port.take()
        return false
    end

    function port.carried()
        return {}
    end

    function port.itemCount()
        return 0
    end

    function port.addItem()
        return false
    end

    function port.removeItem()
        return false
    end

    function port.canCarry()
        return true
    end

    function port.catalog()
        return {}
    end

    function port.itemInfo()
        return nil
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
