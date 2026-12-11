Parts = Parts or {}

local function gender(value)
    if tonumber(value) == 1 then return 'female' end
    if type(value) == 'string' and value:lower():sub(1, 1) == 'f' then return 'female' end
    return 'male'
end

local function text(value, limit)
    local result = tostring(value or ''):gsub('[%c<>]', ''):gsub('^%s+', ''):gsub('%s+$', '')
    if #result > limit then result = result:sub(1, limit) end
    return result
end

local function shape(row)
    local info = Kit.decode(row.charinfo, {})
    local money = Kit.decode(row.money, {})
    local job = Kit.decode(row.job, {})
    local gang = Kit.decode(row.gang, {})
    local grade = type(job.grade) == 'table' and job.grade or {}
    local gangName = type(gang.name) == 'string' and gang.name ~= '' and gang.name ~= 'none' and gang.name or nil

    return {
        id = row.citizenid,
        slot = tonumber(row.cid) or tonumber(info.cid),
        firstname = tostring(info.firstname or ''),
        lastname = tostring(info.lastname or ''),
        birthdate = tostring(info.birthdate or ''),
        gender = gender(info.gender),
        nationality = tostring(info.nationality or ''),
        phone = info.phone and tostring(info.phone) or nil,
        backstory = type(info.backstory) == 'string' and info.backstory ~= '' and info.backstory or nil,
        cash = tonumber(money.cash) or 0,
        bank = tonumber(money.bank) or 0,
        job = {
            name = job.name,
            label = job.label or job.name,
            grade = grade.name or grade.label,
            onDuty = job.onduty == true,
        },
        gang = gangName and { name = gangName, label = gang.label or gangName } or nil,
        position = Kit.point(row.position),
        lastPlayed = tonumber(row.last_logged_out) or tonumber(row.last_updated),
    }
end

local function qbFamily(port)
    local function licenses(src)
        return GetPlayerIdentifierByType(src, 'license'), GetPlayerIdentifierByType(src, 'license2')
    end

    function port.list(src)
        local license, license2 = licenses(src)
        if not license and not license2 then return {} end
        local rows = Db.query('SELECT * FROM players WHERE license = ? OR license = ? ORDER BY cid', {
            license or license2,
            license2 or license,
        })
        local list = {}
        for _, row in ipairs(rows) do
            list[#list + 1] = shape(row)
        end
        return list
    end

    function port.owns(src, id)
        local license, license2 = licenses(src)
        local owner = Db.scalar('SELECT license FROM players WHERE citizenid = ? LIMIT 1', { id })
        return owner ~= nil and (owner == license or owner == license2)
    end

    function port.count(id)
        return tonumber(Db.scalar('SELECT COUNT(*) FROM players WHERE citizenid = ?', { id }))
    end

    function port.find(id)
        local row = Db.single('SELECT * FROM players WHERE citizenid = ? LIMIT 1', { id })
        return row and shape(row) or nil
    end

    function port.skin(id)
        local row = Db.single('SELECT model, skin FROM playerskins WHERE citizenid = ? AND active = 1 LIMIT 1', { id })
        if not row then return nil end
        return { model = row.model, skin = Kit.decode(row.skin, {}) }
    end

    function port.active(src)
        local player = port.player(src)
        return player and player.PlayerData and player.PlayerData.citizenid or nil
    end

    function port.position(src)
        local player = port.player(src)
        return player and player.PlayerData and Kit.point(player.PlayerData.position) or nil
    end

    AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
        local data = type(player) == 'table' and player.PlayerData
        if type(data) ~= 'table' or not data.source then return end
        TriggerEvent('solid-bridge:characterLoaded', data.source, data.citizenid)
    end)

    AddEventHandler('QBCore:Server:OnPlayerUnload', function(src)
        TriggerEvent('solid-bridge:characterUnloaded', tonumber(src))
    end)

    return port
end

local builders = {}

function builders.qb()
    local QBCore = exports['qb-core']:GetCoreObject()
    local port = { system = 'qb' }

    function port.player(src)
        return QBCore.Functions.GetPlayer(tonumber(src))
    end

    function port.login(src, id)
        return QBCore.Player.Login(src, id) == true
    end

    function port.create(src, data)
        return QBCore.Player.Login(src, false, data) == true
    end

    function port.delete(src, id)
        return QBCore.Player.DeleteCharacter(src, id)
    end

    function port.forceDelete(id)
        return QBCore.Player.ForceDeleteCharacter(id)
    end

    function port.logout(src)
        local player = port.player(src)
        if not player then return false end
        if player.Functions and player.Functions.Save then player.Functions.Save() end
        QBCore.Player.Logout(src)
        return true
    end

    function port.prepare(src)
        if QBCore.Commands and QBCore.Commands.Refresh then QBCore.Commands.Refresh(src) end
        return true
    end

    return qbFamily(port)
end

function builders.qbx()
    local core = exports.qbx_core
    local port = { system = 'qbx' }

    local function cleanup(id, force)
        local raw = LoadResourceFile('qbx_core', 'config/server.lua')
        local chunk = raw and load(raw, '@@qbx_core/config/server.lua', 't', setmetatable({}, { __index = _G }))
        local ok, config
        if chunk then ok, config = pcall(chunk) end
        local tables = ok and type(config) == 'table' and config.characterDataTables
        if type(tables) ~= 'table' or #tables == 0 then
            Log.fail('cannot validate QBX character cleanup: qbx_core/config/server.lua characterDataTables is unavailable')
            return false
        end

        local schema = {}
        for _, row in ipairs(Db.query('SELECT TABLE_NAME, COLUMN_NAME FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()')) do
            local name, column = row.TABLE_NAME, row.COLUMN_NAME
            if type(name) == 'string' and type(column) == 'string' then
                schema[name] = schema[name] or {}
                schema[name][column] = true
            end
        end
        if not schema.players or not schema.players.citizenid then
            Log.fail('cannot validate QBX character cleanup: players.citizenid schema is unavailable')
            return false
        end

        local queries, parent, adjusted = {}, nil, false
        for _, entry in ipairs(tables) do
            local name, column = type(entry) == 'table' and entry[1], type(entry) == 'table' and entry[2]
            if type(name) ~= 'string' or not name:match('^[%a_][%w_]*$') or type(column) ~= 'string' or not column:match('^[%a_][%w_]*$') then
                Log.fail('cannot validate QBX character cleanup: invalid characterDataTables entry')
                return false
            end
            local columns = schema[name]
            if columns then
                if not columns[column] then
                    if name == 'properties' and column == 'owner' and columns.owner_citizenid then
                        column, adjusted = 'owner_citizenid', true
                    else
                        Log.fail(('cannot delete character: qbx_core/config/server.lua references missing column %s.%s'):format(name, column))
                        return false
                    end
                end
                local query = { query = ('DELETE FROM `%s` WHERE `%s` = ?'):format(name, column), values = { id } }
                if name == 'players' then
                    if column ~= 'citizenid' or parent then
                        Log.fail('cannot validate QBX character cleanup: players must be listed once using citizenid')
                        return false
                    end
                    parent = query
                else
                    queries[#queries + 1] = query
                end
            end
        end
        if not parent then
            Log.fail('cannot validate QBX character cleanup: characterDataTables must include players.citizenid')
            return false
        end

        local player = core:GetPlayerByCitizenId(id)
        if player and not force then return false end
        if not adjusted then return nil end
        if player then
            DropPlayer(player.PlayerData.source, 'An admin deleted the character which you are currently using')
            local deadline = GetGameTimer() + 5000
            repeat
                Wait(100)
                player = core:GetPlayerByCitizenId(id)
            until not player or GetGameTimer() >= deadline
            if player then return false end
        end

        queries[#queries + 1] = parent
        if not Db.transaction(queries) then
            Log.fail(('QBX character cleanup transaction failed for %s; no deletion was confirmed'):format(id))
            return false
        end
        if tonumber(Db.scalar('SELECT COUNT(*) FROM players WHERE citizenid = ?', { id })) ~= 0 then return false end
        TriggerEvent('qbx_core:server:characterDeleted', id)
        Log.info(('deleted character %s using the verified properties.owner_citizenid housing mapping'):format(id))
        return true
    end

    function port.player(src)
        return core:GetPlayer(tonumber(src))
    end

    function port.login(src, id)
        return core:Login(src, id) == true
    end

    function port.create(src, data)
        return core:Login(src, nil, data) == true
    end

    function port.delete(_, id)
        local result = cleanup(id, false)
        if result ~= nil then return result end
        return core:DeleteCharacter(id)
    end

    function port.forceDelete(id)
        local result = cleanup(id, true)
        if result ~= nil then return result end
        return core:DeleteCharacter(id)
    end

    function port.logout(src)
        if not port.player(src) then return false end
        core:Logout(src)
        return true
    end

    function port.prepare()
        return true
    end

    return qbFamily(port)
end

function builders.esx()
    local ESX = exports.es_extended:getSharedObject()
    local port = { system = 'esx' }
    local PREFIX = 'char'
    local MODELS = { m = 'mp_m_freemode_01', f = 'mp_f_freemode_01' }

    if ESX.GetConfig and ESX.GetConfig().Multichar ~= true then
        Log.warn('es_extended is not in multicharacter mode; remove esx_multicharacter and start solid-multichar, or set Config.Multichar = true in es_extended')
    end

    local function license(src)
        local id = ESX.GetIdentifier and ESX.GetIdentifier(src)
        if type(id) == 'string' and id ~= '' then return id end
        id = GetPlayerIdentifierByType(src, 'license')
        return id and id:gsub('^license:', '') or nil
    end

    local function split(id)
        if type(id) ~= 'string' then return nil end
        local slot, owner = id:match('^' .. PREFIX .. '(%d+):(.+)$')
        return tonumber(slot), owner
    end

    local function jobLabel(name, grade)
        local jobs = ESX.GetJobs and ESX.GetJobs() or {}
        local job = jobs[name]
        if type(job) ~= 'table' then return name, nil end
        local grades = type(job.grades) == 'table' and job.grades or {}
        local entry = grades[tostring(grade)] or grades[tonumber(grade)]
        return job.label or name, type(entry) == 'table' and (entry.label or entry.name) or nil
    end

    local function birthdate(value)
        value = tostring(value or '')
        local day, month, year = value:match('^(%d+)/(%d+)/(%d+)$')
        if day then return ('%04d-%02d-%02d'):format(tonumber(year), tonumber(month), tonumber(day)) end
        return value
    end

    local function shapeEsx(row)
        local slot = split(row.identifier)
        local accounts = Kit.decode(row.accounts, {})
        local meta = Kit.decode(row.metadata, {})
        local label, grade = jobLabel(row.job or 'unemployed', row.job_grade)
        local story = type(meta) == 'table' and meta.backstory

        return {
            id = row.identifier,
            slot = slot,
            firstname = tostring(row.firstname or ''),
            lastname = tostring(row.lastname or ''),
            birthdate = birthdate(row.dateofbirth),
            gender = gender(row.sex),
            nationality = type(meta) == 'table' and meta.nationality and tostring(meta.nationality) or '',
            phone = row.phone_number and tostring(row.phone_number) or nil,
            backstory = type(story) == 'string' and story ~= '' and story or nil,
            cash = tonumber(accounts.money) or 0,
            bank = tonumber(accounts.bank) or 0,
            job = {
                name = row.job,
                label = label,
                grade = grade,
                onDuty = true,
            },
            gang = nil,
            position = Kit.point(row.position),
            lastPlayed = tonumber(row.last_seen),
        }
    end

    local function waitPlayer(src, wanted)
        local deadline = GetGameTimer() + 15000
        repeat
            local player = ESX.GetPlayerFromId(src)
            if player and (wanted == nil or player.identifier == wanted) then return true end
            if not GetPlayerName(src) then return false end
            Wait(100)
        until GetGameTimer() >= deadline
        return false
    end

    function port.player(src)
        return ESX.GetPlayerFromId(tonumber(src))
    end

    function port.count(id)
        return tonumber(Db.scalar('SELECT COUNT(*) FROM users WHERE identifier = ?', { id }))
    end

    function port.list(src)
        local owner = license(src)
        if not owner then return {} end
        local rows = Db.query('SELECT * FROM users WHERE identifier LIKE ?', { PREFIX .. '%:' .. owner })
        local list = {}
        for _, row in ipairs(rows) do
            local slot, rowOwner = split(row.identifier)
            if slot and rowOwner == owner and tonumber(row.disabled) ~= 1 and row.disabled ~= true then
                list[#list + 1] = shapeEsx(row)
            end
        end
        table.sort(list, function(a, b) return a.slot < b.slot end)
        return list
    end

    function port.owns(src, id)
        local slot, owner = split(id)
        if not slot or owner ~= license(src) then return false end
        return port.count(id) == 1
    end

    function port.find(id)
        local row = Db.single('SELECT * FROM users WHERE identifier = ? LIMIT 1', { id })
        return row and shapeEsx(row) or nil
    end

    function port.skin(id)
        local row = Db.single('SELECT skin, sex FROM users WHERE identifier = ? LIMIT 1', { id })
        if not row then return nil end
        local skin = Kit.decode(row.skin, nil)
        if type(skin) ~= 'table' or next(skin) == nil then return nil end
        local sex = tonumber(skin.sex) == 1 and 'f' or (tonumber(skin.sex) == 0 and 'm') or (gender(row.sex) == 'female' and 'f' or 'm')
        return { model = MODELS[sex], skin = skin }
    end

    function port.active(src)
        local player = port.player(src)
        return player and player.identifier or nil
    end

    function port.position(src)
        local player = port.player(src)
        if not player or not player.identifier then return nil end
        return Kit.point(Db.scalar('SELECT position FROM users WHERE identifier = ? LIMIT 1', { player.identifier }))
    end

    function port.login(src, id)
        local slot = split(id)
        if not slot or ESX.GetPlayerFromIdentifier(id) then return false end
        TriggerEvent('esx:onPlayerJoined', src, PREFIX .. slot)
        return waitPlayer(src, id)
    end

    function port.create(src, data)
        local owner = license(src)
        local slot = tonumber(data.cid)
        if not owner or not slot then return false end
        local id = ('%s%s:%s'):format(PREFIX, slot, owner)
        if port.count(id) ~= 0 then return false end

        local info = data.charinfo or {}
        local year, month, day = tostring(info.birthdate or ''):match('^(%d+)-(%d+)-(%d+)$')
        TriggerEvent('esx:onPlayerJoined', src, PREFIX .. slot, {
            firstname = info.firstname,
            lastname = info.lastname,
            dateofbirth = year and ('%02d/%02d/%04d'):format(tonumber(day), tonumber(month), tonumber(year)) or info.birthdate,
            sex = info.gender == 1 and 'f' or 'm',
            height = 180,
        })
        if not waitPlayer(src, id) then return false end

        local player = port.player(src)
        if player and player.setMeta then
            if info.nationality and info.nationality ~= '' then player.setMeta('nationality', info.nationality) end
            if info.backstory then player.setMeta('backstory', info.backstory) end
        end
        return true
    end

    local function remove(id, force)
        local player = ESX.GetPlayerFromIdentifier(id)
        if player and not force then return false end
        if player then
            DropPlayer(player.source, 'An admin deleted the character which you are currently using')
            local deadline = GetGameTimer() + 5000
            repeat
                Wait(100)
                player = ESX.GetPlayerFromIdentifier(id)
            until not player or GetGameTimer() >= deadline
            if player then return false end
        end

        local queries = {}
        local rows = Db.query([[SELECT TABLE_NAME, COLUMN_NAME FROM information_schema.COLUMNS
            WHERE TABLE_SCHEMA = DATABASE() AND DATA_TYPE = 'varchar' AND COLUMN_NAME IN ('identifier', 'owner')]])
        for _, row in ipairs(rows) do
            local name, column = row.TABLE_NAME, row.COLUMN_NAME
            if type(name) == 'string' and name ~= 'users' and name:match('^[%w_]+$') and type(column) == 'string' then
                queries[#queries + 1] = { query = ('DELETE FROM `%s` WHERE `%s` = ?'):format(name, column), values = { id } }
            end
        end
        queries[#queries + 1] = { query = 'DELETE FROM `users` WHERE `identifier` = ?', values = { id } }

        if not Db.transaction(queries) then
            Log.fail(('ESX character cleanup transaction failed for %s; no deletion was confirmed'):format(id))
            return false
        end
        return true
    end

    function port.delete(_, id)
        return remove(id, false)
    end

    function port.forceDelete(id)
        return remove(id, true)
    end

    function port.logout(src)
        if not port.player(src) then return false end
        TriggerEvent('esx:playerLogout', src)
        local deadline = GetGameTimer() + 10000
        while ESX.GetPlayerFromId(src) and GetGameTimer() < deadline do Wait(100) end
        return ESX.GetPlayerFromId(src) == nil
    end

    function port.prepare()
        return true
    end

    AddEventHandler('esx:playerLoaded', function(src, player)
        local id = type(player) == 'table' and player.identifier
        if not src or type(id) ~= 'string' then return end
        TriggerEvent('solid-bridge:characterLoaded', src, id)
    end)

    AddEventHandler('esx:playerLogout', function(src)
        TriggerEvent('solid-bridge:characterUnloaded', tonumber(src))
    end)

    return port
end

local function unsupported()
    return {
        system = 'none',
        list = function() return {} end,
        owns = function() return false end,
        find = function() return nil end,
        skin = function() return nil end,
        active = function() return nil end,
        position = function() return nil end,
        login = function() return false end,
        create = function() return false end,
        delete = function() return false end,
        forceDelete = function() return false end,
        logout = function() return false end,
        prepare = function() return false end,
        count = function() return nil end,
    }
end

function Parts.characters(frameworkId, housing)
    local port
    local build = builders[frameworkId]

    if build then
        local ok, result = pcall(build)
        if ok and type(result) == 'table' then
            port = result
        else
            Log.fail(('could not read characters from %s: %s'):format(tostring(frameworkId), tostring(result)))
        end
    end

    port = port or unsupported()

    if port.system ~= 'none' and not Db.ready() then
        Log.warn('oxmysql is not running, character lists and skins are unavailable')
    end

    local function validId(id)
        return type(id) == 'string' and id ~= '' and #id <= 64
    end

    local api = {}
    local deleting = {}

    local function deleteConfirmed(id, action, ...)
        if deleting[id] then return false end
        deleting[id] = true
        local ok, result = pcall(function(...)
            if port.count(id) ~= 1 then return false end
            if action(...) == false then return false end
            local deadline = GetGameTimer() + 10000
            repeat
                local remaining = port.count(id)
                if remaining == 0 then return true end
                if remaining ~= 1 then return false end
                Wait(100)
            until GetGameTimer() >= deadline
            return false
        end, ...)
        deleting[id] = nil
        if not ok or result ~= true then
            Log.fail(('character %s deletion was not confirmed; check the framework and oxmysql errors%s'):format(id, ok and '' or (': ' .. tostring(result))))
            return false
        end
        return true
    end

    function api.system()
        return port.system
    end

    function api.list(src)
        src = tonumber(src)
        if not src then return {} end
        return Kit.safe(port.list, {}, src)
    end

    function api.owns(src, id)
        src = tonumber(src)
        if not src or not validId(id) then return false end
        return Kit.safe(port.owns, false, src, id) == true
    end

    function api.login(src, id)
        if not api.owns(src, id) then return false end
        if deleting[id] then return false end
        return Kit.safe(port.login, false, tonumber(src), id) == true
    end

    function api.create(src, info)
        src = tonumber(src)
        if not src or type(info) ~= 'table' then return false end

        local firstname, lastname = text(info.firstname, 32), text(info.lastname, 32)
        if firstname == '' or lastname == '' then return false end

        local slot = math.max(1, math.floor(tonumber(info.slot) or 1))
        local story = text(info.backstory, 1000)
        local data = {
            cid = slot,
            charinfo = {
                cid = slot,
                firstname = firstname,
                lastname = lastname,
                birthdate = text(info.birthdate, 16),
                gender = gender(info.gender) == 'female' and 1 or 0,
                nationality = text(info.nationality, 48),
                backstory = story ~= '' and story or nil,
            },
        }

        return Kit.safe(port.create, false, src, data) == true
    end

    function api.delete(src, id)
        if not api.owns(src, id) then return false end
        return deleteConfirmed(id, port.delete, tonumber(src), id)
    end

    function api.forceDelete(id)
        if not validId(id) then return false end
        return deleteConfirmed(id, port.forceDelete, id)
    end

    function api.logout(src)
        src = tonumber(src)
        if not src then return false end
        return Kit.safe(port.logout, false, src) == true
    end

    function api.find(id)
        if not validId(id) then return nil end
        return Kit.safe(port.find, nil, id)
    end

    function api.skin(id)
        if not validId(id) then return nil end
        return Kit.safe(port.skin, nil, id)
    end

    function api.active(src)
        src = tonumber(src)
        if not src then return nil end
        return Kit.safe(port.active, nil, src)
    end

    function api.position(src)
        src = tonumber(src)
        if not src then return nil end
        return Kit.safe(port.position, nil, src)
    end

    function api.prepare(src)
        src = tonumber(src)
        if not src then return false end
        Kit.safe(port.prepare, false, src)
        if housing then housing.prepare(src) end
        return true
    end

    return api
end
