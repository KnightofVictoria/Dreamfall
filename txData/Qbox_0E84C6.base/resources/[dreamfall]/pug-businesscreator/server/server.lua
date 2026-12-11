---------- [Locals] ----------
local tokens = {}
------------------------------

--========================
-- Seat occupancy tracking
--========================
local _pug_seat_occupants = {} -- [seatId] = src
local _pug_seat_by_player = {} -- [src] = seatId

local function _pug_sanitize_seat_id(seatId)
    seatId = tostring(seatId or "")
    seatId = seatId:gsub("[^%w_%-%:]", "")
    if seatId == "" or #seatId > 120 then
        return nil
    end
    return seatId
end

local function _pug_release_seat_for_source(src)
    local seatId = _pug_seat_by_player[src]
    if not seatId then return end
    if _pug_seat_occupants[seatId] == src then
        _pug_seat_occupants[seatId] = nil
    end
    _pug_seat_by_player[src] = nil
end

local function _pug_release_seat(seatId)
    local src = _pug_seat_occupants[seatId]
    if not src then return end
    _pug_seat_occupants[seatId] = nil
    if _pug_seat_by_player[src] == seatId then
        _pug_seat_by_player[src] = nil
    end
end

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessSeats:TryClaim', function(source, cb, seatId)
    local src = source
    seatId = _pug_sanitize_seat_id(seatId)
    if not seatId then
        cb(false, "invalid")
        return
    end

    local prevSeat = _pug_seat_by_player[src]
    if prevSeat and prevSeat ~= seatId then
        _pug_release_seat(prevSeat)
    end

    local occupant = _pug_seat_occupants[seatId]
    if occupant and occupant ~= src and GetPlayerName(occupant) ~= nil then
        cb(false, "occupied")
        return
    end

    _pug_seat_occupants[seatId] = src
    _pug_seat_by_player[src] = seatId
    cb(true)
end)

RegisterNetEvent('Pug:server:BusinessSeats:Release', function(seatId)
    local src = source
    seatId = _pug_sanitize_seat_id(seatId)
    if not seatId then return end

    if _pug_seat_occupants[seatId] == src then
        _pug_release_seat(seatId)
    else
        _pug_release_seat_for_source(src)
    end
end)

AddEventHandler('playerDropped', function()
    _pug_release_seat_for_source(source)
end)
------------------------------

---------- [Functions] ----------
local function PugServerTrim(value)
    return tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

PUG_ESX_CHARACTER_NAME_CACHE = PUG_ESX_CHARACTER_NAME_CACHE or {}

function PugGetESXCharacterName(identifier)
    identifier = PugServerTrim(identifier)
    if identifier == "" then return "" end
    if PUG_ESX_CHARACTER_NAME_CACHE[identifier] ~= nil then
        return PUG_ESX_CHARACTER_NAME_CACHE[identifier]
    end

    local function cache(name)
        name = PugServerTrim(name)
        PUG_ESX_CHARACTER_NAME_CACHE[identifier] = name
        return name
    end

    if not MySQL or not MySQL.query or type(MySQL.query.await) ~= "function" then
        return cache("")
    end

    local function query(sql)
        local ok, rows = pcall(function()
            return MySQL.query.await(sql, { identifier })
        end)
        if ok then return rows or {} end
        return {}
    end

    local rows = query("SELECT firstname, lastname FROM users WHERE identifier = ? LIMIT 1")
    local row = rows and rows[1] or nil
    local name = row and PugServerTrim(("%s %s"):format(row.firstname or "", row.lastname or "")) or ""
    if name ~= "" then return cache(name) end

    rows = query("SELECT name FROM users WHERE identifier = ? LIMIT 1")
    row = rows and rows[1] or nil
    name = row and PugServerTrim(row.name) or ""
    return cache(name)
end

local function PugGetFallbackIdentifier(src)
    src = tonumber(src)
    if not src then return "" end

    if type(GetPlayerIdentifierByType) == "function" then
        local license = GetPlayerIdentifierByType(src, "license")
        if PugServerTrim(license) ~= "" then
            return tostring(license)
        end
    end

    local identifiers = GetPlayerIdentifiers(src) or {}
    for _, identifier in ipairs(identifiers) do
        identifier = tostring(identifier or "")
        if identifier:find("license:", 1, true) == 1 then
            return identifier
        end
    end

    return tostring(identifiers[1] or "")
end

function PugGetESXPlayerFromSource(src)
    src = tonumber(src)
    if not src then return nil end
    local fallbackPlayer = nil

    local function isCallable(value)
        if type(value) == "function" then return true end
        if type(value) ~= "table" then return false end
        local metatable = getmetatable(value)
        return metatable ~= nil and type(metatable.__call) == "function"
    end

    local function choosePlayer(player)
        if type(player) ~= "table" then return nil end
        if isCallable(player.setJob) then return player end
        fallbackPlayer = fallbackPlayer or player
        return nil
    end

    local function tryGet(container, sourceValue)
        if not container or not isCallable(container.GetPlayerFromId) then return nil end

        local ok, player = pcall(function()
            return container.GetPlayerFromId(sourceValue)
        end)
        if ok then
            local chosen = choosePlayer(player)
            if chosen then return chosen end
        end

        ok, player = pcall(function()
            return container.GetPlayerFromId(container, sourceValue)
        end)
        if ok then
            local chosen = choosePlayer(player)
            if chosen then return chosen end
        end

        return nil
    end

    local function tryPlayerTable(container, sourceValue)
        if not container or type(container.Players) ~= "table" then return nil end
        return choosePlayer(container.Players[sourceValue]) or choosePlayer(container.Players[tostring(sourceValue)])
    end

    local function tryExtendedPlayers(container)
        if not container or not isCallable(container.GetExtendedPlayers) then return nil end

        local ok, players = pcall(function()
            return container.GetExtendedPlayers()
        end)
        if not ok then
            ok, players = pcall(function()
                return container.GetExtendedPlayers(container)
            end)
        end
        if not ok or type(players) ~= "table" then return nil end

        local fallbackIdentifier = PugServerTrim(PugGetFallbackIdentifier(src)):lower()
        local function playerIdentifier(player)
            if type(player) ~= "table" then return "" end
            if isCallable(player.getIdentifier) then
                local getOk, identifier = pcall(function()
                    return player.getIdentifier()
                end)
                if not getOk or PugServerTrim(identifier) == "" then
                    getOk, identifier = pcall(function()
                        return player.getIdentifier(player)
                    end)
                end
                if getOk then return PugServerTrim(identifier):lower() end
            end
            return PugServerTrim(player.identifier or player.license):lower()
        end

        for key, player in pairs(players) do
            if type(player) == "table" then
                local playerSource = tonumber(player.source or player.Source or player.src or player.playerId or player.serverId or player.id or key)
                if playerSource == src then
                    local chosen = choosePlayer(player)
                    if chosen then return chosen end
                end

                local identifier = playerIdentifier(player)
                if fallbackIdentifier ~= "" and identifier ~= "" and (identifier == fallbackIdentifier or identifier:find(fallbackIdentifier, 1, true)) then
                    local chosen = choosePlayer(player)
                    if chosen then return chosen end
                end
            end
        end

        return nil
    end

    local realPlayer = tryGet(FWork, src)
        or tryGet(FWork, tostring(src))
        or tryGet(ESX, src)
        or tryGet(ESX, tostring(src))
        or tryPlayerTable(FWork, src)
        or tryPlayerTable(ESX, src)
        or tryExtendedPlayers(FWork)
        or tryExtendedPlayers(ESX)

    return realPlayer or fallbackPlayer
end

function PugGetESXSource(player, fallback)
    local src = tonumber(fallback)
    if src then return src end
    if type(player) ~= "table" then return nil end

    return tonumber(player.source or player.Source or player.src or player.playerId or player.serverId or player.id)
end

local function PugGetESXIdentifier(player, src)
    if not player then return "" end

    if type(player.getIdentifier) == "function" then
        local ok, identifier = pcall(function()
            return player.getIdentifier()
        end)
        if (not ok or PugServerTrim(identifier) == "") then
            ok, identifier = pcall(function()
                return player.getIdentifier(player)
            end)
        end
        if ok and PugServerTrim(identifier) ~= "" then
            return tostring(identifier)
        end
    end

    local identifier = player.identifier or player.license
    if PugServerTrim(identifier) ~= "" then
        return tostring(identifier)
    end

    return PugGetFallbackIdentifier(src)
end

local function PugGetESXPlayerValue(player, key)
    if not player or key == nil then return nil end

    if type(player.get) == "function" then
        local ok, value = pcall(function()
            return player.get(key)
        end)
        if not ok or value == nil then
            ok, value = pcall(function()
                return player.get(player, key)
            end)
        end
        if ok and value ~= nil then
            return value
        end
    end

    return player[key]
end

local function PugGetESXJob(player)
    if not player then return {} end

    if type(player.getJob) == "function" then
        local ok, job = pcall(function()
            return player.getJob()
        end)
        if not ok or type(job) ~= "table" then
            ok, job = pcall(function()
                return player.getJob(player)
            end)
        end
        if ok and type(job) == "table" then
            return job
        end
    end

    return type(player.job) == "table" and player.job or {}
end

local function PugGetESXPlayerName(player, src, fallback)
    local identifier = PugServerTrim(PugGetESXIdentifier(player, src))
    local first = PugGetESXPlayerValue(player, "firstName") or PugGetESXPlayerValue(player, "firstname") or ""
    local last = PugGetESXPlayerValue(player, "lastName") or PugGetESXPlayerValue(player, "lastname") or ""
    local full = PugServerTrim(("%s %s"):format(first, last))
    if full ~= "" then return full end

    full = PugGetESXCharacterName(identifier)
    if full ~= "" then return full end

    local nativeName = PugServerTrim(GetPlayerName(tonumber(src) or -1))
    if type(player and player.getName) == "function" then
        local ok, name = pcall(function()
            return player.getName()
        end)
        if (not ok or PugServerTrim(name) == "") then
            ok, name = pcall(function()
                return player.getName(player)
            end)
        end
        name = PugServerTrim(name)
        if ok and name ~= "" and name ~= nativeName then
            return tostring(name)
        end
    end

    fallback = PugServerTrim(fallback)
    if fallback ~= "" then return fallback end
    if identifier ~= "" then return identifier end
    if nativeName ~= "" then return nativeName end
    return "Unknown"
end

local function PugSetESXPlayerJob(player, jobName, grade)
    local gradeLevel = tonumber(grade) or 0
    local jobKey = PugServerTrim(jobName):lower()
    if jobKey == "" then return false end

    if type(PugBusinessCreatorEnsureESXRuntimeJob) == "function" then
        PugBusinessCreatorEnsureESXRuntimeJob(jobKey, gradeLevel)
    end

    local source = PugGetESXSource(player)
    if not player or type(player.setJob) ~= "function" then
        if source and type(PugBusinessCreator_SetESXJobDirect) == "function" then
            return PugBusinessCreator_SetESXJobDirect(source, jobKey, gradeLevel) == true
        end
        return false
    end

    local function matches(target)
        local job = PugGetESXJob(target or player)
        return PugServerTrim(job.name):lower() == jobKey and (tonumber(job.grade) or 0) == gradeLevel
    end

    pcall(function()
        player.setJob(jobKey, gradeLevel)
    end)
    if matches() then return true end

    pcall(function()
        player.setJob(jobKey, tostring(gradeLevel))
    end)
    if matches() then return true end

    pcall(function()
        player.setJob(player, jobKey, gradeLevel)
    end)
    if matches() then return true end

    pcall(function()
        player.setJob(player, jobKey, tostring(gradeLevel))
    end)
    if matches() then return true end

    if source and type(PugBusinessCreator_SetESXJobDirect) == "function" then
        return PugBusinessCreator_SetESXJobDirect(source, jobKey, gradeLevel) == true
    end

    return matches()
end

local function PugGetOnlineSourceIds(extraSource)
    local sources = {}
    local seen = {}

    local function addSource(value)
        local src = nil

        if type(value) == "table" then
            src = tonumber(value.source or value.Source or value.src or value.playerId or value.id or (value.PlayerData and value.PlayerData.source))
        else
            src = tonumber(value)
        end

        if src and not seen[src] and GetPlayerName(src) ~= nil then
            seen[src] = true
            sources[#sources + 1] = src
        end
    end

    for _, playerId in ipairs(GetPlayers() or {}) do
        addSource(playerId)
    end

    local function addFromGetter(container, getterName)
        if not container or type(container[getterName]) ~= "function" then return end

        local ok, players = pcall(function()
            return container[getterName]()
        end)
        if not ok then
            ok, players = pcall(function()
                return container[getterName](container)
            end)
        end
        if not ok or type(players) ~= "table" then return end

        for key, player in pairs(players) do
            local before = #sources
            addSource(player)
            if #sources == before then
                addSource(key)
            end
        end
    end

    if Config.FrameworkFunctions and type(Config.FrameworkFunctions.GetPlayers) == "function" then
        local ok, players = pcall(Config.FrameworkFunctions.GetPlayers)
        if ok and type(players) == "table" then
            for key, player in pairs(players) do
                local before = #sources
                addSource(player)
                if #sources == before then
                    addSource(key)
                end
            end
        end
    end

    addFromGetter(FWork, "GetPlayers")
    addFromGetter(FWork, "GetExtendedPlayers")
    addFromGetter(ESX, "GetPlayers")
    addFromGetter(ESX, "GetExtendedPlayers")
    addSource(extraSource)

    return sources
end

function PugFindPlayersByItentifier(identifier, bool)
    identifier = PugServerTrim(identifier):lower()
    if identifier == "" then return nil end

    local players = PugGetOnlineSourceIds()
    for _, v in ipairs(players) do
        local playerIdentifier = ""
        if Framework == "ESX" then
            playerIdentifier = PugGetESXIdentifier(PugGetESXPlayerFromSource(v), v)
        elseif FWork and type(FWork.GetIdentifier) == "function" then
            playerIdentifier = FWork.GetIdentifier(v)
        end
        if PugServerTrim(playerIdentifier):lower() == identifier then
            if Config.Debug then
                print("player found:", v)
            end
            if bool then
                return v
            else
                if Framework == "ESX" then
                    local esxPlayer = PugGetESXPlayerFromSource(v)
                    if type(esxPlayer) == "table" and PugGetESXSource(esxPlayer) == nil then
                        esxPlayer.source = tonumber(v) or v
                    end
                    return esxPlayer
                end
                return FWork and FWork.GetPlayerFromId and FWork.GetPlayerFromId(v) or nil
            end
        end
    end
end
local function GetIdentifiers(source, idtype)
	local identifiers = GetPlayerIdentifiers(source)
	for _, identifier in pairs(identifiers) do
		if string.find(identifier, idtype) then
			return identifier
		end
	end
	return nil
end
local function GenerateNewToken(src)
    return tostring(math.random(10000000, 99999999)) .. ":" .. tostring(os.time())
end

local function IsBusinessCreatorJob(src, returnData)
    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if not Player or not Player.PlayerData or not Player.PlayerData.job then
        return false
    end

    local playerJob = tostring(Player.PlayerData.job.name or ""):lower()
    if playerJob == "" then return false end

    local result = MySQL.query.await('SELECT * FROM pug_businesses WHERE LOWER(job) = ?', { playerJob })
    if result and result[1] then
        if returnData then
            return true, result[1]
        end
        return true
    end

    return false
end

--========================
-- Feature payload helpers
--========================
local function _pug_num(v)
    v = tonumber(v)
    return v ~= nil and (v + 0.0) or nil
end

local function _pug_trim(v)
    if type(v) ~= "string" then return nil end
    v = v:gsub("^%s+", ""):gsub("%s+$", "")
    if v == "" then return nil end
    return v
end


local function _pug_vec3(v)
    if type(v) == "vector3" then
        return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0 }
    end
    if type(v) == "table" and v.x and v.y and v.z then
        local out = {
            x = _pug_num(v.x) or 0.0,
            y = _pug_num(v.y) or 0.0,
            z = _pug_num(v.z) or 0.0
        }
        if v.w ~= nil then out.w = _pug_num(v.w) or 0.0 end
        if v.heading ~= nil and out.w == nil then out.w = _pug_num(v.heading) or 0.0 end
        if v.nx ~= nil then out.nx = _pug_num(v.nx) end
        if v.ny ~= nil then out.ny = _pug_num(v.ny) end
        if v.nz ~= nil then out.nz = _pug_num(v.nz) end
        if v.surfaceOffset ~= nil then out.surfaceOffset = _pug_num(v.surfaceOffset) or 0.0 end
        if v.scale ~= nil then out.scale = _pug_num(v.scale) or 1.0 end
        return out
    end
    return nil
end

local function PugFeatureTargetVector(v)
    local vec = _pug_vec3(v)
    if vec then return vector3(vec.x, vec.y, vec.z) end

    if type(v) == "table" and type(v[1]) == "table" then
        vec = _pug_vec3(v[1])
        if vec then return vector3(vec.x, vec.y, vec.z) end
    end

    return nil
end

local PUG_TARGET_MERGE_DISTANCE = tonumber(Config and Config.TargetMergeDistance) or 0.7

local function PugDirectFeatureTargetCoords(v)
    if type(v) == "vector3" then
        return _pug_vec3(v)
    end
    if type(v) == "table" and v.x and v.y and v.z then
        return _pug_vec3(v)
    end
    return nil
end

local function PugFindNearbyFeatureTarget(entries, target, skipIndex)
    local targetCoords = PugDirectFeatureTargetCoords(target)
    if not targetCoords then return nil end

    local targetVec = vector3(targetCoords.x, targetCoords.y, targetCoords.z)
    local skipNumber = tonumber(skipIndex)

    for entryIndex, entry in pairs(entries or {}) do
        if (not skipNumber) or tonumber(entryIndex) ~= skipNumber then
            local entryTarget = type(entry) == "table" and PugDirectFeatureTargetCoords(entry.Target) or nil
            if entryTarget then
                local entryVec = vector3(entryTarget.x, entryTarget.y, entryTarget.z)
                if #(entryVec - targetVec) <= PUG_TARGET_MERGE_DISTANCE then
                    return entryTarget
                end
            end
        end
    end

    return nil
end

local PUG_FEATURE_MUTATION_LOCKS = {}

local function PugWithFeatureMutationLock(business, feature, cb)
    local key = ("%s:%s"):format(tostring(business or ""):lower(), tostring(feature or ""):lower())
    while PUG_FEATURE_MUTATION_LOCKS[key] do
        Wait(0)
    end

    PUG_FEATURE_MUTATION_LOCKS[key] = true
    local ok, err = pcall(cb)
    PUG_FEATURE_MUTATION_LOCKS[key] = nil

    if not ok then
        print(("[pug-businesscreator] Feature mutation failed for %s: %s"):format(key, tostring(err)))
    end
end

local function _pug_sanitize_coords(v)
    if type(v) == "vector3" then
        return _pug_vec3(v)
    end
    if type(v) == "table" and v.x and v.y and v.z then
        return _pug_vec3(v)
    end
    if type(v) == "table" then
        -- array of coords (e.g. polyzones)
        local hasNumeric = false
        for k, _ in pairs(v) do
            if type(k) == "number" then
                hasNumeric = true
                break
            end
        end
        if hasNumeric then
            local out = {}
            for _, pt in ipairs(v) do
                local vec = _pug_vec3(pt)
                if vec then out[#out + 1] = vec end
            end
            return out
        end
    end
    return v
end

local function _pug_sanitize_animation(anim)
    if type(anim) ~= "table" then return anim end
    return {
        AnimDict = anim.AnimDict,
        AnimAction = anim.AnimAction,
        IsScenario = anim.IsScenario and true or false,
        IsNetWorkedScene = anim.IsNetWorkedScene and true or false,
    }
end

local function _pug_normalize_supplies(raw)
    if type(raw) ~= "table" then return nil end

    -- New format: array of {item, amount, price}
    if raw[1] ~= nil and type(raw[1]) == "table" then
        local out = {}
        for _, entry in ipairs(raw) do
            local item = entry.item or entry.name or entry.Item or entry.Name
            local amount = tonumber(entry.amount or entry.Amount) or 1
            local price = tonumber(entry.price or entry.Price) or 1
            if type(item) == "string" and item ~= "" and item ~= "default" then
                out[#out + 1] = { item = item, amount = amount, price = price }
            end
        end
        return out
    end

    -- Old format: Supplies1/SuppliesAmount1/SuppliesPrice1
    local bySlot, maxSlot = {}, 0
    for k, v in pairs(raw) do
        if type(k) == "string" then
            local num = k:match("^Supplies(%d+)$")
            if num then
                local slot = tonumber(num)
                if slot then
                    local item = v
                    local amount = tonumber(raw["SuppliesAmount" .. num]) or 1
                    local price = tonumber(raw["SuppliesPrice" .. num]) or 1
                    if type(item) == "string" and item ~= "" and item ~= "default" then
                        bySlot[slot] = { item = item, amount = amount, price = price }
                        if slot > maxSlot then maxSlot = slot end
                    end
                end
            end
        end
    end

    local out = {}
    for i = 1, maxSlot do
        if bySlot[i] then out[#out + 1] = bySlot[i] end
    end
    return out
end

function PugNormalizeStockedData(raw)
    if type(raw) ~= "table" then return {} end

    local out = {}
    local function add_entry(entry)
        if type(entry) ~= "table" then return end

        local item = _pug_trim(entry.item or entry.name or entry.Item or entry.Name)
        if not item or item == "default" then return end

        local quantity = math.floor(tonumber(entry.quantity or entry.Quantity or entry.amount or entry.Amount) or 0)
        local cost = math.floor(tonumber(entry.cost or entry.Cost or entry.price or entry.Price) or 0)
        if quantity < 0 then quantity = 0 end
        if cost < 0 then cost = 0 end

        local row = {
            item = item,
            quantity = quantity,
            cost = cost,
        }

        if entry.MetaData ~= nil then
            row.MetaData = entry.MetaData
        elseif entry.metadata ~= nil then
            row.MetaData = entry.metadata
        end

        out[#out + 1] = row
    end

    if raw[1] ~= nil then
        for _, entry in ipairs(raw) do
            add_entry(entry)
        end
    else
        local keyed = {}
        for key, entry in pairs(raw) do
            if type(entry) == "table" then
                keyed[#keyed + 1] = {
                    key = key,
                    order = tonumber(tostring(key):match("(%d+)$")) or 999999,
                    entry = entry,
                }
            end
        end
        table.sort(keyed, function(a, b)
            if a.order ~= b.order then return a.order < b.order end
            return tostring(a.key) < tostring(b.key)
        end)
        for _, row in ipairs(keyed) do
            add_entry(row.entry)
        end
    end

    return out
end

local function _pug_normalize_required_items(raw)
    if type(raw) ~= "table" then return {} end

    -- New format: array of {item, amount}
    if raw[1] ~= nil and type(raw[1]) == "table" then
        local out = {}
        for _, entry in ipairs(raw) do
            local item = entry.item or entry.name or entry.Item or entry.Name
            local amount = tonumber(entry.amount or entry.Amount) or 1
            if type(item) == "string" and item ~= "" and item ~= "default" then
                out[#out + 1] = { item = item, amount = amount }
            end
        end
        return out
    end

    -- Old format: required1/requiredAmount1/etc
    local bySlot, maxSlot = {}, 0
    for k, v in pairs(raw) do
        if type(k) == "string" then
            local num = k:match("^required(%d+)$")
            if num then
                local slot = tonumber(num)
                if slot then
                    local item = v
                    local amount = tonumber(raw["requiredAmount" .. num]) or 1
                    if type(item) == "string" and item ~= "" and item ~= "default" then
                        bySlot[slot] = { item = item, amount = amount }
                        if slot > maxSlot then maxSlot = slot end
                    end
                end
            end
        end
    end

    local out = {}
    for i = 1, maxSlot do
        if bySlot[i] then out[#out + 1] = bySlot[i] end
    end
    return out
end

local function _pug_boolish(value)
    if value == true then return true end
    local str = tostring(value or ""):lower()
    return str == "true" or str == "1" or str == "yes" or str == "on"
end

local function _pug_normalize_garage_settings(raw)
    if type(raw) ~= "table" then return nil end

    local out = {}
    if _pug_boolish(raw.MaxPerformance or raw.maxPerformance) then
        out.MaxPerformance = true
    end
    if _pug_boolish(raw.MaxCosmetics or raw.maxCosmetics or raw.MaxCosmetic or raw.maxCosmetic) then
        out.MaxCosmetics = true
    end
    if _pug_boolish(raw.BulletproofTires or raw.bulletproofTires) then
        out.BulletproofTires = true
    end
    if _pug_boolish(raw.AllExtras or raw.allExtras) then
        out.AllExtras = true
    end
    if _pug_boolish(raw.WarpToVehicle or raw.warpToVehicle) then
        out.WarpToVehicle = true
    end

    local livery = tonumber(raw.Livery or raw.livery)
    if livery and livery >= 0 then
        out.Livery = math.floor(livery)
    end

    if next(out) == nil then return nil end
    return out
end

local function _pug_normalize_garage_menu_option(raw)
    local out = {}

    if type(raw) == "table" then
        for _, vehicle in ipairs(raw) do
            local model = _pug_trim(vehicle)
            if model then
                out[#out + 1] = model
            end
        end
    else
        local model = _pug_trim(raw)
        if model then
            out[#out + 1] = model
        end
    end

    if #out < 1 then return nil end
    return out
end

function PugSanitizeFeaturePayload(feature, data)
    if type(data) ~= "table" then return {} end

    local out = {}
    for k, v in pairs(data) do
        if k ~= "Business" and k ~= "Feature" then
            out[k] = v
        end
    end

    if out.Target then out.Target = _pug_sanitize_coords(out.Target) end
    if out.PedCoords then out.PedCoords = _pug_sanitize_coords(out.PedCoords) end
    if out.SecondCoords then out.SecondCoords = _pug_sanitize_coords(out.SecondCoords) end

    if out.Animation then out.Animation = _pug_sanitize_animation(out.Animation) end

    -- High-impact payload reductions
    if feature == "supplies" and out.SuppliesData then
        out.SuppliesData = _pug_normalize_supplies(out.SuppliesData) or {}
    end

    if feature == "orders" then
        out.OrderData = _pug_normalize_supplies(out.OrderData or out.SuppliesData or {}) or {}
        out.SuppliesData = nil
        if out.PickupCoords then out.PickupCoords = _pug_sanitize_coords(out.PickupCoords) end
        local pickupHeading = tonumber(out.PickupHeading)
        out.PickupHeading = pickupHeading
        out.PickupProp = _pug_trim(out.PickupProp) or (Config and Config.OrdersBoxProp) or "prop_cs_cardbox_01"
        out.PickupExactPlacement = _pug_boolish(out.PickupExactPlacement or out.PickupExact or out.ExactPlacement)
    end

    if feature == "stocking" then
        out.OfflinePurchasesOnly = _pug_boolish(out.OfflinePurchasesOnly) and true or nil
        if out.StockedData ~= nil then
            out.StockedData = PugNormalizeStockedData(out.StockedData)
        end
    end

    if feature == "npcorders" then
        local deliveryLocations = {}
        if type(out.DeliveryLocations) == "table" then
            for _, loc in ipairs(out.DeliveryLocations) do
                local coords = _pug_sanitize_coords(loc and (loc.coords or loc.Coords or loc))
                if coords then
                    deliveryLocations[#deliveryLocations + 1] = {
                        coords = coords,
                        heading = tonumber(loc.heading or loc.Heading) or 0.0,
                        model = _pug_trim(loc.model or loc.Model),
                    }
                end
            end
        end
        out.DeliveryLocations = deliveryLocations
    end

    if feature == "cookstations" and type(out.CookStationData) == "table" then
        local sanitized = {}
        for _, recipe in ipairs(out.CookStationData) do
            if type(recipe) == "table" then
                local req = recipe.RequiredItems or recipe.RequiredItemToCraftIt
                sanitized[#sanitized + 1] = {
                    MainIngredientItem = recipe.MainIngredientItem,
                    AmountCanCraft = tonumber(recipe.AmountCanCraft) or 1,
                    Duration = tonumber(recipe.Duration) or nil,
                    Metadata = recipe.Metadata or nil,
                    RequiredItems = _pug_normalize_required_items(req),
                }
            end
        end
        out.CookStationData = sanitized
    end

    if feature == "cookstations" then
        out.CookStationPreset = _pug_trim(out.CookStationPreset)
        local presetHeading = tonumber(out.CookStationPresetHeading)
        out.CookStationPresetHeading = presetHeading
        if out.CookStationPresetCoords then
            out.CookStationPresetCoords = _pug_sanitize_coords(out.CookStationPresetCoords)
        end
    end

    if feature == "garage" then
        out.GarageSettings = _pug_normalize_garage_settings(out.GarageSettings)
        if out.MenuOption ~= nil then
            out.MenuOption = _pug_normalize_garage_menu_option(out.MenuOption)
        end
    end

    if feature == "props" then
        local exact = out.ExactPlacement
        local exactText = tostring(exact or ""):lower()
        out.ExactPlacement = (exact == true or exactText == "true" or exactText == "1" or exactText == "yes") and true or nil
    end

    if feature == "advertiseboard" then
        local url = _pug_trim(out.UrlLink)
        out.UrlLink = url or "none"
    end

    if feature == "whiteboard" then
        local url = _pug_trim(out.UrlLink)
        out.UrlLink = url or "none"
        out.Prop = _pug_trim(out.Prop or out.Animation) or out.Prop
    end

    if feature == "elevator" then
        out.ElevatorName = _pug_trim(out.ElevatorName)
        out.ElevatorGroup = _pug_trim(out.ElevatorGroup or out.GroupId or out.Group)
        out.GroupId = nil
        out.Group = nil
        out.SourceDisplayName = _pug_trim(out.SourceDisplayName)

        local targetHeading = tonumber(out.TargetHeading)
        if targetHeading ~= nil then out.TargetHeading = targetHeading else out.TargetHeading = nil end

        local secondHeading = tonumber(out.SecondHeading)
        if secondHeading ~= nil then out.SecondHeading = secondHeading else out.SecondHeading = nil end
    end

    -- Optional per-location UI overrides (stored only if set)
    out.DisplayName = _pug_trim(out.DisplayName)
    out.TargetLabel = _pug_trim(out.TargetLabel)
    out.TargetIcon = _pug_trim(out.TargetIcon)

    if out.TargetPublic == true then
        out.TargetPublic = true
    else
        out.TargetPublic = nil
    end
    if out.TargetLockToJob == true then
        out.TargetLockToJob = true
    else
        out.TargetLockToJob = nil
    end
    if out.TargetBossOnly == true then
        out.TargetBossOnly = true
        out.TargetLockToJob = true
        out.TargetPublic = nil
    else
        out.TargetBossOnly = nil
    end
    if out.TargetPublic == true then
        out.TargetLockToJob = nil
    end

    if out.TeleportToAnim ~= nil then
        if out.TeleportToAnim == false then
            out.TeleportToAnim = false
        else
            out.TeleportToAnim = nil
        end
    end

    local dist = tonumber(out.TargetDistance)
    if dist and dist > 0 then out.TargetDistance = dist else out.TargetDistance = nil end
    local rad = tonumber(out.TargetRadius)
    if rad and rad > 0 then out.TargetRadius = rad else out.TargetRadius = nil end

    if out.Heading ~= nil then
        local h = tonumber(out.Heading)
        out.Heading = h ~= nil and h or out.Heading
    end

    if feature == "buybusiness" then
        local p = tonumber(out.Price or out.price or out.Cost or out.cost) or 0
        if p < 0 then p = 0 end
        out.Price = math.floor(p)
        out.price = nil
        out.Cost = nil
        out.cost = nil
    end

    return out
end

function BanBusinessPlayer(src)
    -- MySQL.Async.insert('INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)', {
    --     GetPlayerName(src),
    --     GetIdentifiers(src, 'license'),
    --     GetIdentifiers(src, 'discord'),
    --     GetIdentifiers(src, 'ip'),
    --     "BANNED BY PUG | Reach out to staff to appeal. - Tell them to reach out to pug with the ban message. USING A LUA INJECTION MENU.",
    --     2145913200,
    --     'Business'
    -- })
    -- DropPlayer(src, "BANNED BY PUG | Reach out to staff to appeal. - Tell them to reach out to pug with the ban message. USING A LUA INJECTION MENU.")
    print("Player with the ID:"..src.." is attempting to inject into business creator")
end
function HasPermission(source)
    -- ESX Framework check
    if Framework == 'ESX' then
        local player = FWork.GetPlayerFromId(source)
        if not player then return false end

        local playerGroup = player.getGroup()
        for _, role in ipairs(Config.AllowedRoles) do
            if playerGroup == role then
                return true
            end
        end

        local identifier = player.getIdentifier and player.getIdentifier() or (player.identifier or player.PlayerData and player.PlayerData.citizenid)
        if identifier then
            for _, cid in ipairs(Config.AccessGranted or {}) do
                if tostring(identifier) == tostring(cid) then
                    return true
                end
            end
        end

    else
        local playerPerm = FWork.Functions.GetPermission(source)
        for _, role in ipairs(Config.AllowedRoles) do
            if FWork.Functions.HasPermission(source, role)
                or IsPlayerAceAllowed(source, 'command')
                or (type(playerPerm) == 'string' and playerPerm == role)
                or (type(playerPerm) == 'table' and playerPerm[role])
            then
                return true
            end
        end

        local player = FWork.Functions.GetPlayer(source)
        if player and player.PlayerData and player.PlayerData.citizenid then
            for _, cid in ipairs(Config.AccessGranted or {}) do
                if tostring(player.PlayerData.citizenid) == tostring(cid) then
                    return true
                end
            end
        end
    end

    for _, role in ipairs(Config.AllowedRoles) do
        if IsPlayerAceAllowed(source, role) then
            return true
        end
    end

    return false
end



------------------------------

---------- [Events] ----------

-- Framework jobs are the source of truth for the tablet business list.
local function PugCollectFrameworkJobs()
    local jobs = {}
    local seen = {}

    local function addJob(name, label)
        if type(name) ~= "string" then return end
        name = tostring(name)
        local key = name:lower()
        if seen[key] then return end
        seen[key] = true
        jobs[#jobs + 1] = { name = name, label = label or name }
    end

    if Framework == "QBCore" then
        local sharedJobs = {}
        if FWork and FWork.Shared and type(FWork.Shared.Jobs) == "table" then
            sharedJobs = FWork.Shared.Jobs
        elseif type(QBShared) == "table" and type(QBShared.Jobs) == "table" then
            sharedJobs = QBShared.Jobs
        end

        for name, job in pairs(sharedJobs) do
            if type(name) == "string" then
                local label = (type(job) == "table" and job.label) or name
                addJob(name, label)
            end
        end
    elseif Framework == "ESX" then
        if FWork and type(FWork.GetJobs) == "function" then
            local esxJobs = FWork.GetJobs()
            if type(esxJobs) == "table" then
                for k, v in pairs(esxJobs) do
                    if type(v) == "table" then
                        local name = v.name or k
                        if type(name) == "string" then
                            addJob(name, v.label or name)
                        end
                    end
                end
            end
        end

        local rows = MySQL.query.await('SELECT name, label FROM jobs', {})
        for _, row in pairs(rows or {}) do
            if row and row.name then
                addJob(tostring(row.name), row.label or tostring(row.name))
            end
        end
    end

    table.sort(jobs, function(a, b)
        return tostring(a.label or a.name) < tostring(b.label or b.name)
    end)

    return jobs
end

local PUG_BUSINESS_JSON_FIELDS = {
    "registers",
    "cookstations",
    "trays",
    "storage",
    "supplies",
    "seats",
    "trashcans",
    "blip",
    "duty",
    "bossmenu",
    "locker",
    "animations",
    "props",
    "peds",
    "zone",
    "whiteboard",
    "items",
    "createditems",
    "garage",
    "stocking",
    "orders",
    "npcorders",
    "customerorders",
    "clothing",
    "elevator",
    "application",
    "buybusiness",
    "menuimage",
    "advertiseboard",
}

local function PugNormalizeBusinessJobName(jobName)
    jobName = _pug_trim(tostring(jobName or ""))
    if not jobName then return nil end
    jobName = jobName:lower():gsub("%s+", "_"):gsub("[^%w_%-]", "")
    if jobName == "" or #jobName > 50 then return nil end
    return jobName
end

local function PugBusinessLabelFromJob(jobName)
    local label = {}
    for part in tostring(jobName or ""):gmatch("[^_%-%s]+") do
        label[#label + 1] = part:sub(1, 1):upper() .. part:sub(2)
    end
    return (#label > 0 and table.concat(label, " ")) or tostring(jobName or "")
end

local PUG_CREATED_JOBS_TABLE = "pug_businesscreator_created_jobs"
local PugCreatedJobsTableReady = false
local PugRuntimeCreatedFrameworkJobs = {}

local function PugEnsureCreatedJobsTable()
    if PugCreatedJobsTableReady then return true end

    local ok = pcall(function()
        MySQL.query.await(([[
            CREATE TABLE IF NOT EXISTS `%s` (
                `job` varchar(50) NOT NULL,
                `framework` varchar(20) DEFAULT NULL,
                `created_at` bigint DEFAULT NULL,
                PRIMARY KEY (`job`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]]):format(PUG_CREATED_JOBS_TABLE), {})
    end)

    PugCreatedJobsTableReady = ok == true
    return PugCreatedJobsTableReady
end

local function PugMarkFrameworkJobCreatedByMenu(jobName)
    jobName = PugNormalizeBusinessJobName(jobName)
    if not jobName then return end

    PugRuntimeCreatedFrameworkJobs[jobName:lower()] = true

    if not PugEnsureCreatedJobsTable() then return end
    pcall(function()
        MySQL.insert.await(("INSERT IGNORE INTO `%s` (job, framework, created_at) VALUES (?, ?, ?)"):format(PUG_CREATED_JOBS_TABLE), {
            jobName,
            tostring(Framework or ""),
            os.time()
        })
    end)
end

local function PugUnmarkFrameworkJobCreatedByMenu(jobName)
    jobName = PugNormalizeBusinessJobName(jobName)
    if not jobName then return end

    PugRuntimeCreatedFrameworkJobs[jobName:lower()] = nil

    if not PugEnsureCreatedJobsTable() then return end
    pcall(function()
        MySQL.update.await(("DELETE FROM `%s` WHERE LOWER(job) = ?"):format(PUG_CREATED_JOBS_TABLE), { jobName:lower() })
    end)
end

local function PugWasFrameworkJobCreatedByMenu(jobName)
    jobName = PugNormalizeBusinessJobName(jobName)
    if not jobName then return false end
    if PugRuntimeCreatedFrameworkJobs[jobName:lower()] then return true end

    if not PugEnsureCreatedJobsTable() then return false end
    local ok, rows = pcall(function()
        return MySQL.query.await(("SELECT job FROM `%s` WHERE LOWER(job) = ? LIMIT 1"):format(PUG_CREATED_JOBS_TABLE), { jobName:lower() })
    end)

    return ok and rows and rows[1] ~= nil
end

local function PugGetQBCoreResourceCandidates()
    local candidates = {}
    local seen = {}
    local function add(resource)
        resource = _pug_trim(tostring(resource or ""))
        if resource and not seen[resource] then
            seen[resource] = true
            candidates[#candidates + 1] = resource
        end
    end

    add(Config.CoreName)
    add("qb-core")
    add("prime-core")
    add("qbx_core")
    return candidates
end

local function PugGetStartedQBCoreResource()
    for _, resource in ipairs(PugGetQBCoreResourceCandidates()) do
        if GetResourceState(resource) == "started" then
            return resource
        end
    end
    return Config.CoreName or "qb-core"
end

function PugApplyQBCoreGradeAliases(jobData)
    if type(jobData) ~= "table" or type(jobData.grades) ~= "table" then return jobData end

    local aliases = {}
    for key, grade in pairs(jobData.grades) do
        if type(grade) == "table" then
            local level = tonumber(key) or tonumber(grade.level or grade.grade)
            if level then
                aliases[level] = grade
                aliases[tostring(level)] = grade
            end
        end
    end

    for key, grade in pairs(aliases) do
        jobData.grades[key] = grade
    end

    return jobData
end

function PugRegisterQboxJob(jobName, jobData)
    if GetResourceState("qbx_core") ~= "started" then return false end

    jobName = PugServerTrim(tostring(jobName or "")):lower()
    if jobName == "" or type(jobData) ~= "table" then return false end

    jobData = PugApplyQBCoreGradeAliases(jobData)

    local ok, success, message = pcall(function()
        return exports["qbx_core"]:CreateJob(jobName, jobData, false)
    end)
    if ok and success ~= false then
        return true
    end

    if Config.Debug then
        print(("[pug-businesscreator] Failed to register Qbox job '%s': %s"):format(jobName, tostring(message or success)))
    end
    return false
end

local function PugBuildQBCoreJobData(jobName, label)
    return PugApplyQBCoreGradeAliases({
        label = label or PugBusinessLabelFromJob(jobName),
        defaultDuty = true,
        offDutyPay = false,
        pugBusinessCreator = true,
        grades = {
            ["0"] = { name = "Employee", payment = 50 },
            ["1"] = { name = "Manager", payment = 75 },
            ["2"] = { name = "Boss", isboss = true, bankAuth = true, payment = 100 },
        },
    })
end

local function PugGetRuntimeQBCoreJob(jobName)
    if FWork and FWork.Shared and type(FWork.Shared.Jobs) == "table" and FWork.Shared.Jobs[jobName] then
        return FWork.Shared.Jobs[jobName]
    end
    if type(QBCore) == "table" and QBCore.Shared and type(QBCore.Shared.Jobs) == "table" and QBCore.Shared.Jobs[jobName] then
        return QBCore.Shared.Jobs[jobName]
    end
    if type(QBShared) == "table" and type(QBShared.Jobs) == "table" and QBShared.Jobs[jobName] then
        return QBShared.Jobs[jobName]
    end
    return nil
end

local function PugSetRuntimeQBCoreJob(jobName, jobData)
    jobData = PugApplyQBCoreGradeAliases(jobData)
    PugRegisterQboxJob(jobName, jobData)

    local core = PugGetStartedQBCoreResource()
    if core and GetResourceState(core) == "started" then
        local ok, success = pcall(function()
            return exports[core]:UpdateJob(jobName, jobData)
        end)
        if not ok or success ~= true then
            pcall(function()
                return exports[core]:AddJob(jobName, jobData)
            end)
        end
    end

    if FWork and FWork.Shared and type(FWork.Shared.Jobs) == "table" then
        FWork.Shared.Jobs[jobName] = jobData
    end
    if type(QBCore) == "table" and QBCore.Shared and type(QBCore.Shared.Jobs) == "table" then
        QBCore.Shared.Jobs[jobName] = jobData
    end
    if type(QBShared) == "table" and type(QBShared.Jobs) == "table" then
        QBShared.Jobs[jobName] = jobData
    end
end

local function PugQBCoreGradeMatches(grade, name, payment, isBoss)
    if type(grade) ~= "table" then return false end
    if tostring(grade.name or ""):lower() ~= tostring(name or ""):lower() then return false end
    if tonumber(grade.payment or 0) ~= tonumber(payment or 0) then return false end
    if isBoss then
        return grade.isboss == true
    end
    return grade.isboss ~= true
end

local function PugIsBusinessCreatorQBCoreJob(jobName)
    local job = PugGetRuntimeQBCoreJob(jobName)
    if type(job) ~= "table" then return false end
    if job.pugBusinessCreator == true then return true end

    local grades = job.grades or {}
    local grade0 = grades["0"] or grades[0]
    local grade1 = grades["1"] or grades[1]
    local grade2 = grades["2"] or grades[2]

    return tostring(job.label or "") == PugBusinessLabelFromJob(jobName)
        and job.defaultDuty == true
        and job.offDutyPay == false
        and PugQBCoreGradeMatches(grade0, "Employee", 50, false)
        and PugQBCoreGradeMatches(grade1, "Manager", 75, false)
        and PugQBCoreGradeMatches(grade2, "Boss", 100, true)
end

local function PugRemoveRuntimeQBCoreJob(jobName)
    jobName = PugNormalizeBusinessJobName(jobName)
    if not jobName then return false end

    local core = PugGetStartedQBCoreResource()
    pcall(function()
        return exports[core]:RemoveJob(jobName)
    end)

    if FWork and FWork.Shared and type(FWork.Shared.Jobs) == "table" then
        FWork.Shared.Jobs[jobName] = nil
    end
    if type(QBCore) == "table" and QBCore.Shared and type(QBCore.Shared.Jobs) == "table" then
        QBCore.Shared.Jobs[jobName] = nil
    end
    if type(QBShared) == "table" and type(QBShared.Jobs) == "table" then
        QBShared.Jobs[jobName] = nil
    end

    TriggerClientEvent("QBCore:Client:OnSharedUpdate", -1, "Jobs", jobName, nil)
    TriggerEvent("QBCore:Server:UpdateObject")
    return true
end

local function PugCreateQBCoreJob(jobName, label)
    local jobData = PugBuildQBCoreJobData(jobName, label)

    local existingJob = PugGetRuntimeQBCoreJob(jobName)
    if existingJob then
        PugSetRuntimeQBCoreJob(jobName, existingJob)
        return true, "exists"
    end

    local core = PugGetStartedQBCoreResource()
    local _, _, message = pcall(function()
        return exports[core]:AddJob(jobName, jobData)
    end)

    PugSetRuntimeQBCoreJob(jobName, jobData)
    TriggerClientEvent("QBCore:Client:OnSharedUpdate", -1, "Jobs", jobName, jobData)
    TriggerEvent("QBCore:Server:UpdateObject")

    return true, (message == "job_exists" and "exists" or "created")
end

local function PugMysqlColumns(tableName)
    local ok, rows = pcall(function()
        return MySQL.query.await(("SHOW COLUMNS FROM `%s`"):format(tableName), {})
    end)
    if not ok or not rows then return {} end

    local columns = {}
    for _, row in pairs(rows) do
        if row and row.Field then
            columns[row.Field] = true
        end
    end
    return columns
end

local function PugMysqlInsertExistingColumns(tableName, columns, values)
    local fields = {}
    local placeholders = {}
    local params = {}

    for field, value in pairs(values) do
        if columns[field] then
            fields[#fields + 1] = ("`%s`"):format(field)
            placeholders[#placeholders + 1] = "?"
            params[#params + 1] = value
        end
    end

    if #fields == 0 then
        return false, "No matching columns found."
    end

    local ok, result = pcall(function()
        return MySQL.insert.await(("INSERT INTO `%s` (%s) VALUES (%s)"):format(tableName, table.concat(fields, ","), table.concat(placeholders, ",")), params)
    end)
    if not ok then
        print(("[pug-businesscreator] Failed to insert into %s: %s"):format(tostring(tableName), tostring(result)))
        return false, tostring(result)
    end

    return true, result
end

local function PugRefreshESXJobs(jobName, label)
    if jobName then
        jobName = PugServerTrim(jobName):lower()
    end
    local refreshed = false
    local seen = {}

    local function tryRefresh(container)
        if not container or seen[container] or type(container.RefreshJobs) ~= "function" then return end
        seen[container] = true
        local ok = pcall(function()
            container.RefreshJobs()
        end)
        if not ok then
            ok = pcall(function()
                container.RefreshJobs(container)
            end)
        end
        refreshed = refreshed or ok == true
    end

    tryRefresh(FWork)
    tryRefresh(ESX)

    local function ensureRuntimeJob(container)
        if not container or type(container.Jobs) ~= "table" or not jobName then return end
        container.Jobs[jobName] = container.Jobs[jobName] or {
            name = jobName,
            label = label or PugBusinessLabelFromJob(jobName),
            type = "civ",
            whitelisted = false,
            grades = {},
        }
        container.Jobs[jobName].grades = container.Jobs[jobName].grades or {}
        container.Jobs[jobName].grades["0"] = container.Jobs[jobName].grades["0"] or { grade = 0, name = "employee", label = "Employee", salary = 50, skin_male = {}, skin_female = {} }
        container.Jobs[jobName].grades["1"] = container.Jobs[jobName].grades["1"] or { grade = 1, name = (Config.BuiltInBossMenu and Config.BuiltInBossMenu.ESXBossGradeName) or "boss", label = "Boss", salary = 100, skin_male = {}, skin_female = {} }
    end

    if not refreshed or jobName then
        ensureRuntimeJob(FWork)
        ensureRuntimeJob(ESX)
    end
end

local function PugEnsureESXSociety(jobName, label)
    if GetResourceState("esx_society") ~= "started" or GetResourceState("esx_addonaccount") ~= "started" then
        return
    end

    local ok, err = pcall(function()
        local account = "society_" .. tostring(jobName)
        local exists = MySQL.query.await("SELECT name FROM addon_account WHERE name = ? LIMIT 1", { account })
        if not exists or not exists[1] then
            MySQL.insert.await("INSERT INTO addon_account (name, label, shared) VALUES (?, ?, ?)", { account, label or jobName, 1 })
        end

        TriggerEvent("esx_society:registerSociety", tostring(jobName), tostring(label or jobName), account, account, account, { type = "public" })
    end)
    if not ok then
        print(("[pug-businesscreator] Failed to ensure ESX society for %s: %s"):format(tostring(jobName), tostring(err)))
    end
end

local function PugCreateESXJob(jobName, label)
    jobName = PugServerTrim(jobName):lower()
    label = label or PugBusinessLabelFromJob(jobName)
    local exists = MySQL.query.await("SELECT name FROM jobs WHERE LOWER(name) = ? LIMIT 1", { jobName:lower() })
    local existedBefore = exists and exists[1] ~= nil
    if not existedBefore then
        local jobColumns = PugMysqlColumns("jobs")
        local inserted, insertErr = PugMysqlInsertExistingColumns("jobs", jobColumns, {
            name = jobName,
            label = label,
            type = "civ",
            whitelisted = 0,
        })
        if not inserted then
            return false, ("Failed to insert ESX job into jobs table: %s"):format(tostring(insertErr or "unknown error"))
        end
    end

    exists = MySQL.query.await("SELECT name FROM jobs WHERE LOWER(name) = ? LIMIT 1", { jobName:lower() })
    if not exists or not exists[1] then
        return false, "Failed to verify ESX job in jobs table after insert."
    end

    local gradeRows = MySQL.query.await("SELECT grade FROM job_grades WHERE job_name = ? LIMIT 1", { jobName })
    if not gradeRows or not gradeRows[1] then
        local gradeColumns = PugMysqlColumns("job_grades")
        local bossGrade = (Config.BuiltInBossMenu and Config.BuiltInBossMenu.ESXBossGradeName) or "boss"
        local employeeInserted, employeeErr = PugMysqlInsertExistingColumns("job_grades", gradeColumns, {
            job_name = jobName,
            grade = 0,
            name = "employee",
            label = "Employee",
            salary = 50,
            skin_male = "{}",
            skin_female = "{}",
        })
        if not employeeInserted then
            return false, ("Failed to insert ESX employee grade: %s"):format(tostring(employeeErr or "unknown error"))
        end

        local bossInserted, bossErr = PugMysqlInsertExistingColumns("job_grades", gradeColumns, {
            job_name = jobName,
            grade = 1,
            name = bossGrade,
            label = "Boss",
            salary = 100,
            skin_male = "{}",
            skin_female = "{}",
        })
        if not bossInserted then
            return false, ("Failed to insert ESX boss grade: %s"):format(tostring(bossErr or "unknown error"))
        end
    end

    gradeRows = MySQL.query.await("SELECT grade FROM job_grades WHERE job_name = ? LIMIT 1", { jobName })
    if not gradeRows or not gradeRows[1] then
        return false, "Failed to verify ESX job grades after insert."
    end

    PugEnsureESXSociety(jobName, label)
    PugRefreshESXJobs(jobName, label)
    return true, (existedBefore and "exists" or "created")
end

local function PugCreateFrameworkJob(jobName, label)
    if Framework == "QBCore" then
        return PugCreateQBCoreJob(jobName, label)
    elseif Framework == "ESX" then
        return PugCreateESXJob(jobName, label)
    end
    return false, "Unsupported framework"
end

local function PugRestoreBusinessFrameworkJobs()
    if Framework ~= "QBCore" and Framework ~= "ESX" then return end

    local rows = MySQL.query.await("SELECT job FROM pug_businesses", {}) or {}
    if not rows[1] then return end

    local restored = 0
    local seen = {}

    for _, row in pairs(rows) do
        local jobName = PugNormalizeBusinessJobName(row and row.job)
        if jobName and not seen[jobName:lower()] then
            seen[jobName:lower()] = true

            local ok, status = PugCreateFrameworkJob(jobName, PugBusinessLabelFromJob(jobName))
            if ok then
                if status ~= "exists" then
                    restored = restored + 1
                    PugMarkFrameworkJobCreatedByMenu(jobName)
                end

                if type(PugBossMenu_EnsureSocietyAccount) == "function" then
                    pcall(function()
                        PugBossMenu_EnsureSocietyAccount(jobName, false)
                    end)
                end

                if Framework == "QBCore" and type(PugBossMenu_ApplySavedQBCoreGrades) == "function" then
                    pcall(function()
                        PugBossMenu_ApplySavedQBCoreGrades(jobName)
                    end)
                end
            else
                print(("[pug-businesscreator] Failed to restore framework job '%s': %s"):format(jobName, tostring(status)))
            end

            Wait(0)
        end
    end

    if restored > 0 then
        print(("[pug-businesscreator] Restored %s saved business framework job(s) from the database."):format(restored))
    end
end

local function PugRemoveCreatedFrameworkJob(jobName)
    jobName = PugNormalizeBusinessJobName(jobName)
    if not jobName then return false end

    local shouldRemove = PugWasFrameworkJobCreatedByMenu(jobName)

    if Framework == "QBCore" then
        shouldRemove = shouldRemove or PugIsBusinessCreatorQBCoreJob(jobName)
        if not shouldRemove then return false end

        local removed = PugRemoveRuntimeQBCoreJob(jobName)
        if removed then
            PugUnmarkFrameworkJobCreatedByMenu(jobName)
        end
        return removed
    elseif Framework == "ESX" then
        if not shouldRemove then return false end

        MySQL.update.await("DELETE FROM job_grades WHERE LOWER(job_name) = ?", { jobName:lower() })
        MySQL.update.await("DELETE FROM jobs WHERE LOWER(name) = ?", { jobName:lower() })
        MySQL.update.await("DELETE FROM addon_account_data WHERE LOWER(account_name) = ?", { ("society_" .. jobName):lower() })
        MySQL.update.await("DELETE FROM addon_account WHERE LOWER(name) = ?", { ("society_" .. jobName):lower() })

        PugRefreshESXJobs()
        if FWork and type(FWork.Jobs) == "table" then
            FWork.Jobs[jobName] = nil
        end
        if ESX and type(ESX.Jobs) == "table" then
            ESX.Jobs[jobName] = nil
        end

        PugUnmarkFrameworkJobCreatedByMenu(jobName)
        return true
    end

    return false
end

local function PugBuildEmptyBusinessRow(jobName, label, creator)
    local row = {
        id = 0,
        job = jobName,
        creator = creator or "Framework",
        frameworkLabel = label or jobName,
        frameworkJob = true,
    }

    for _, field in ipairs(PUG_BUSINESS_JSON_FIELDS) do
        row[field] = json.encode({})
    end

    return row
end

local function PugNormalizeBusinessRow(row, frameworkLabel)
    if type(row) ~= "table" then return nil end
    row.job = PugNormalizeBusinessJobName(row.job)
    if not row.job then return nil end

    for _, field in ipairs(PUG_BUSINESS_JSON_FIELDS) do
        if row[field] == nil or row[field] == "" then
            row[field] = json.encode({})
        end
    end

    if frameworkLabel then
        row.frameworkLabel = frameworkLabel
        row.frameworkJob = true
    end

    return row
end

local function PugDecodeBusinessFeatureList(raw)
    if type(raw) == "table" then return raw end
    if type(raw) ~= "string" or raw == "" then return {} end

    local ok, decoded = pcall(json.decode, raw)
    if ok and type(decoded) == "table" then
        return decoded
    end

    return {}
end

local function PugEnsureBusinessCreatorRow(jobName, creatorName)
    jobName = PugNormalizeBusinessJobName(jobName)
    if not jobName then return nil, false end

    local rows = MySQL.query.await("SELECT * FROM pug_businesses WHERE LOWER(job) = ? LIMIT 1", { jobName:lower() })
    if rows and rows[1] then
        return PugNormalizeBusinessRow(rows[1]), false
    end

    MySQL.insert.await("INSERT INTO pug_businesses (job, registers, cookstations, trays, storage, supplies, seats, trashcans, blip, duty, bossmenu, locker, animations, props, peds, zone, whiteboard, items, createditems, garage, creator, stocking, orders, npcorders, customerorders) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)", {
        jobName,
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({}),
        creatorName or "Framework",
        json.encode({}),
        json.encode({}),
        json.encode({}),
        json.encode({})
    })

    rows = MySQL.query.await("SELECT * FROM pug_businesses WHERE LOWER(job) = ? LIMIT 1", { jobName:lower() })
    return PugNormalizeBusinessRow(rows and rows[1] or PugBuildEmptyBusinessRow(jobName, nil, creatorName)), true
end

local function PugGetBusinessDataForTablet()
    local storedRows = MySQL.query.await("SELECT * FROM pug_businesses", {}) or {}
    local storedByJob = {}

    for _, row in pairs(storedRows) do
        row = PugNormalizeBusinessRow(row)
        if row and row.job then
            storedByJob[row.job:lower()] = row
        end
    end

    local frameworkJobs = PugCollectFrameworkJobs()
    if frameworkJobs and #frameworkJobs > 0 then
        local merged = {}
        local seen = {}

        for _, job in ipairs(frameworkJobs) do
            local jobName = PugNormalizeBusinessJobName(job.name)
            if jobName and not seen[jobName:lower()] then
                seen[jobName:lower()] = true
                local row = storedByJob[jobName:lower()] or PugBuildEmptyBusinessRow(jobName, job.label)
                row = PugNormalizeBusinessRow(row, job.label or jobName)
                if row then
                    merged[#merged + 1] = row
                end
            end
        end

        if Framework == "QBCore" then
            for jobName, row in pairs(storedByJob) do
                if row and row.job and not seen[jobName] then
                    seen[jobName] = true
                    row = PugNormalizeBusinessRow(row, row.frameworkLabel or row.job)
                    if row then
                        merged[#merged + 1] = row
                    end
                end
            end
        end

        table.sort(merged, function(a, b)
            return tostring(a.job) < tostring(b.job)
        end)

        return merged
    end

    return storedRows
end

local PUG_BUSINESS_PRESET_DIR = "Presets"
local PUG_BUSINESS_PRESET_INDEX = PUG_BUSINESS_PRESET_DIR .. "/index.json"
local PUG_BUSINESS_PRESET_RESOURCE = GetCurrentResourceName()

local PUG_BUSINESS_PRESET_DB_FIELDS = { "job" }
for _, field in ipairs(PUG_BUSINESS_JSON_FIELDS) do
    PUG_BUSINESS_PRESET_DB_FIELDS[#PUG_BUSINESS_PRESET_DB_FIELDS + 1] = field
end
PUG_BUSINESS_PRESET_DB_FIELDS[#PUG_BUSINESS_PRESET_DB_FIELDS + 1] = "creator"

local function PugBusinessPresetFileAllowed(fileName)
    fileName = tostring(fileName or "")
    return fileName:match("^Presets/[%w_%-]+%.json$") ~= nil
end

local function PugBusinessPresetFileName(jobName)
    jobName = PugNormalizeBusinessJobName(jobName)
    if not jobName then return nil end
    return ("%s/%s.json"):format(PUG_BUSINESS_PRESET_DIR, jobName)
end

local function PugBusinessPresetEncode(payload)
    local ok, encoded = pcall(json.encode, payload, { indent = true })
    if ok and type(encoded) == "string" then
        return encoded
    end

    return json.encode(payload)
end

local function PugBusinessPresetJsonValue(value)
    if type(value) == "table" then
        return json.encode(value)
    end

    if type(value) == "string" and value ~= "" then
        local ok, decoded = pcall(json.decode, value)
        if ok and decoded ~= nil then
            return value
        end
    end

    return json.encode({})
end

local function PugBusinessPresetHasPayload(value)
    if type(value) == "table" then
        return next(value) ~= nil
    end
    if type(value) ~= "string" then
        return false
    end

    local compact = value:gsub("%s+", "")
    return compact ~= "" and compact ~= "[]" and compact ~= "{}" and compact:lower() ~= "null"
end

local function PugBusinessPresetNormalizeRow(row)
    row = PugNormalizeBusinessRow(row)
    if not row then return nil end

    local out = {
        job = row.job,
        creator = tostring(row.creator or "Preset"),
    }

    for _, field in ipairs(PUG_BUSINESS_JSON_FIELDS) do
        out[field] = PugBusinessPresetJsonValue(row[field])
    end

    return out
end

local function PugBusinessPresetFeatureCount(row)
    local count = 0
    for _, field in ipairs(PUG_BUSINESS_JSON_FIELDS) do
        if PugBusinessPresetHasPayload(row[field]) then
            count = count + 1
        end
    end
    return count
end

local function PugBusinessPresetNormalizeMeta(meta)
    if type(meta) ~= "table" then return nil end

    local jobName = PugNormalizeBusinessJobName(meta.job)
    local fileName = tostring(meta.file or "")
    if not jobName then return nil end
    if fileName == "" then fileName = PugBusinessPresetFileName(jobName) or "" end
    if not PugBusinessPresetFileAllowed(fileName) then return nil end

    return {
        job = jobName,
        file = fileName,
        label = tostring(meta.label or PugBusinessLabelFromJob(jobName)),
        exportedAt = tonumber(meta.exportedAt) or 0,
        featureCount = tonumber(meta.featureCount) or 0,
    }
end

local function PugBusinessPresetReadIndex()
    local raw = LoadResourceFile(PUG_BUSINESS_PRESET_RESOURCE, PUG_BUSINESS_PRESET_INDEX)
    if type(raw) ~= "string" or raw == "" then return {} end

    local ok, decoded = pcall(json.decode, raw)
    if not ok or type(decoded) ~= "table" then return {} end

    local out = {}
    for _, meta in ipairs(decoded) do
        local clean = PugBusinessPresetNormalizeMeta(meta)
        if clean then
            out[#out + 1] = clean
        end
    end

    return out
end

local function PugBusinessPresetWriteIndex(index)
    local saved = SaveResourceFile(PUG_BUSINESS_PRESET_RESOURCE, PUG_BUSINESS_PRESET_INDEX, PugBusinessPresetEncode(index or {}), -1)
    return saved ~= false
end

local function PugBusinessPresetDecodeFile(fileName)
    if not PugBusinessPresetFileAllowed(fileName) then return nil, "Invalid preset file." end

    local raw = LoadResourceFile(PUG_BUSINESS_PRESET_RESOURCE, fileName)
    if type(raw) ~= "string" or raw == "" then return nil, "Preset file was not found." end

    local ok, payload = pcall(json.decode, raw)
    if not ok or type(payload) ~= "table" then return nil, "Preset file contains invalid JSON." end

    local row = type(payload.business) == "table" and payload.business or payload
    row = PugBusinessPresetNormalizeRow(row)
    if not row then return nil, "Preset file does not contain a valid business." end

    return {
        payload = payload,
        row = row,
    }
end

local function PugBusinessPresetSummaryFromFile(fileName, fallback)
    local decoded = PugBusinessPresetDecodeFile(fileName)
    if not decoded then return nil end

    local payload = decoded.payload or {}
    local row = decoded.row
    return {
        job = row.job,
        file = fileName,
        label = tostring(payload.label or (fallback and fallback.label) or PugBusinessLabelFromJob(row.job)),
        exportedAt = tonumber(payload.exportedAt) or tonumber(fallback and fallback.exportedAt) or 0,
        featureCount = PugBusinessPresetFeatureCount(row),
    }
end

local function PugBusinessPresetList()
    local index = PugBusinessPresetReadIndex()
    local out = {}
    local seen = {}

    for _, meta in ipairs(index) do
        local summary = PugBusinessPresetSummaryFromFile(meta.file, meta)
        if summary and not seen[summary.file] then
            seen[summary.file] = true
            out[#out + 1] = summary
        end
    end

    table.sort(out, function(a, b)
        return tostring(a.job) < tostring(b.job)
    end)

    return out
end

local function PugBusinessPresetUpsertIndex(summary)
    local index = PugBusinessPresetReadIndex()
    local out = {}
    local replaced = false

    for _, meta in ipairs(index) do
        if meta.job == summary.job or meta.file == summary.file then
            if not replaced then
                out[#out + 1] = summary
                replaced = true
            end
        else
            out[#out + 1] = meta
        end
    end

    if not replaced then
        out[#out + 1] = summary
    end

    table.sort(out, function(a, b)
        return tostring(a.job) < tostring(b.job)
    end)

    PugBusinessPresetWriteIndex(out)
    return out
end

local function PugBusinessPresetFind(ref)
    local refText = tostring(ref or "")
    local refJob = PugNormalizeBusinessJobName(refText)

    for _, preset in ipairs(PugBusinessPresetList()) do
        if preset.file == refText or (refJob and preset.job == refJob) then
            return preset
        end
    end

    return nil
end

local function PugBusinessPresetUpsertRow(row)
    row = PugBusinessPresetNormalizeRow(row)
    if not row then return false end

    local columns = PugMysqlColumns("pug_businesses")
    local values = {
        job = row.job,
        creator = row.creator or "Preset",
    }

    for _, field in ipairs(PUG_BUSINESS_JSON_FIELDS) do
        values[field] = PugBusinessPresetJsonValue(row[field])
    end

    local existing = MySQL.query.await("SELECT id FROM pug_businesses WHERE LOWER(job) = ? LIMIT 1", { row.job:lower() }) or {}
    if existing[1] then
        local set = {}
        local params = {}
        for _, field in ipairs(PUG_BUSINESS_PRESET_DB_FIELDS) do
            if field ~= "job" and columns[field] then
                set[#set + 1] = ("`%s` = ?"):format(field)
                params[#params + 1] = values[field]
            end
        end
        if #set == 0 then return false end
        params[#params + 1] = row.job:lower()
        MySQL.update.await(("UPDATE `%s` SET %s WHERE LOWER(job) = ?"):format("pug_businesses", table.concat(set, ", ")), params)
        return true
    end

    return PugMysqlInsertExistingColumns("pug_businesses", columns, values)
end

local function PugBusinessPresetExport(source, jobName)
    if not HasPermission(source) then
        BanBusinessPlayer(source)
        return { ok = false, message = "You do not have permission to export businesses." }
    end

    jobName = PugNormalizeBusinessJobName(jobName)
    if not jobName then
        return { ok = false, message = "Select a valid business first." }
    end

    local rows = MySQL.query.await("SELECT * FROM pug_businesses WHERE LOWER(job) = ? LIMIT 1", { jobName:lower() }) or {}
    local row = PugBusinessPresetNormalizeRow(rows[1])
    if not row then
        row = PugBusinessPresetNormalizeRow(PugEnsureBusinessCreatorRow(jobName, "Preset"))
    end
    if not row then
        return { ok = false, message = "That business is not saved in the database yet." }
    end

    local fileName = PugBusinessPresetFileName(row.job)
    local exportedAt = os.time()
    local summary = {
        job = row.job,
        file = fileName,
        label = PugBusinessLabelFromJob(row.job),
        exportedAt = exportedAt,
        featureCount = PugBusinessPresetFeatureCount(row),
    }
    local payload = {
        schema = "pug-businesscreator-business-preset",
        schemaVersion = 1,
        exportedAt = exportedAt,
        exportedAtText = os.date("!%Y-%m-%dT%H:%M:%SZ", exportedAt),
        resource = PUG_BUSINESS_PRESET_RESOURCE,
        label = summary.label,
        business = row,
    }

    local saved = SaveResourceFile(PUG_BUSINESS_PRESET_RESOURCE, fileName, PugBusinessPresetEncode(payload), -1)
    if saved == false then
        return { ok = false, message = "Could not write the preset file. Make sure the Presets folder exists." }
    end

    PugBusinessPresetUpsertIndex(summary)

    return {
        ok = true,
        message = ("Exported %s to %s."):format(row.job, fileName),
        path = fileName,
        preset = summary,
        presets = PugBusinessPresetList(),
    }
end

local function PugBusinessPresetImport(source, data)
    if not HasPermission(source) then
        BanBusinessPlayer(source)
        return { ok = false, message = "You do not have permission to import businesses." }
    end

    local presetRef = data and data.file or nil
    if not presetRef or presetRef == "" then
        presetRef = data and data.job or nil
    end

    local preset = PugBusinessPresetFind(presetRef)
    if not preset then
        return { ok = false, message = "Select a saved business preset first." }
    end

    local decoded, err = PugBusinessPresetDecodeFile(preset.file)
    if not decoded then
        return { ok = false, message = err or "Could not read that preset." }
    end

    local row = decoded.row
    local ok, status = PugCreateFrameworkJob(row.job, PugBusinessLabelFromJob(row.job))
    if not ok then
        return { ok = false, message = tostring(status or "Could not create the framework job for this preset.") }
    end
    if status ~= "exists" then
        PugMarkFrameworkJobCreatedByMenu(row.job)
    end

    if type(PugBossMenu_EnsureSocietyAccount) == "function" then
        pcall(function()
            PugBossMenu_EnsureSocietyAccount(row.job, false)
        end)
    end

    if not PugBusinessPresetUpsertRow(row) then
        return { ok = false, message = "Could not save the imported business data." }
    end

    if type(PugBusinessCreator_RegisterCreatedItemsForRow) == "function" then
        pcall(function()
            PugBusinessCreator_RegisterCreatedItemsForRow(row)
        end)
    end

    if type(PugBusinessCreator_AddBusinessLog) == "function" then
        PugBusinessCreator_AddBusinessLog(row.job, "business_preset_imported", source, "Business preset imported", {
            file = preset.file,
        })
    end

    local businessData = PugGetBusinessDataForTablet()
    TriggerClientEvent("Pug:client:UpdateAllBsuinessData", -1, businessData, true, row.job)

    return {
        ok = true,
        message = ("Imported %s from %s."):format(row.job, preset.file),
        businessData = businessData,
        selectedBusiness = row.job,
        presets = PugBusinessPresetList(),
    }
end

local function PugBusinessPresetDelete(source, data)
    if not HasPermission(source) then
        BanBusinessPlayer(source)
        return { ok = false, message = "You do not have permission to delete business presets." }
    end

    local presetRef = data and data.file or nil
    if not presetRef or presetRef == "" then
        presetRef = data and data.job or nil
    end

    local preset = PugBusinessPresetFind(presetRef)
    if not preset then
        return { ok = false, message = "Select a saved business preset first." }
    end

    local raw = LoadResourceFile(PUG_BUSINESS_PRESET_RESOURCE, preset.file)
    if raw ~= nil then
        local resourcePath = GetResourcePath(PUG_BUSINESS_PRESET_RESOURCE)
        if not resourcePath or resourcePath == "" then
            return { ok = false, message = "Could not resolve the resource path for preset deletion." }
        end

        local ok, removed, removeErr = pcall(os.remove, resourcePath .. "/" .. preset.file)
        if not ok or removed ~= true then
            return { ok = false, message = ("Could not delete %s: %s"):format(preset.file, tostring(removeErr or removed or "unknown error")) }
        end
    end

    local index = PugBusinessPresetReadIndex()
    local filtered = {}
    for _, meta in ipairs(index) do
        if meta.file ~= preset.file and meta.job ~= preset.job then
            filtered[#filtered + 1] = meta
        end
    end
    PugBusinessPresetWriteIndex(filtered)

    return {
        ok = true,
        message = ("Deleted %s."):format(preset.file),
        presets = PugBusinessPresetList(),
    }
end

local PUG_BUSINESS_TARGET_FIELDS = {
    "registers",
    "cookstations",
    "trays",
    "storage",
    "supplies",
    "seats",
    "trashcans",
    "blip",
    "duty",
    "bossmenu",
    "locker",
    "animations",
    "props",
    "peds",
    "zone",
    "whiteboard",
    "items",
    "garage",
    "stocking",
    "orders",
    "npcorders",
    "customerorders",
    "clothing",
    "elevator",
    "application",
    "buybusiness",
    "menuimage",
    "advertiseboard",
}

local function PugServerHasFeaturePayload(value)
    if type(value) == "table" then
        return next(value) ~= nil
    end
    if type(value) ~= "string" then
        return false
    end

    local compact = value:gsub("%s+", "")
    return compact ~= "" and compact ~= "[]" and compact ~= "{}" and compact:lower() ~= "null"
end

local function PugGetBusinessTargetData()
    local rows = MySQL.query.await("SELECT * FROM pug_businesses", {}) or {}
    local out = {}

    for _, row in pairs(rows) do
        row = PugNormalizeBusinessRow(row)
        if row and row.job then
            local compact = { job = row.job }
            local hasFeature = false

            for _, field in ipairs(PUG_BUSINESS_TARGET_FIELDS) do
                if PugServerHasFeaturePayload(row[field]) then
                    compact[field] = row[field]
                    hasFeature = true
                end
            end

            if hasFeature then
                out[#out + 1] = compact
            end
        end
    end

    return out
end

RegisterNetEvent("Pug:server:GetFrameworkJobs", function(requestId)
    local src = source
    if not HasPermission(src) then
        TriggerClientEvent("Pug:client:FrameworkJobsResponse", src, requestId, {}, "no_perms")
        return
    end

    local jobs = PugCollectFrameworkJobs()
    TriggerClientEvent("Pug:client:FrameworkJobsResponse", src, requestId, jobs, nil)
end)


RegisterNetEvent("Pug:server:CreateNewBusiness", function(BusinessName)
    local src = source
    local Player = Config.FrameworkFunctions.GetPlayer(src)
    local hasPerms = HasPermission(src)
    if not hasPerms then
        BanBusinessPlayer(src)
        return
    end
    if Player ~= nil then
        local jobName = PugNormalizeBusinessJobName(BusinessName)
        if not jobName then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Invalid business job name.", "error")
            return
        end

        local label = PugBusinessLabelFromJob(jobName)
        local ok, status = PugCreateFrameworkJob(jobName, label)
        if not ok then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, tostring(status or "Failed to create framework job."), "error")
            return
        end
        if status ~= "exists" then
            PugMarkFrameworkJobCreatedByMenu(jobName)
        end

        local creatorName = Player.PlayerData and Player.PlayerData.charinfo and Player.PlayerData.charinfo.firstname or "Framework"
        PugEnsureBusinessCreatorRow(jobName, creatorName)

        if type(PugBossMenu_EnsureSocietyAccount) == "function" then
            PugBossMenu_EnsureSocietyAccount(jobName, false)
        end

        local result2 = PugGetBusinessDataForTablet()
        TriggerClientEvent("Pug:client:OpenBusinessCreatorUI", src, result2, jobName)
        TriggerClientEvent("Pug:client:UpdateAllBsuinessData", -1, result2)

        if status == "exists" then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "That framework job already exists, so it was synced into the tablet.", "success")
        else
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Framework job created and added to the tablet.", "success")
        end
    end
end)
RegisterNetEvent("Pug:server:AddNewFeatureLocation", function(Data)
    local src = source
    local Business = Data.Business
    local Feature = Data.Feature
    local Stored = PugSanitizeFeaturePayload(Feature, Data)
    local hasPerms = HasPermission(src)
    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if not Player then return end
    Business = PugNormalizeBusinessJobName(Business)
    if not Business then return end

    if not hasPerms then
        if string.lower(Player.PlayerData.job.name) ~= string.lower(Business) then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "You are not employed here.", "error")
            return
        end

        local targetCoords = PugFeatureTargetVector(Data.Target)
        if targetCoords then
            local ped = GetPlayerPed(src)
            local pedCoords = GetEntityCoords(ped)
            if #(pedCoords - targetCoords) > 30.0 then
                TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Too far from the business location.", "error")
                return
            end
        end
    end

    local creatorName = Player.PlayerData and Player.PlayerData.charinfo and Player.PlayerData.charinfo.firstname or "Framework"
    PugEnsureBusinessCreatorRow(Business, creatorName)

    if (Feature == "registers" or Feature == "bossmenu" or Feature == "orders" or Feature == "npcorders") and type(PugBossMenu_EnsureSocietyAccount) == "function" then
        PugBossMenu_EnsureSocietyAccount(Business, false)
    end

	PugWithFeatureMutationLock(Business, Feature, function()
	local result = MySQL.query.await('SELECT * FROM pug_businesses', {})
	if result[1] ~= nil then
        for _, v in pairs(result) do
            if string.lower(v.job) == string.lower(Business) then
                v = PugNormalizeBusinessRow(v) or v
                local Upgrades = {}
                local DecodedFeatureData = PugDecodeBusinessFeatureList(v[Feature])
                if Feature == "whiteboard" then
                    local propName = tostring(Stored.Prop or Data.Prop or Data.Animation or "")
                    if propName ~= "" then
                        for _, propEntry in pairs(PugDecodeBusinessFeatureList(v.props)) do
                            local modelName = tostring(propEntry.Animation or propEntry.Prop or "")
                            if modelName == propName and propEntry.Target then
                                Stored.Target = _pug_sanitize_coords(propEntry.Target) or Stored.Target
                                Stored.PedCoords = _pug_sanitize_coords(propEntry.PedCoords or propEntry.Target) or Stored.PedCoords
                                if propEntry.Heading ~= nil then
                                    Stored.Heading = tonumber(propEntry.Heading) or Stored.Heading
                                end
                                break
                            end
                        end
                    end
                end
                local mergedTarget = PugFindNearbyFeatureTarget(DecodedFeatureData, Stored.Target)
                if mergedTarget then
                    Stored.Target = mergedTarget
                end
                if Feature == "props" then
                    local StopRunning
                    for _, j in pairs(DecodedFeatureData) do
                        if tostring(j.Animation) == tostring(Data.Animation) then
                            if tostring(Data.Animation) == "prop_b_board_blank" or tostring(Data.Animation) == "prop_tv_flat_michael" then
                                StopRunning = tostring(Data.Animation)
                                break
                            end
                        end
                    end
                    if StopRunning then
                        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, Config.LangT["AlreadyPlacedProp"].." "..StopRunning, "error")
                        return
                    end
                end
                if Feature == "blip" or Feature == "zone" then
                    Upgrades[#Upgrades+1] = Stored
                    if Feature == "zone" and Data.MinZ then
                    else
                        if Feature == "zone" then
                            Upgrades = {}
                        end
                    end
                elseif Feature == "whiteboard" then
                    if DecodedFeatureData[1] ~= nil then
                        if tostring(DecodedFeatureData[1].Prop) == tostring(Data.Prop) then
                            Upgrades[#Upgrades+1] = Stored
                            if DecodedFeatureData[2] ~= nil then
                                Upgrades[#Upgrades+1] = DecodedFeatureData[2]
                            end
                        elseif DecodedFeatureData[2] ~= nil then
                            if tostring(DecodedFeatureData[2].Prop) == tostring(Data.Prop) then
                                Upgrades[#Upgrades+1] = DecodedFeatureData[1]
                                Upgrades[#Upgrades+1] = Stored
                            end
                        else
                            Upgrades[#Upgrades+1] = DecodedFeatureData[1]
                            Upgrades[#Upgrades+1] = Stored
                        end
                    else
                        Upgrades[#Upgrades+1] = Stored
                    end
                else
                    for _, featureValue in pairs(DecodedFeatureData) do
                        Upgrades[#Upgrades+1] = featureValue
                    end
                    Upgrades[#Upgrades+1] = Stored
                end
                MySQL.update('UPDATE pug_businesses SET '.. Feature.. ' = ? WHERE job = ?', { json.encode( Upgrades ), Business })
                if type(PugBusinessCreator_AddBusinessLog) == "function" then
                    PugBusinessCreator_AddBusinessLog(Business, "feature_added", src, ("Placed %s location"):format(tostring(Feature)), {
                        feature = Feature,
                        totalLocations = #Upgrades,
                    })
                end
                Wait(500)
                local result2 = PugGetBusinessDataForTablet()
                if result2[1] ~= nil then
                    if Feature == "whiteboard" then
                        for key, v in pairs(result2) do
                            if result2[key]["job"] == Business then
                                local DecodedData = PugDecodeBusinessFeatureList(result2[key][Feature])
                                for _, j in pairs(DecodedData) do
                                    if tostring(j.Prop) == tostring(Data.Prop) then
                                        TriggerClientEvent("Pug:client:CreateAllTargetswhiteboard", -1, j, false, tostring(Data.Prop), Upgrades)
                                        break
                                    end
                                end
                            end
                        end
                    else
                        for key, v in pairs(result2) do
                            for k, _ in pairs(v) do
                                if k == "id" or k == "creator" or k == "whiteboard" then
                                else
                                    if result2[key]["job"] == Business then
                                        if k == Feature then
                                            TriggerClientEvent("Pug:client:CreateAllTargets"..k, -1, v)
                                            break
                                        end
                                    end
                                end
                            end
                        end
                        TriggerClientEvent("Pug:client:UpdateAllBsuinessData",-1, result2)
                    end
                end
            end
        end
    end
    end)
end)

local propsBeingRemoved = {}
RegisterNetEvent("Pug:server:AttemptToRemoveZone", function(Data, Bool)
    local src = source

    local hasPerms = HasPermission(src)
    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if not Player then return end

    if not hasPerms then
        if string.lower(Player.PlayerData.job.name) ~= string.lower(Data.Business) then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "You are not employed here.", "error")
            return
        end

        local targetCoords = PugFeatureTargetVector(Data.Target)
        if targetCoords then
            local ped = GetPlayerPed(src)
            local pedCoords = GetEntityCoords(ped)
            if #(pedCoords - targetCoords) > 30.0 then
                TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Too far from the business location.", "error")
                return
            end
        end
    end
    if Bool then
        local uniqueKey = string.format("%s-%s-(%.2f,%.2f,%.2f)",
            tostring(Data.Business),
            tostring(Data.Feature),
            (Data.Target and Data.Target.x or 0),
            (Data.Target and Data.Target.y or 0),
            (Data.Target and Data.Target.z or 0)
        )
        if propsBeingRemoved[uniqueKey] then
            print(("Skipping removal: %s is already being removed by someone."):format(uniqueKey))
            return
        end
        propsBeingRemoved[uniqueKey] = true
        CreateThread(function()
            Wait(5000) 
            propsBeingRemoved[uniqueKey] = nil
        end)
    end
    local Business = Data.Business
    local Feature = Data.Feature
    local Target = Data.Target
    local EntryIndex = tonumber(Data.EntryIndex)
    local requestedTarget = PugFeatureTargetVector(Target)
    PugWithFeatureMutationLock(Business, Feature, function()
	local result = MySQL.query.await('SELECT * FROM pug_businesses', {})
	if result[1] ~= nil then
        local RemoveWhiteBoard
        for k, v in pairs(result) do
            if string.lower(v.job) == string.lower(Business) then
                v = PugNormalizeBusinessRow(v) or v
                local Upgrades = {}
                local TargetToRemnove
                for entryIndex, featureValue in pairs(PugDecodeBusinessFeatureList(v[Feature])) do
                    local TargetCoords = PugFeatureTargetVector(featureValue.Target)
                    local removeThisTarget = false
                    if EntryIndex ~= nil then
                        removeThisTarget = tonumber(entryIndex) == EntryIndex
                    elseif TargetCoords and requestedTarget then
                        local distanceThreshold = (featureValue.Animation == "lts_prop_lts_ramp_03") and 0.9 or 0.7
                        removeThisTarget = #(TargetCoords - requestedTarget) <= distanceThreshold
                    end
                    if not TargetCoords then
                        TargetCoords = requestedTarget
                    end

                    if EntryIndex == nil and Feature == "advertiseboard" and featureValue.SecondCoords and requestedTarget then
                        local secondCoords = PugFeatureTargetVector(featureValue.SecondCoords)
                        if secondCoords and TargetCoords then
                            local centerCoords = vector3(
                                (TargetCoords.x + secondCoords.x) / 2.0,
                                (TargetCoords.y + secondCoords.y) / 2.0,
                                (TargetCoords.z + secondCoords.z) / 2.0
                            )
                            removeThisTarget = removeThisTarget
                                or #(secondCoords - requestedTarget) <= 0.9
                                or #(centerCoords - requestedTarget) <= 1.5
                        end
                    end
                    if EntryIndex == nil and Feature == "elevator" and featureValue.SecondCoords and requestedTarget then
                        local secondCoords = PugFeatureTargetVector(featureValue.SecondCoords)
                        if secondCoords then
                            removeThisTarget = removeThisTarget or #(secondCoords - requestedTarget) <= 0.9
                        end
                    end
                    if removeThisTarget then
                        if not TargetToRemnove then
                            TargetToRemnove = TargetCoords
                            if Feature == "props" then
                                if featureValue.Animation == "prop_tv_flat_michael" or featureValue.Animation == "prop_b_board_blank" then
                                    local DecodedFeatureData = PugDecodeBusinessFeatureList(v["whiteboard"])
                                    if DecodedFeatureData[1] ~= nil then
                                        if tostring(DecodedFeatureData[1].Prop) == tostring(featureValue.Animation) then
                                            DecodedFeatureData[1].UrlLink = "none"
                                            RemoveWhiteBoard = DecodedFeatureData[1]
                                            MySQL.update('UPDATE pug_businesses SET whiteboard = ? WHERE job = ?', { json.encode( DecodedFeatureData ), Business })
                                        elseif DecodedFeatureData[2] ~= nil then
                                            if tostring(DecodedFeatureData[2].Prop) == tostring(featureValue.Animation) then
                                                DecodedFeatureData[2].UrlLink = "none"
                                                RemoveWhiteBoard = DecodedFeatureData[2]
                                                MySQL.update('UPDATE pug_businesses SET whiteboard = ? WHERE job = ?', { json.encode( DecodedFeatureData ), Business })
                                            end
                                        end
                                    end
                                end
                            end
                        else
                            Upgrades[#Upgrades+1] = featureValue
                        end
                    else
                        Upgrades[#Upgrades+1] = featureValue
                    end
                end
                if not TargetToRemnove then
                    TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "No "..Feature..Config.LangT["NothingFound"], "error")
                    return
                end
                MySQL.update('UPDATE pug_businesses SET '.. Feature.. ' = ? WHERE job = ?', { json.encode( Upgrades ), Business })
                if type(PugBusinessCreator_AddBusinessLog) == "function" then
                    PugBusinessCreator_AddBusinessLog(Business, "feature_removed", src, ("Removed %s location"):format(tostring(Feature)), {
                        feature = Feature,
                        totalLocations = #Upgrades,
                    })
                end
                Wait(100)
                local result2 = PugGetBusinessDataForTablet()
                if result2[1] ~= nil then
                    for key, v in pairs(result2) do
                        for k, _ in pairs(v) do
                            if k == "id" or k == "creator" or k == "whiteboard" and not RemoveWhiteBoard then
                            else
                                if result2[key]["job"] == Business then
                                    if k == Feature then
                                        TriggerClientEvent("Pug:client:CreateAllTargets"..k, -1, v)
                                        if not RemoveWhiteBoard then
                                            break
                                        end
                                    elseif RemoveWhiteBoard and k == "whiteboard" then
                                        local DecodedData = json.decode(result2[key]["whiteboard"])
                                        for _, j in pairs(DecodedData) do
                                            if tostring(j.Prop) == tostring(RemoveWhiteBoard.Prop) then
                                                TriggerClientEvent("Pug:client:CreateAllTargetswhiteboard", -1, j, false, tostring(RemoveWhiteBoard.Prop), DecodedData)
                                                break
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                    TriggerClientEvent("Pug:client:UpdateAllBsuinessData",-1, result2)
                end
            end
        end
    end
    end)
end)


------------------------------
-- BUY BUSINESS FEATURE
------------------------------
local _pug_buybusiness_locks = {}

local function PugGetMaxJobGrade(jobName)
    if not jobName then return nil end
    jobName = tostring(jobName)
    if Framework == "QBCore" then
        local job = FWork.Shared and FWork.Shared.Jobs and FWork.Shared.Jobs[jobName]
        if not job or not job.grades then return nil end
        local max = 0
        for k, v in pairs(job.grades) do
            local g = tonumber(k) or tonumber(v.grade) or 0
            if g > max then max = g end
        end
        return max
    elseif Framework == "ESX" then
        jobName = PugServerTrim(jobName):lower()
        local rows = MySQL.query.await("SELECT grade FROM job_grades WHERE LOWER(job_name) = ? ORDER BY grade DESC LIMIT 1", { jobName }) or {}
        if rows[1] and rows[1].grade ~= nil then
            return tonumber(rows[1].grade) or 0
        end

        if type(PugBusinessCreatorEnsureESXRuntimeJob) == "function" then
            PugBusinessCreatorEnsureESXRuntimeJob(jobName, 0)
        end

        local job = (FWork and FWork.Jobs and FWork.Jobs[jobName]) or (ESX and ESX.Jobs and ESX.Jobs[jobName])
        if not job or not job.grades then return nil end
        local max = 0
        for k, v in pairs(job.grades) do
            local g = tonumber(k) or tonumber(v.grade) or 0
            if g > max then max = g end
        end
        return max
    end
    return nil
end

local function PugSetPlayerJobMax(src, jobName)
    local maxGrade = PugGetMaxJobGrade(jobName)
    if maxGrade == nil then
        return false, "Job not found: " .. tostring(jobName)
    end

    if Framework == "QBCore" then
        local jobData = FWork.Shared and FWork.Shared.Jobs and FWork.Shared.Jobs[jobName]
        PugApplyQBCoreGradeAliases(jobData)

        if GetResourceState("qbx_core") == "started" then
            PugRegisterQboxJob(jobName, jobData)
            local ok, success, err = pcall(function()
                return exports["qbx_core"]:SetJob(src, jobName, maxGrade)
            end)
            if ok and success == true then
                return true
            end
            return false, ("Failed to set Qbox job: %s"):format(tostring(err or success))
        end

        local player = FWork.Functions.GetPlayer(src)
        if not player or not player.Functions or not player.Functions.SetJob then
            return false, "Failed to get QBCore player."
        end
        local success = player.Functions.SetJob(jobName, maxGrade)
        return success ~= false
    elseif Framework == "ESX" then
        jobName = PugServerTrim(jobName):lower()
        local function saveEsxJob()
            local xPlayer = PugGetESXPlayerFromSource(src)
            local identifier = PugGetESXIdentifier(xPlayer, src)
            if PugServerTrim(identifier) == "" then return true end

            pcall(function()
                return MySQL.update.await("UPDATE users SET job = ?, job_grade = ? WHERE identifier = ?", { jobName, maxGrade, identifier })
            end)

            if xPlayer and type(xPlayer.save) == "function" then
                local saveOk = pcall(function()
                    xPlayer.save()
                end)
                if not saveOk then
                    pcall(function()
                        xPlayer.save(xPlayer)
                    end)
                end
            end

            return true
        end

        if type(PugBusinessCreator_SetOnlineESXJob) == "function" then
            local setOk, setReason = PugBusinessCreator_SetOnlineESXJob(src, jobName, maxGrade)
            if setOk then
                saveEsxJob()
                return true
            end

            if setReason and tostring(setReason) ~= "" then
                return false, tostring(setReason)
            end
        end

        local xPlayer = PugGetESXPlayerFromSource(src)
        if not xPlayer or not xPlayer.setJob then
            return false, "Failed to get ESX player."
        end
        if not PugSetESXPlayerJob(xPlayer, jobName, maxGrade) then
            return false, "Failed to set ESX job."
        end
        saveEsxJob()
        return true
    end

    return false, "Unsupported framework."
end

function PugBusinessCreator_GetWrappedPlayerMoney(Player, moneyType)
    moneyType = tostring(moneyType or "cash"):lower()
    if moneyType == "money" then
        moneyType = "cash"
    end
    if moneyType ~= "cash" and moneyType ~= "bank" then
        moneyType = "cash"
    end

    if Player and type(Player.GetMoney) == "function" then
        local ok, value = pcall(function()
            return Player.GetMoney(moneyType)
        end)
        if ok and tonumber(value) ~= nil then
            return tonumber(value) or 0
        end
    end

    local money = Player and Player.PlayerData and Player.PlayerData.money or {}
    if moneyType == "bank" then
        return tonumber(money.bank) or 0
    end

    return tonumber(money.cash or money.money) or 0
end

local function PugTryChargePlayer(Player, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then
        return true, nil
    end

    local cashKey = (Framework == "QBCore") and "cash" or "money"
    local bankKey = "bank"
    local cash = PugBusinessCreator_GetWrappedPlayerMoney(Player, cashKey)
    local bank = PugBusinessCreator_GetWrappedPlayerMoney(Player, bankKey)

    if cash >= amount then
        local removed = Player.RemoveMoney(cashKey, amount)
        if removed ~= false then
            return true, cashKey
        end
    end

    if bank >= amount then
        local removed = Player.RemoveMoney(bankKey, amount)
        if removed ~= false then
            return true, bankKey
        end
    end
    return false, nil
end

RegisterNetEvent("Pug:server:BuyBusiness", function(Data)
    local src = source
    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if not Player then return end

    local jobName = Data and (Data.Business or Data.Job or Data.job or Data.jobName)
    local target = Data and Data.Target
    if not jobName or type(target) ~= "table" or target.x == nil or target.y == nil or target.z == nil then
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Invalid purchase data.", "error")
        return
    end

    local jobLower = string.lower(tostring(jobName))
    if _pug_buybusiness_locks[jobLower] then
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "This business is already being purchased.", "error")
        return
    end
    _pug_buybusiness_locks[jobLower] = true

    local function _unlock()
        _pug_buybusiness_locks[jobLower] = nil
    end

    local ok, err = pcall(function()
        local rows = MySQL.query.await('SELECT job, buybusiness FROM pug_businesses WHERE LOWER(job) = ? LIMIT 1', { jobLower })
        if not rows or not rows[1] then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Business not found.", "error")
            return
        end

        local dbJob = rows[1].job
        local list = json.decode(rows[1].buybusiness or "[]") or {}
        if type(list) ~= "table" then list = {} end

        local targetVec = vector3(target.x + 0.0, target.y + 0.0, target.z + 0.0)

        local foundIndex, foundEntry = nil, nil
        for idx, entry in ipairs(list) do
            if type(entry) == "table" and entry.Target and entry.Target.x and entry.Target.y and entry.Target.z then
                local entryVec = vector3(entry.Target.x + 0.0, entry.Target.y + 0.0, entry.Target.z + 0.0)
                if #(entryVec - targetVec) <= 1.0 then
                    foundIndex = idx
                    foundEntry = entry
                    break
                end
            end
        end

        if not foundIndex then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "This business is not for sale.", "error")
            return
        end

        local price = tonumber(foundEntry.Price or foundEntry.price or foundEntry.Cost or foundEntry.cost) or 0
        price = math.floor(price)

        -- Validate job exists before charging
        local maxGrade = PugGetMaxJobGrade(dbJob)
        if maxGrade == nil then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, ("Job \"%s\" not found in framework."):format(tostring(dbJob)), "error")
            return
        end

        local charged, usedAccount = PugTryChargePlayer(Player, price)
        if not charged then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Not enough money (cash or bank).", "error")
            return
        end

        local setOk, setErr = PugSetPlayerJobMax(src, dbJob)
        if not setOk then
            -- Refund best-effort
            if price > 0 and usedAccount then
                Player.AddMoney(usedAccount, price)
            end
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, tostring(setErr or "Failed to set job."), "error")
            return
        end

        -- Remove the target from DB
        table.remove(list, foundIndex)
        MySQL.update('UPDATE pug_businesses SET buybusiness = ? WHERE LOWER(job) = ?', { json.encode(list), jobLower })

        Wait(250)

        local result2 = PugGetBusinessDataForTablet()
        if result2 and result2[1] then
            TriggerClientEvent("Pug:client:UpdateAllBsuinessData", -1, result2)
            for _, row2 in pairs(result2) do
                if string.lower(row2.job) == jobLower then
                    TriggerClientEvent("Pug:client:CreateAllTargetsbuybusiness", -1, row2)
                    break
                end
            end
        end

        local msg
        if price > 0 then
            msg = ("Business purchased for $%d."):format(price)
        else
            msg = "Business purchased."
        end
        if type(PugBusinessCreator_AddBusinessLog) == "function" then
            PugBusinessCreator_AddBusinessLog(dbJob, "business_purchase", src, msg, {
                amount = price,
                account = usedAccount,
            })
        end
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, msg, "success")
    end)

    _unlock()
    if not ok then
        print(("[pug-businesscreator] BuyBusiness error: %s"):format(tostring(err)))
    end
end)


RegisterNetEvent("Pug:server:DeleteBusinessForever", function(Business)
    local src = source
    local Business = PugNormalizeBusinessJobName(Business)
    local hasPerms = HasPermission(src) 
    if not hasPerms then 
        BanBusinessPlayer(src)
        return 
    end
    if not Business then return end
    if type(PugBusinessCreator_AddBusinessLog) == "function" then
        PugBusinessCreator_AddBusinessLog(Business, "business_deleted", src, "Business deleted from creator", {})
    end
	local result = MySQL.query.await('SELECT * FROM pug_businesses', {})
	if result[1] ~= nil then
        for k, v in pairs(result) do
            if string.lower(v.job) == string.lower(Business) then
                MySQL.query('DELETE FROM pug_businesses WHERE LOWER(job) = ?', { string.lower(Business) })
                break
            end
        end
    end
    PugRemoveCreatedFrameworkJob(Business)
    Wait(100)
    local result2 = PugGetBusinessDataForTablet()
    TriggerClientEvent("Pug:client:UpdateAllBsuinessData",-1, result2)
    TriggerClientEvent("Pug:client:RemoveAllJobFeatures",-1, Business)
end)

Config.FrameworkFunctions.CreateCallback('getServerTime', function(source, cb)
    local serverTime = os.time()
    cb(serverTime)
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:GetTempFwork', function(source, cb)
    local FWork2 = exports[Config.CoreName]:GetCoreObject()
	cb(FWork2)
end)

Config.FrameworkFunctions.CreateCallback('Pug:server:GetESXPlayerDataBusiness', function(source, cb)
    local src = source
    local Player = Config.FrameworkFunctions.GetPlayer(src).PlayerData
    cb(Player)
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:GetBusinessProfile', function(source, cb, jobName)
    local src = source
    if not HasPermission(src) then
        cb({ ok = false, message = "No permission." })
        return
    end

    jobName = PugNormalizeBusinessJobName(jobName)
    if not jobName then
        cb({ ok = false, message = "Invalid business." })
        return
    end

    if type(PugBossMenu_GetBusinessProfile) ~= "function" then
        cb({ ok = false, message = "Business profile data is not ready yet." })
        return
    end

    local ok, payload = pcall(function()
        return PugBossMenu_GetBusinessProfile(jobName, false)
    end)

    if not ok then
        if Config.Debug then
            print(("[Pug BusinessCreator] GetBusinessProfile failed for %s: %s"):format(jobName, tostring(payload)))
        end
        cb({ ok = false, message = "Could not load business profile." })
        return
    end

    cb(payload or { ok = false, message = "No profile data found." })
end)

local function PugBusinessProfileActionPayload(jobName, ok, message)
    local payload = {
        ok = ok == true,
        message = message or (ok and "Saved." or "Action failed."),
    }

    if ok and jobName and type(PugBossMenu_GetBusinessProfile) == "function" then
        local profileOk, profile = pcall(function()
            return PugBossMenu_GetBusinessProfile(jobName, false)
        end)
        if profileOk and profile then
            payload.profile = profile
        end
    end

    return payload
end

local function PugBusinessProfileTruthy(value)
    if value == true or value == 1 then return true end
    if type(value) == "string" then
        local text = value:gsub("^%s+", ""):gsub("%s+$", ""):lower()
        return text == "true" or text == "1" or text == "yes" or text == "on"
    end
    return false
end

local function PugBusinessProfileTrimText(value)
    return tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function PugBusinessProfileGradeLevel(role)
    if type(role) ~= "table" then return 0 end
    if type(role.grade) == "table" then
        return tonumber(role.grade.level or role.grade.grade) or 0
    end
    return tonumber(role.grade) or 0
end

function PugBusinessProfileBuildESXOnlinePlayer(src, normalizedJob)
    src = tonumber(src)
    if not src then return nil end

    local esxPlayer = PugGetESXPlayerFromSource(src)
    local identifier = ""
    local name = ""
    local job = {}

    if esxPlayer then
        identifier = PugBusinessProfileTrimText(PugGetESXIdentifier(esxPlayer, src))
        name = PugBusinessProfileTrimText(PugGetESXPlayerName(esxPlayer, src, identifier))
        job = PugGetESXJob(esxPlayer)
    end

    if identifier == "" and Config.FrameworkFunctions and type(Config.FrameworkFunctions.GetPlayer) == "function" then
        local ok, wrapped = pcall(function()
            return Config.FrameworkFunctions.GetPlayer(src)
        end)
        if ok and wrapped and type(wrapped.PlayerData) == "table" then
            local data = wrapped.PlayerData
            local char = type(data.charinfo) == "table" and data.charinfo or {}
            identifier = PugBusinessProfileTrimText(char.citizenid or char.identifier or identifier)
            name = PugBusinessProfileTrimText((char.firstname or char.firstName or "") .. " " .. (char.lastname or char.lastName or ""))
            if type(data.job) == "table" then
                job = data.job
            end
        end
    end

    if identifier == "" then
        identifier = PugBusinessProfileTrimText(PugGetFallbackIdentifier(src))
    end
    if identifier == "" then return nil end

    if name == "" then
        name = PugBusinessProfileTrimText(GetPlayerName(src) or identifier)
    end

    local currentJob = tostring(job.name or "")
    local currentJobKey = PugNormalizeBusinessJobName(currentJob) or currentJob:lower()
    local currentJobLabel = tostring(job.label or "")
    if currentJobLabel == "" then currentJobLabel = currentJob ~= "" and currentJob or "unemployed" end

    return {
        id = identifier,
        name = name ~= "" and name or identifier,
        source = src,
        currentJob = currentJob,
        currentJobLabel = currentJobLabel,
        currentGrade = PugBusinessProfileGradeLevel(job),
        alreadyMember = currentJobKey == normalizedJob,
    }
end

local function PugBusinessProfileCollectOnlinePlayers(jobName, viewerSource)
    local players = {}
    local normalizedJob = PugNormalizeBusinessJobName(jobName)
    if not normalizedJob then return players end

    if Framework == "QBCore" then
        local playerIds = PugGetOnlineSourceIds(viewerSource)

        for _, playerId in pairs(playerIds) do
            local src = tonumber(playerId) or playerId
            local qbPlayer = FWork and FWork.Functions and FWork.Functions.GetPlayer(src) or nil
            if qbPlayer and qbPlayer.PlayerData then
                local data = qbPlayer.PlayerData
                local identifier = PugBusinessProfileTrimText(data.citizenid)
                if identifier ~= "" then
                    local char = type(data.charinfo) == "table" and data.charinfo or {}
                    local name = PugBusinessProfileTrimText((char.firstname or char.firstName or "") .. " " .. (char.lastname or char.lastName or ""))
                    if name == "" then
                        name = PugBusinessProfileTrimText(GetPlayerName(src) or identifier)
                    end

                    local job = type(data.job) == "table" and data.job or {}
                    local currentJob = tostring(job.name or "")
                    local currentJobKey = PugNormalizeBusinessJobName(currentJob) or currentJob:lower()
                    local currentJobLabel = tostring(job.label or "")
                    if currentJobLabel == "" then currentJobLabel = currentJob ~= "" and currentJob or "unemployed" end
                    players[#players + 1] = {
                        id = identifier,
                        name = name ~= "" and name or identifier,
                        source = tonumber(src),
                        currentJob = currentJob,
                        currentJobLabel = currentJobLabel,
                        currentGrade = PugBusinessProfileGradeLevel(job),
                        alreadyMember = currentJobKey == normalizedJob,
                    }
                end
            end
        end
    else
        local playerIds = PugGetOnlineSourceIds(viewerSource)

        for _, playerId in pairs(playerIds) do
            local src = tonumber(playerId)
            local candidate = src and PugBusinessProfileBuildESXOnlinePlayer(src, normalizedJob) or nil
            if candidate then
                players[#players + 1] = candidate
            end
        end
    end

    table.sort(players, function(a, b)
        if a.alreadyMember ~= b.alreadyMember then
            return a.alreadyMember ~= true
        end
        return tostring(a.name or ""):lower() < tostring(b.name or ""):lower()
    end)

    return players
end

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessProfile:GetOnlinePlayers', function(source, cb, data)
    local src = source
    if not HasPermission(src) then
        cb({ ok = false, message = "No permission." })
        return
    end

    data = data or {}
    local jobName = PugNormalizeBusinessJobName(data.job or data.Business or data.business)
    if not jobName then
        cb({ ok = false, message = "Invalid business." })
        return
    end

    cb({
        ok = true,
        players = PugBusinessProfileCollectOnlinePlayers(jobName, src),
    })
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessProfile:SetMemberGrade', function(source, cb, data)
    local src = source
    if not HasPermission(src) then
        cb({ ok = false, message = "No permission." })
        return
    end

    data = data or {}
    local jobName = PugNormalizeBusinessJobName(data.job or data.Business or data.business)
    local targetId = tostring(data.targetId or data.id or "")
    local targetSource = tonumber(data.targetSource or data.source or data.serverId)
    local grade = tonumber(data.grade)

    if not jobName or targetId == "" or grade == nil then
        cb({ ok = false, message = "Invalid member rank data." })
        return
    end

    if type(PugBossMenu_AdminSetEmployeeGrade) ~= "function" then
        cb({ ok = false, message = "Rank management is not ready yet." })
        return
    end

    local ok, message = PugBossMenu_AdminSetEmployeeGrade(src, jobName, false, targetId, grade, targetSource)
    cb(PugBusinessProfileActionPayload(jobName, ok, message))
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessProfile:FireMember', function(source, cb, data)
    local src = source
    if not HasPermission(src) then
        cb({ ok = false, message = "No permission." })
        return
    end

    data = data or {}
    local jobName = PugNormalizeBusinessJobName(data.job or data.Business or data.business)
    local targetId = tostring(data.targetId or data.id or "")
    local targetSource = tonumber(data.targetSource or data.source or data.serverId)

    if not jobName or targetId == "" then
        cb({ ok = false, message = "Invalid employee." })
        return
    end

    if type(PugBossMenu_AdminFireEmployee) ~= "function" then
        cb({ ok = false, message = "Employee management is not ready yet." })
        return
    end

    local ok, message = PugBossMenu_AdminFireEmployee(src, jobName, false, targetId, targetSource)
    cb(PugBusinessProfileActionPayload(jobName, ok, message))
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessProfile:SaveGrade', function(source, cb, data)
    local src = source
    if not HasPermission(src) then
        cb({ ok = false, message = "No permission." })
        return
    end

    data = data or {}
    local jobName = PugNormalizeBusinessJobName(data.job or data.Business or data.business)
    local grade = tonumber(data.grade or data.level)
    local label = tostring(data.name or data.label or "")
    local payment = tonumber(data.payment or data.pay or 0) or 0
    local isBoss = PugBusinessProfileTruthy(data.isBoss)
        or PugBusinessProfileTruthy(data.isboss)
        or PugBusinessProfileTruthy(data.is_boss)
        or PugBusinessProfileTruthy(data.boss)
        or PugBusinessProfileTruthy(data.Boss)

    if not jobName or grade == nil then
        cb({ ok = false, message = "Invalid rank data." })
        return
    end

    if type(PugBossMenu_AdminSaveGrade) ~= "function" then
        cb({ ok = false, message = "Rank management is not ready yet." })
        return
    end

    local ok, message = PugBossMenu_AdminSaveGrade(src, jobName, false, grade, label, payment, isBoss)
    cb(PugBusinessProfileActionPayload(jobName, ok, message))
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessProfile:DeleteGrade', function(source, cb, data)
    local src = source
    if not HasPermission(src) then
        cb({ ok = false, message = "No permission." })
        return
    end

    data = data or {}
    local jobName = PugNormalizeBusinessJobName(data.job or data.Business or data.business)
    local grade = tonumber(data.grade or data.level)

    if not jobName or grade == nil then
        cb({ ok = false, message = "Invalid rank." })
        return
    end

    if type(PugBossMenu_AdminDeleteGrade) ~= "function" then
        cb({ ok = false, message = "Rank management is not ready yet." })
        return
    end

    local ok, message = PugBossMenu_AdminDeleteGrade(src, jobName, false, grade)
    cb(PugBusinessProfileActionPayload(jobName, ok, message))
end)

function PugStockingCopyTargetMetadata(target, source)
    if type(target) ~= "table" or type(source) ~= "table" then return target end

    for _, key in ipairs({
        "DisplayName",
        "TargetLabel",
        "TargetIcon",
        "TargetDistance",
        "TargetRadius",
        "TargetPublic",
        "TargetLockToJob",
        "TargetBossOnly",
        "OfflinePurchasesOnly",
        "TeleportToAnim",
    }) do
        if source[key] ~= nil then
            target[key] = source[key]
        end
    end

    if source.TargetLockToJob == false and target.TargetBossOnly ~= true then
        target.TargetPublic = true
        target.TargetLockToJob = nil
    end

    if target.TargetPublic == true then
        target.TargetLockToJob = nil
    end

    return target
end

function PugBusinessHasOnlineEmployee(jobName)
    local wantedJob = tostring(jobName or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
    if wantedJob == "" then return false end

    for _, playerSource in ipairs(PugGetOnlineSourceIds()) do
        local ok, onlinePlayer = pcall(Config.FrameworkFunctions.GetPlayer, playerSource)
        local onlineJob = ok
            and onlinePlayer
            and onlinePlayer.PlayerData
            and onlinePlayer.PlayerData.job
            and onlinePlayer.PlayerData.job.name

        if tostring(onlineJob or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower() == wantedJob then
            return true
        end
    end

    return false
end

RegisterNetEvent('Pug:server:BuyShopItems', function(Data)
    local src = source
    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if not Player or not Data or not Data.item or not Data.selectedQuantity then return end

    local function norm(str)
        str = tostring(str or "")
        str = str:gsub("^%s+", ""):gsub("%s+$", "")
        return str:lower()
    end

    local wantedRaw = tostring(Data.item)
    local wantedKey = norm(wantedRaw)

    local selectedQuantity = tonumber(Data.selectedQuantity) or 0
    if selectedQuantity < 1 then
        TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'Invalid quantity', 'error')
        return
    end

    local businessJob = Data.MainData and Data.MainData.Business or nil
    if not businessJob then
        TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'Business not found', 'error')
        return
    end

    MySQL.Async.fetchAll('SELECT stocking FROM pug_businesses WHERE job = @job', {
        ['@job'] = businessJob
    }, function(result)
        if not result or #result == 0 then
            TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'Business not found', 'error')
            return
        end

        local ok, arr = pcall(json.decode, result[1].stocking or '[]')
        if not ok or type(arr) ~= 'table' then
            TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'Invalid business data', 'error')
            return
        end

        local function _coords(v)
            if type(v) == "vector3" then
                return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0 }
            end
            if type(v) == "table" and v.x ~= nil and v.y ~= nil and v.z ~= nil then
                return { x = tonumber(v.x) or 0.0, y = tonumber(v.y) or 0.0, z = tonumber(v.z) or 0.0 }
            end
            return nil
        end

        local function near(a, b)
            a = _coords(a)
            b = _coords(b)
            if not a or not b then return false end
            return math.abs(a.x - b.x) < 2.0
               and math.abs(a.y - b.y) < 2.0
               and math.abs(a.z - b.z) < 2.0
        end

        local function decodeStock(sd)
            if type(sd) == "string" then
                local ok2, decoded = pcall(json.decode, sd)
                if ok2 and type(decoded) == "table" then
                    return decoded
                end
                return {}
            end
            if type(sd) == "table" then return sd end
            return {}
        end

        local function countStock(node)
            if type(node) ~= "table" then return 0 end
            local sd = decodeStock(node.StockedData)
            local c = 0
            for _, v in pairs(sd) do
                if type(v) == "table" and (tonumber(v.quantity) or 0) > 0 then
                    c = c + 1
                end
            end
            return c
        end

        local main = Data.MainData or {}

        local function nodeBelongs(n)
            if type(n) ~= "table" then return false end
            if n.Business == nil then return true end -- DB row already scopes it
            return tostring(n.Business):lower() == tostring(businessJob):lower()
        end

        -- Prefer exact node match by Target/PedCoords/Heading
        local nodeIndex, node
        local bestIndex, bestNode, bestScore = nil, nil, -1

        for i, n in ipairs(arr) do
            if nodeBelongs(n) then
                local score = 0
                if near(n.Target, main.Target) then score = score + 3 end
                if near(n.PedCoords, main.PedCoords) then score = score + 2 end
                if n.Heading ~= nil and main.Heading ~= nil and n.Heading == main.Heading then score = score + 1 end
                if score > bestScore then
                    bestScore = score
                    bestIndex, bestNode = i, n
                end
            end
        end

        if bestScore > 0 then
            nodeIndex, node = bestIndex, bestNode
        end

        -- Fallback: pick first node that has any stock
        if not node then
            for i, n in ipairs(arr) do
                if nodeBelongs(n) and countStock(n) > 0 then
                    nodeIndex, node = i, n
                    break
                end
            end
        end

        -- Final fallback: first node
        if not node then
            for i, n in ipairs(arr) do
                if nodeBelongs(n) then
                    nodeIndex, node = i, n
                    break
                end
            end
        end

        if not node then
            TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'Shop node not found', 'error')
            return
        end

        if node.Business == nil then
            node.Business = businessJob
        end

        if _pug_boolish(node.OfflinePurchasesOnly) and PugBusinessHasOnlineEmployee(businessJob) then
            TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'This shop is only available when business staff are offline', 'error')
            return
        end

        -- Ensure StockedData is a table, and decode it if it was stored as JSON string inside the node
        if type(node.StockedData) == "string" then
            local ok2, decoded = pcall(json.decode, node.StockedData)
            if ok2 and type(decoded) == "table" then
                node.StockedData = decoded
            else
                node.StockedData = {}
            end
        elseif type(node.StockedData) ~= "table" then
            node.StockedData = {}
        end

        -- Find item in stock (works for arrays and dictionaries; normalized compare)
        local idx, rec

        -- Direct dictionary hit (if keyed by item name)
        local direct = node.StockedData[wantedRaw] or node.StockedData[wantedKey]
        if type(direct) == "table" and direct.item ~= nil then
            rec = direct
            idx = (node.StockedData[wantedRaw] == direct and wantedRaw) or wantedKey
        else
            for k, s in pairs(node.StockedData) do
                if type(s) == "table" and norm(s.item) == wantedKey then
                    idx, rec = k, s
                    break
                end
            end
        end

        if not rec then
            TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'Item not found in stock', 'error')
            return
        end

        rec.quantity = math.max(0, tonumber(rec.quantity) or 0)
        rec.cost     = math.max(0, tonumber(rec.cost) or 0)

        if rec.quantity < selectedQuantity then
            TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'Not enough stock', 'error')
            return
        end

        local totalCost = rec.cost * selectedQuantity
        local paymentType = (Framework == "ESX") and "money" or "cash"
        local playerMoney = PugBusinessCreator_GetWrappedPlayerMoney(Player, paymentType)

        if playerMoney < totalCost then
            local MissingMoney = math.ceil(totalCost - playerMoney)
            TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'You are missing $' .. MissingMoney, 'error')
            return
        end

        local MetaData = Data.MetaData
        local giveItem = rec.item
        if Framework == "QBCore" and type(PugBusinessResolveQbInventoryItemName) == "function" then
            giveItem = PugBusinessResolveQbInventoryItemName(src, giveItem)
            if not giveItem then
                TriggerClientEvent('Pug:client:ShowBusinessNotify', src, Config.LangT["InvalidPurchaseData"], 'error')
                print("[pug-businesscreator] Ambiguous stock item. Select the exact item name in the creator: " .. tostring(rec.item))
                return
            end
        end

        if totalCost > 0 and (Framework == "QBCore" or Framework == "ESX") then
            local removed = Player.RemoveMoney(paymentType, totalCost)
            if removed == false then
                TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'Could not remove payment from your wallet', 'error')
                return
            end
        end

        if Config.InventoryType == "tgiann-inventory" and GetResourceState("tgiann-inventory") == 'started' then
            exports["tgiann-inventory"]:AddItem(src, giveItem, selectedQuantity, false, MetaData)
        elseif Config.InventoryType == "ox_inventory" and GetResourceState("ox_inventory") == 'started' then
            exports.ox_inventory:AddItem(src, giveItem, selectedQuantity, MetaData)
        elseif Config.InventoryType == "qs-inventory" then
            exports['qs-inventory']:AddItem(src, giveItem, selectedQuantity, false, MetaData)
        elseif Config.InventoryType == "codem-inventory" then
            exports['codem-inventory']:AddItem(src, giveItem, selectedQuantity)
        elseif Config.InventoryType == "qb-inventory" and GetResourceState("qb-inventory") == 'started' then
            exports["qb-inventory"]:AddItem(src, giveItem, selectedQuantity, false, MetaData, "pug-businesscreator")
        elseif Framework == "QBCore" then
            Player.AddItem(giveItem, selectedQuantity, false, MetaData)
        elseif Framework == "ESX" then
            Player.AddItem(giveItem, selectedQuantity)
        end

        node.money = (tonumber(node.money) or 0) + totalCost
        rec.quantity = rec.quantity - selectedQuantity

        -- Remove if depleted (supports array OR dictionary)
        if rec.quantity <= 0 and idx ~= nil then
            if type(idx) == "number" then
                table.remove(node.StockedData, idx)
            else
                node.StockedData[idx] = nil
            end
        end

        arr[nodeIndex] = node

        MySQL.Async.execute('UPDATE pug_businesses SET stocking = @stocking WHERE job = @job', {
            ['@stocking'] = json.encode(arr),
            ['@job'] = businessJob
        })

        local sendStock = json.decode(json.encode(node.StockedData))
        local NewInfo = {
            Business    = businessJob,
            Feature     = "stocking",
            Target      = node.Target,
            PedCoords   = node.PedCoords,
            Animation   = node.Animation,
            Heading     = node.Heading,
            StockedData = sendStock,
            money       = node.money or 0,
            EntryIndex  = nodeIndex,
        }
        PugStockingCopyTargetMetadata(NewInfo, node)

        TriggerClientEvent('Pug:client:UpdateBusinessStock', src, NewInfo)
        TriggerClientEvent('Pug:client:ShowBusinessNotify', src,
            ('You bought %d %s for $%d'):format(selectedQuantity, giveItem, totalCost),
            'success'
        )
    end)
end)


RegisterNetEvent('Pug:server:SaveApplications', function(job, Info, Results)
    local src = source
    MySQL.Async.fetchAll('SELECT application FROM pug_businesses WHERE job = @job', {
        ['@job'] = job
    }, function(result)
        if result and #result > 0 then
            local Applications = json.decode(result[1].application)
            Applications = {
                Heading = Applications[1].Heading,
                Target = Applications[1].Target,
                PedCoords = Applications[1].PedCoords,
                Business = job,
                Feature = "application",
                Animation = Applications[1].Animation,
                ApplicationData = Info or {},
                TestResults = Results or {}
            }
            MySQL.Async.execute('UPDATE pug_businesses SET application = @application WHERE job = @job', {
                ['@application'] = json.encode({Applications}),
                ['@job'] = job
            })

            Wait(100)
            local result2 = PugGetBusinessDataForTablet()
            if result2[1] ~= nil then
                for key, v in pairs(result2) do
                    for k, _ in pairs(v) do
                        if k == "id" or k == "creator" or k == "whiteboard" then
                        else
                            if result2[key]["job"] == job then
                                if k == "application" then
                                    TriggerClientEvent("Pug:client:CreateAllTargets"..k, -1, v)
                                    break
                                end
                            end
                        end
                    end
                end
                TriggerClientEvent("Pug:client:UpdateAllBsuinessData",-1, result2)
            end
        else
            TriggerClientEvent('Pug:client:ReceiveApplications', src, {})
        end
    end)
end)

local function GetBusinessCreatorStatsBalance(jobName, isGang)
    if type(PugBossMenu_GetSocietyBalance) == "function" then
        return tonumber(PugBossMenu_GetSocietyBalance(jobName, isGang)) or 0
    end
    return 0
end

RegisterNetEvent('Pug:Server:GetJobStats', function(Type)
    local src = source
    local jobStats = {}
    
    if Framework == "QBCore" then
        for jobName, jobData in pairs(FWork.Shared.Jobs) do
            jobStats[jobName] = {}
            for grade, gradeData in pairs(jobData.grades) do
                local count = MySQL.Sync.fetchScalar('SELECT COUNT(*) FROM players WHERE JSON_EXTRACT(job, "$.name") = @job AND JSON_EXTRACT(job, "$.grade.level") = @grade', {
                    ['@job'] = jobName,
                    ['@grade'] = tonumber(grade)
                }) or 0
                table.insert(jobStats[jobName], {grade = gradeData.name, count = count})
            end
        end

        if Type == "balance" then
            for jobName, _ in pairs(FWork.Shared.Jobs) do
                if jobStats[jobName] then
                    jobStats[jobName].bank_balance = GetBusinessCreatorStatsBalance(jobName, false)
                end
            end
        end
    elseif Framework == "ESX" then
        local Jobs = {}
        local jobGrades = {}

        local jobs = MySQL.query.await('SELECT * FROM jobs')
        for _, v in pairs(jobs) do
            Jobs[v.name] = v
            Jobs[v.name].grades = {}
        end

        local jobGrades = MySQL.query.await('SELECT * FROM job_grades')
        for _, v in pairs(jobGrades) do
            if Jobs[v.job_name] then
                Jobs[v.job_name].grades[tostring(v.grade)] = v
            else
                print(('[^3WARNING^7] Ignoring job grades for ^5"%s"^0 due to missing job'):format(v.job_name))
            end
        end

        for _, v in pairs(Jobs) do
            if FWork.Table.SizeOf(v.grades) == 0 then
                Jobs[v.name] = nil
                print(('[^3WARNING^7] Ignoring job ^5"%s"^0 due to no job grades found'):format(v.name))
            end
        end

        if not Jobs then
            FWork.Jobs['unemployed'] = {label = 'Unemployed', 
                grades = {
                    ['0'] = {grade = 0, label = 'Unemployed', salary = 200, skin_male = {}, skin_female = {}}
                }
            }
        else
            FWork.Jobs = Jobs
        end

        for jobName, jobData in pairs(FWork.Jobs) do
            jobStats[jobName] = {}
            for grade, gradeData in pairs(jobData.grades) do
                local count = MySQL.Sync.fetchScalar('SELECT COUNT(*) FROM users WHERE job = @job AND job_grade = @grade', {
                    ['@job'] = jobName,
                    ['@grade'] = tonumber(grade)
                }) or 0
                table.insert(jobStats[jobName], {grade = gradeData.label, count = count})
            end
        end

        if Type == "balance" then
            for jobName, _ in pairs(FWork.Jobs) do
                if jobStats[jobName] then
                    jobStats[jobName].bank_balance = GetBusinessCreatorStatsBalance(jobName, false)
                end
            end
        end
    end

    TriggerClientEvent('receiveJobStats', src, jobStats)
end)


--=========================================================
-- Popular Jobs (DB-backed): online/offline/all filtering
--=========================================================
local _pug_popularJobsCache = {
    ts = 0,
    counts = nil,
    total = 0,
}

local function _pug_now_ms()
    return GetGameTimer()
end

local function _pug_mysql_query(sql, params)
    local ok, res = pcall(function()
        return MySQL.query.await(sql, params)
    end)
    if not ok then
        if Config and Config.Debug then
            print(("[Pug BusinessCreator] PopularJobs DB query failed: %s"):format(res))
        end
        return nil
    end
    return res or {}
end

local function _pug_decode_job_name(value)
    if value == nil then
        return nil
    end
    if type(value) ~= "string" then
        return tostring(value)
    end

    local s = value:gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" then
        return nil
    end

    if s:sub(1, 1) == "{" then
        local ok, obj = pcall(function()
            return json.decode(s)
        end)
        if ok and type(obj) == "table" and obj.name and tostring(obj.name) ~= "" then
            return tostring(obj.name)
        end
    end

    return s
end

local function _pug_get_db_job_counts()
    local ttl = 30000
    if _pug_popularJobsCache.counts and (_pug_now_ms() - (_pug_popularJobsCache.ts or 0)) < ttl then
        return _pug_popularJobsCache.counts, _pug_popularJobsCache.total
    end

    local counts = {}
    local total = 0

    if Framework == "QBCore" then
        local rows = _pug_mysql_query([[
            SELECT
                JSON_UNQUOTE(JSON_EXTRACT(job, '$.name')) AS job,
                COUNT(*) AS count
            FROM players
            GROUP BY JSON_UNQUOTE(JSON_EXTRACT(job, '$.name'))
        ]])

        local needsFallback = (rows == nil) or (#rows == 0)
        if not needsFallback then
            for _, row in ipairs(rows) do
                if row.job == nil then
                    needsFallback = true
                    break
                end
            end
        end

        if needsFallback then
            local all = _pug_mysql_query("SELECT job FROM players") or {}
            for _, row in ipairs(all) do
                local job = _pug_decode_job_name(row.job) or "unemployed"
                counts[job] = (counts[job] or 0) + 1
                total = total + 1
            end
        else
            for _, row in ipairs(rows) do
                local job = _pug_decode_job_name(row.job) or "unemployed"
                local c = tonumber(row.count) or 0
                counts[job] = c
                total = total + c
            end
        end
    else
        local rows = _pug_mysql_query([[
            SELECT job AS job, COUNT(*) AS count
            FROM users
            GROUP BY job
        ]]) or {}

        for _, row in ipairs(rows) do
            local job = _pug_decode_job_name(row.job) or "unemployed"
            local c = tonumber(row.count) or 0
            counts[job] = c
            total = total + c
        end
    end

    _pug_popularJobsCache.ts = _pug_now_ms()
    _pug_popularJobsCache.counts = counts
    _pug_popularJobsCache.total = total

    return counts, total
end

local function _pug_get_online_job_counts()
    local counts = {}
    local total = 0
    local onDutyTotal = 0

    for _, src in pairs(Config.FrameworkFunctions.GetPlayers()) do
        local jobName = "unemployed"

        if Framework == "QBCore" then
            local ply = FWork.Functions.GetPlayer(src)
            if ply and ply.PlayerData and ply.PlayerData.job and ply.PlayerData.job.name then
                jobName = tostring(ply.PlayerData.job.name)
                if ply.PlayerData.job.onduty then
                    onDutyTotal = onDutyTotal + 1
                end
            end
        else
            local ply = FWork.GetPlayerFromId(src)
            if ply and ply.job and ply.job.name then
                jobName = tostring(ply.job.name)
            end
            onDutyTotal = onDutyTotal + 1
        end

        counts[jobName] = (counts[jobName] or 0) + 1
        total = total + 1
    end

    return counts, total, onDutyTotal
end

local function _pug_to_sorted_list(counts, requestedJobs, top)
    local list = {}
    local seen = {}

    if type(requestedJobs) == "table" and requestedJobs[1] ~= nil then
        for _, j in ipairs(requestedJobs) do
            j = tostring(j or ""):gsub("^%s+", ""):gsub("%s+$", "")
            if j ~= "" and not seen[j] then
                seen[j] = true
                table.insert(list, { job = j, count = tonumber(counts[j] or 0) or 0 })
            end
        end
    else
        for job, c in pairs(counts) do
            table.insert(list, { job = tostring(job), count = tonumber(c) or 0 })
        end
    end

    table.sort(list, function(a, b)
        if a.count == b.count then
            return a.job < b.job
        end
        return a.count > b.count
    end)

    top = tonumber(top) or 12
    if top > 0 and #list > top then
        for i = #list, top + 1, -1 do
            list[i] = nil
        end
    end

    return list
end

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:GetPopularJobs', function(source, cb, filter, jobs, top)
    filter = tostring(filter or "all"):lower()
    if filter ~= "online" and filter ~= "offline" then
        filter = "all"
    end

    local dbCounts, dbTotal = _pug_get_db_job_counts()
    local onlineCounts, onlineTotal, onDutyTotal = _pug_get_online_job_counts()

    local selectedCounts = {}
    local totalPlayers = 0

    if filter == "online" then
        selectedCounts = onlineCounts
        totalPlayers = onlineTotal
    elseif filter == "offline" then
        totalPlayers = math.max((dbTotal or 0) - (onlineTotal or 0), 0)
        for job, totalCount in pairs(dbCounts) do
            local off = (tonumber(totalCount) or 0) - (tonumber(onlineCounts[job] or 0) or 0)
            if off < 0 then off = 0 end
            selectedCounts[job] = off
        end
    else
        selectedCounts = dbCounts
        totalPlayers = dbTotal or 0
    end

    local subsetTotalPlayers = totalPlayers
    if type(jobs) == "table" and jobs[1] ~= nil then
        subsetTotalPlayers = 0
        local seen = {}
        for _, j in ipairs(jobs) do
            j = tostring(j or ""):gsub("^%s+", ""):gsub("%s+$", "")
            if j ~= "" and not seen[j] then
                seen[j] = true
                subsetTotalPlayers = subsetTotalPlayers + (tonumber(selectedCounts[j] or 0) or 0)
            end
        end
    end

    local payload = {
        filter = filter,
        totalPlayers = subsetTotalPlayers,
        globalTotalPlayers = totalPlayers,
        onlinePlayers = onlineTotal or 0,
        offlinePlayers = math.max((dbTotal or 0) - (onlineTotal or 0), 0),
        onDutyPlayers = onDutyTotal or 0,
        jobs = _pug_to_sorted_list(selectedCounts, jobs, top),
    }

    cb(payload)
end)



RegisterNetEvent("Pug:Server:SendLbPhoneMailBusiness", function(CID, emailData)
    local src = source
    local ToLbPhoneNumber = exports["lb-phone"]:GetEquippedPhoneNumber(CID)
    local ToLbPhoneEmail = exports["lb-phone"]:GetEmailAddress(tostring(ToLbPhoneNumber))
    exports["lb-phone"]:SendMail({
        to = ToLbPhoneEmail,
        subject = emailData.subject,
        sender = emailData.sender,
        message = emailData.message,
    })
end)

RegisterNetEvent("Pug:Server:SendyseriesMailBusiness", function(CID, emailData)
    local receiverType = "phoneNumber"
    -- param: identifier string The identifier of the player(citizenid, identifier)
    -- return: string The phone number of the player
    local receiver = exports.yseries:GetPhoneNumberByIdentifier(tostring(CID))

    exports["yseries"]:SendMail({
        title = emailData.subject,
        sender = emailData.sender,
        senderDisplayName = emailData.sender,
        content = emailData.message,
    }, receiverType, receiver)
end)

local function GetPlayerSourceByCID(cid)
    if Framework == "ESX" then
        local xPlayers = FWork.GetPlayers()
        for _, playerId in ipairs(xPlayers) do
            local xPlayer = FWork.GetPlayerFromId(playerId)
            if xPlayer then
                if tostring(FWork.GetIdentifier(playerId)) == tostring(cid) then
                    return playerId
                end
            end
        end
        return nil 
    else
        local players = FWork.Functions.GetPlayers()
        for _, playerId in ipairs(players) do
            local player = FWork.Functions.GetPlayer(playerId)
            if player then
                if tostring(player.PlayerData.citizenid) == tostring(cid) then
                    return playerId
                end
            end
        end
        return nil
    end
end

RegisterNetEvent("Pug:Server:SendOkPhoneMailBusiness", function(CID, emailData)
    local src = source
    local OtherPlayerSource = GetPlayerSourceByCID(CID)
    if OtherPlayerSource then
        local imei = exports.okokPhone:getImeiFromSource(tonumber(OtherPlayerSource))
        if not imei then return end
        local PlayerEmail = MySQL.prepare.await("SELECT email FROM okokphone_phones WHERE imei = ? LIMIT 1", {imei})
        if not PlayerEmail then return end
        local SenderImei = exports.okokPhone:getImeiFromSource(src)
        if not SenderImei then return end
        local SenderEmail = MySQL.prepare.await("SELECT email FROM okokphone_phones WHERE imei = ? LIMIT 1", {SenderImei})
        if not SenderEmail then return end
        local email = {
            sender = SenderEmail,
            recipients = {PlayerEmail},
            subject = emailData.subject,
            body = emailData.message,
        }
        exports.okokPhone:sendEmail(email)
    end
end)

RegisterNetEvent('Pug:server:CollectShopMoney', function(Data)
    local src = source
    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if not Player then return end

    if Framework == "QBCore" then
        local BossPlayer = FWork.Functions.GetPlayer(src)
        if not BossPlayer or not BossPlayer.PlayerData or not BossPlayer.PlayerData.job or not BossPlayer.PlayerData.job.isboss then
            TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'You need the boss rank to remove this money', 'error')
            return
        end
    elseif Framework == "ESX" then
        local xPlayer = FWork.GetPlayerFromId(src)
        if not xPlayer or not xPlayer.job or xPlayer.job.grade_name ~= 'boss' then
            TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'You need the boss rank to remove this money', 'error')
            return
        end
    end

    local function ResolveJobAndInfo(payload)
        if type(payload) ~= "table" then return nil, nil end

        local job = payload.job or payload.Job
        if not job and payload.args and type(payload.args) == "table" then
            job = payload.args.job or payload.args.Job
        end

        local info = nil
        if payload.args and type(payload.args) == "table" then
            info = payload.args.Info or payload.args.info
        end
        if not info and payload.Info then info = payload.Info end
        if not info and payload.info then info = payload.info end

        if not job and type(info) == "table" then
            job = info.Business or info.job or info.Job
        end

        if job then job = tostring(job) end
        return job, info
    end

    local ThisJob, MenuInfo = ResolveJobAndInfo(Data)
    if not ThisJob then
        TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'Missing business job', 'error')
        return
    end

    MySQL.Async.fetchAll('SELECT stocking FROM pug_businesses WHERE job = @job', {
        ['@job'] = ThisJob
    }, function(result)
        if not (result and result[1]) then
            TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'Business not found', 'error')
            return
        end

        local stockingData = {}
        local ok, decoded = pcall(json.decode, result[1].stocking or "[]")
        if ok and type(decoded) == "table" then
            stockingData = decoded
        end

        local target = MenuInfo and MenuInfo.Target or nil
        local nodeIndex = nil
        if type(target) == "table" and target.x and target.y and target.z then
            local t = vector3(target.x, target.y, target.z)
            local bestDist = 99999.0
            for i, node in ipairs(stockingData) do
                if node and node.Target then
                    local n = vector3(node.Target.x, node.Target.y, node.Target.z)
                    local dist = #(t - n)
                    if dist < 0.7 and dist < bestDist then
                        bestDist = dist
                        nodeIndex = i
                    end
                end
            end
        end

        local collectedMoney = 0
        local updatedNodes = {}

        if nodeIndex then
            local node = stockingData[nodeIndex]
            collectedMoney = tonumber(node and node.money) or 0
            if collectedMoney > 0 then
                node.money = 0
                updatedNodes[#updatedNodes + 1] = node
            end
        else
            for _, node in ipairs(stockingData) do
                local m = tonumber(node and node.money) or 0
                if m > 0 then
                    collectedMoney = collectedMoney + m
                    node.money = 0
                    updatedNodes[#updatedNodes + 1] = node
                end
            end
        end

        if collectedMoney <= 0 then
            TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'There is no money to collect from the shop', 'error')
            return
        end

        if Framework == "ESX" then
            Player.AddMoney('money', collectedMoney)
        else
            Player.AddMoney('cash', collectedMoney)
        end

        MySQL.Async.execute('UPDATE pug_businesses SET stocking = @stocking WHERE job = @job', {
            ['@stocking'] = json.encode(stockingData),
            ['@job'] = ThisJob
        })

        TriggerEvent('qb-log:server:CreateLog', 'business-stocked-money', "business stocked money", 'green', GetPlayerName(src) .. " collected $" .. collectedMoney .. " from " .. ThisJob .. " stocking stash")
        if type(PugBusinessCreator_AddBusinessLog) == "function" then
            PugBusinessCreator_AddBusinessLog(ThisJob, "stocking_collect", src, ("Collected $%s from stocking stash"):format(tostring(collectedMoney)), {
                amount = collectedMoney,
                nodeCount = #updatedNodes,
            })
        end
        TriggerClientEvent('Pug:client:ShowBusinessNotify', src, 'You have collected $' .. collectedMoney .. ' from the shop', 'success')

        for _, node in ipairs(updatedNodes) do
            local NewInfo = {
                Business = node.Business or ThisJob,
                Feature = "stocking",
                Target = node.Target,
                PedCoords = node.PedCoords,
                Animation = node.Animation,
                Heading = node.Heading,
                StockedData = node.StockedData,
                money = node.money or 0,
                EntryIndex = nodeIndex,
            }
            PugStockingCopyTargetMetadata(NewInfo, node)
            TriggerClientEvent('Pug:client:UpdateBusinessStock', src, NewInfo)
        end
    end)
end)


local PugBusinessOrders = {}
local PugBusinessOrdersSeq = 0

local function PugOrdersLower(value)
    return tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
end

local function PugOrdersFindNode(nodes, entryIndex, target)
    if type(nodes) ~= "table" then return nil, nil end

    local requestedIndex = tonumber(entryIndex)
    if requestedIndex and type(nodes[requestedIndex]) == "table" then
        return nodes[requestedIndex], requestedIndex
    end

    local requestedTarget = PugFeatureTargetVector(target)
    if requestedTarget then
        local bestNode, bestIndex, bestDist = nil, nil, 99999.0
        for i, node in pairs(nodes) do
            if type(node) == "table" then
                local nodeTarget = PugFeatureTargetVector(node.Target)
                if nodeTarget then
                    local dist = #(nodeTarget - requestedTarget)
                    if dist < 0.9 and dist < bestDist then
                        bestNode, bestIndex, bestDist = node, i, dist
                    end
                end
            end
        end
        if bestNode then return bestNode, bestIndex end
    end

    for i, node in pairs(nodes) do
        if type(node) == "table" then
            return node, i
        end
    end

    return nil, nil
end

local function PugOrdersNormalizeOrderItems(raw)
    local items = _pug_normalize_supplies(raw or {}) or {}
    for _, item in ipairs(items) do
        item.amount = 1
    end
    return items
end

local function PugOrdersGiveItem(src, Player, item, amount)
    item = tostring(item or "")
    amount = math.floor(tonumber(amount) or 0)
    if item == "" or amount <= 0 then return false end

    if GetResourceState("tgiann-inventory") == 'started' then
        exports["tgiann-inventory"]:AddItem(src, item, amount)
    elseif GetResourceState("ox_inventory") == 'started' then
        exports.ox_inventory:AddItem(src, item, amount)
    elseif Config.InventoryType == "qs-inventory" then
        exports['qs-inventory']:AddItem(src, item, amount)
    elseif Config.InventoryType == "codem-inventory" then
        exports['codem-inventory']:AddItem(src, item, amount)
    elseif Framework == "QBCore" then
        Player.AddItem(item, amount)
    elseif Framework == "ESX" then
        Player.AddItem(item, amount)
    end

    return true
end

local function PugOrdersGetDelaySeconds()
    local delay = math.floor(tonumber(Config and Config.OrdersPackageDelay) or 0)
    if delay < 0 then delay = 0 end
    return delay
end

local function PugOrdersFormatDelay(seconds)
    seconds = math.floor(tonumber(seconds) or 0)
    if seconds <= 0 then return BusinessTranslate("OrderDelayNow") end
    if seconds < 60 then
        return BusinessTranslate(seconds == 1 and "OrderDelaySecond" or "OrderDelaySeconds", seconds)
    end

    local minutes = math.floor(seconds / 60)
    local remaining = seconds % 60
    if remaining <= 0 then
        return BusinessTranslate(minutes == 1 and "OrderDelayMinute" or "OrderDelayMinutes", minutes)
    end
    return BusinessTranslate("OrderDelayMinutesSeconds", minutes, remaining)
end

local function PugOrdersGetPlayerJobName(src)
    if not Config or not Config.FrameworkFunctions or type(Config.FrameworkFunctions.GetPlayer) ~= "function" then
        return nil
    end

    local ok, Player = pcall(Config.FrameworkFunctions.GetPlayer, tonumber(src) or src)
    if not ok or not Player or not Player.PlayerData or not Player.PlayerData.job then
        return nil
    end

    return Player.PlayerData.job.name
end

local function PugOrdersIsBusinessEmployee(src, businessJob)
    return PugOrdersLower(PugOrdersGetPlayerJobName(src)) == PugOrdersLower(businessJob)
end

local function PugOrdersCanUseBusiness(src, businessJob)
    if PugOrdersIsBusinessEmployee(src, businessJob) then
        return true
    end
    return HasPermission(src)
end

local function PugOrdersGetPlayers()
    if Config and Config.FrameworkFunctions and type(Config.FrameworkFunctions.GetPlayers) == "function" then
        local ok, players = pcall(Config.FrameworkFunctions.GetPlayers)
        if ok and type(players) == "table" then
            return players
        end
    end

    return GetPlayers() or {}
end

local function PugOrdersBuildPickupPayload(order, message)
    return {
        orderId = order.orderId,
        business = order.business,
        coords = order.coords,
        heading = order.heading,
        prop = order.prop,
        exactPlacement = order.pickupExactPlacement == true,
        total = order.total,
        message = message,
    }
end

local function PugOrdersSendPickupToEmployees(order, message)
    if type(order) ~= "table" or PugOrdersLower(order.business) == "" then return end

    local payload = PugOrdersBuildPickupPayload(order, message)
    local sent = {}

    for _, playerId in pairs(PugOrdersGetPlayers()) do
        local target = tonumber(playerId) or playerId
        if PugOrdersIsBusinessEmployee(target, order.business) then
            TriggerClientEvent("Pug:client:BusinessOrders:SpawnPickup", target, payload)
            sent[tostring(target)] = true
        end
    end

    local sourceId = tonumber(order.source)
    if sourceId and GetPlayerName(sourceId) and not sent[tostring(sourceId)] and HasPermission(sourceId) then
        TriggerClientEvent("Pug:client:BusinessOrders:SpawnPickup", sourceId, payload)
    end
end

local function PugOrdersMarkReady(orderId)
    local order = PugBusinessOrders[orderId]
    if type(order) ~= "table" or order.status ~= "pending" then return end

    order.status = "ready"
    order.ready = os.time()
    PugOrdersSendPickupToEmployees(order, BusinessTranslate("OrderPackageReady"))
end

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessOrders:GetAppearance', function(source, cb, data)
    local businessJob = PugNormalizeBusinessJobName(type(data) == "table" and (data.business or data.job or data.Business) or data)
    if not businessJob then
        cb({ theme = "creator" })
        return
    end

    local theme = "creator"
    local ok, rows = pcall(function()
        return MySQL.query.await('SELECT theme FROM pug_businesstablet_settings WHERE LOWER(job) = ? LIMIT 1', { businessJob:lower() })
    end)

    if ok and rows and rows[1] and rows[1].theme then
        theme = tostring(rows[1].theme or "creator")
    end

    cb({ theme = theme })
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessOrders:Checkout', function(source, cb, data)
    local src = source
    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if not Player or type(data) ~= "table" then
        cb({ ok = false, message = "Unable to place this order." })
        return
    end

    local businessJob = PugNormalizeBusinessJobName(data.business or data.job or data.Business)
    if not businessJob then
        cb({ ok = false, message = "Business not found." })
        return
    end

    if not PugOrdersCanUseBusiness(src, businessJob) then
        cb({ ok = false, message = "You are not employed here." })
        return
    end

    local rows = MySQL.query.await('SELECT orders FROM pug_businesses WHERE LOWER(job) = ? LIMIT 1', { businessJob:lower() }) or {}
    if not rows[1] then
        cb({ ok = false, message = "Business not found." })
        return
    end

    local nodes = PugDecodeBusinessFeatureList(rows[1].orders)
    local node = PugOrdersFindNode(nodes, data.entryIndex or data.EntryIndex, data.target or data.Target)
    if type(node) ~= "table" then
        cb({ ok = false, message = "Order station not found." })
        return
    end

    local orderItems = PugOrdersNormalizeOrderItems(node.OrderData or node.SuppliesData)
    if #orderItems < 1 then
        cb({ ok = false, message = "No order items are configured." })
        return
    end

    local available = {}
    for _, item in ipairs(orderItems) do
        local key = PugOrdersLower(item.item)
        if key ~= "" then
            available[key] = {
                item = item.item,
                amount = 1,
                price = math.max(0, math.floor(tonumber(item.price) or 0)),
            }
        end
    end

    local cart = type(data.cart) == "table" and data.cart or {}
    local finalItems = {}
    local totalCost = 0

    for _, row in ipairs(cart) do
        if type(row) == "table" then
            local rec = available[PugOrdersLower(row.item or row.name)]
            local qty = math.floor(tonumber(row.quantity or row.amount) or 0)
            if rec and qty > 0 then
                totalCost = totalCost + (rec.price * qty)
                finalItems[#finalItems + 1] = {
                    item = rec.item,
                    amount = rec.amount * qty,
                }
            end
        end
    end

    if totalCost <= 0 or #finalItems < 1 then
        cb({ ok = false, message = "Add at least one valid item to the cart." })
        return
    end

    if type(PugBossMenu_EnsureSocietyAccount) == "function" then
        PugBossMenu_EnsureSocietyAccount(businessJob, false)
    end

    if type(PugBossMenu_RemoveSocietyMoney) ~= "function" or not PugBossMenu_RemoveSocietyMoney(businessJob, totalCost, false, "Supply order purchase") then
        cb({ ok = false, message = "The business account does not have enough money." })
        return
    end

    PugBusinessOrdersSeq = PugBusinessOrdersSeq + 1
    local orderId = ("%s:%s:%s:%s"):format(businessJob, tostring(src), tostring(os.time()), tostring(PugBusinessOrdersSeq))
    local pickupCoords = node.PickupCoords or node.SecondCoords or node.Target
    local pickupHeading = tonumber(node.PickupHeading or node.SecondHeading or node.Heading) or 0.0
    local pickupProp = tostring(node.PickupProp or (Config and Config.OrdersBoxProp) or "prop_cs_cardbox_01")
    local pickupExactPlacement = _pug_boolish(node.PickupExactPlacement or node.PickupExact or node.ExactPlacement)
    local delaySeconds = PugOrdersGetDelaySeconds()
    local now = os.time()

    PugBusinessOrders[orderId] = {
        orderId = orderId,
        source = src,
        business = businessJob,
        items = finalItems,
        total = totalCost,
        created = now,
        readyAt = now + delaySeconds,
        status = "pending",
        coords = pickupCoords,
        heading = pickupHeading,
        prop = pickupProp,
        pickupExactPlacement = pickupExactPlacement,
        collecting = false,
    }

    if delaySeconds > 0 then
        CreateThread(function()
            Wait(delaySeconds * 1000)
            PugOrdersMarkReady(orderId)
        end)
    else
        PugOrdersMarkReady(orderId)
    end

    TriggerEvent('qb-log:server:CreateLog', 'business-orders', "business order", 'green', GetPlayerName(src) .. " ordered $" .. totalCost .. " from " .. businessJob)
    if type(PugBusinessCreator_AddBusinessLog) == "function" then
        PugBusinessCreator_AddBusinessLog(businessJob, "supply_order_created", src, ("Supply order placed for $%s"):format(tostring(totalCost)), {
            amount = totalCost,
            itemCount = #finalItems,
            orderId = orderId,
            readyAt = now + delaySeconds,
        })
    end
    if delaySeconds > 0 then
        cb({ ok = true, message = BusinessTranslate("OrderPlacedDelayed", PugOrdersFormatDelay(delaySeconds)) })
    else
        cb({ ok = true, message = BusinessTranslate("OrderPlacedPickup") })
    end
end)

RegisterNetEvent("Pug:server:BusinessOrders:Collect", function(orderId)
    local src = source
    orderId = tostring(orderId or "")
    local order = PugBusinessOrders[orderId]
    if not order then
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Order not found.", "error")
        return
    end

    if order.status ~= "ready" then
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "This order is not ready yet.", "error")
        return
    end

    if order.collecting then
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Someone is already grabbing this order.", "error")
        return
    end

    if not PugOrdersCanUseBusiness(src, order.business) then
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "You are not employed here.", "error")
        return
    end

    local pickupVec = PugFeatureTargetVector(order.coords)
    if pickupVec then
        local ped = GetPlayerPed(src)
        if ped and ped ~= 0 then
            local playerCoords = GetEntityCoords(ped)
            if #(playerCoords - pickupVec) > 4.0 then
                TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "You are too far from the order pickup.", "error")
                return
            end
        end
    end

    order.collecting = src

    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if not Player then
        order.collecting = false
        return
    end

    local items = order.items or {}
    PugBusinessOrders[orderId] = nil
    TriggerClientEvent("Pug:client:BusinessOrders:PickupCollected", -1, orderId)

    for _, item in ipairs(items) do
        PugOrdersGiveItem(src, Player, item.item, item.amount)
    end

    if type(PugBusinessCreator_AddBusinessLog) == "function" then
        PugBusinessCreator_AddBusinessLog(order.business, "supply_order_collected", src, "Supply order package collected", {
            orderId = orderId,
            itemCount = #items,
        })
    end
    TriggerClientEvent("Pug:client:ShowBusinessNotify", src, BusinessTranslate("OrderCollected"), "success")
end)

CreateThread(function()
    while true do
        Wait(600000)
        local now = os.time()
        for orderId, order in pairs(PugBusinessOrders) do
            if type(order) ~= "table" or (now - (tonumber(order.created) or now)) > 1800 then
                PugBusinessOrders[orderId] = nil
                TriggerClientEvent("Pug:client:BusinessOrders:PickupCollected", -1, orderId)
            end
        end
    end
end)

local PugBusinessNPCOrders = {}
local PugBusinessNPCOrdersSeq = 0

local function PugNPCOrdersConfig()
    Config.NPCOrders = Config.NPCOrders or {}
    return Config.NPCOrders
end

local function PugNPCOrdersRangeSeconds(range, fallbackMin, fallbackMax)
    range = type(range) == "table" and range or {}
    local min = math.floor(tonumber(range.min or range.Min or range[1]) or fallbackMin)
    local max = math.floor(tonumber(range.max or range.Max or range[2]) or fallbackMax)
    if min < 0 then min = 0 end
    if max < min then max = min end
    return min, max
end

local function PugNPCOrdersRandomRange(range, fallbackMin, fallbackMax)
    local min, max = PugNPCOrdersRangeSeconds(range, fallbackMin, fallbackMax)
    if max <= min then return min end
    return math.random(min, max)
end

local function PugNPCOrdersSafeTableName(raw, fallback)
    raw = tostring(raw or fallback or "")
    if raw:match("^[%w_]+$") then return raw end
    return fallback
end

local function PugNPCOrdersPriceListTable()
    local tablet = Config and Config.BusinessTablet or {}
    return PugNPCOrdersSafeTableName(tablet.PriceListTable, "pug_businesstablet_price_list")
end

local function PugNPCOrdersGetPriceList(job)
    local tableName = PugNPCOrdersPriceListTable()
    local ok, rows = pcall(function()
        return MySQL.query.await((([[
            SELECT item, label, price
            FROM `%s`
            WHERE LOWER(job) = ?
            ORDER BY sort_order ASC, label ASC, item ASC
        ]]):format(tableName)), { PugOrdersLower(job) }) or {}
    end)

    if not ok or type(rows) ~= "table" then
        return {}
    end

    local items = {}
    for _, row in ipairs(rows) do
        local item = tostring(row.item or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if item ~= "" then
            items[#items + 1] = {
                item = item,
                label = tostring(row.label or item),
                price = math.max(0, math.floor(tonumber(row.price) or 0)),
            }
        end
    end
    return items
end

local function PugNPCOrdersStationKey(businessJob, entryIndex)
    return ("%s:%s"):format(PugOrdersLower(businessJob), tostring(entryIndex or 1))
end

local function PugNPCOrdersGetState(businessJob, entryIndex)
    local key = PugNPCOrdersStationKey(businessJob, entryIndex)
    PugBusinessNPCOrders[key] = PugBusinessNPCOrders[key] or {
        business = businessJob,
        entryIndex = entryIndex,
        orders = {},
        nextAt = os.time(),
    }
    return PugBusinessNPCOrders[key], key
end

local function PugNPCOrdersPickCustomerName()
    local names = PugNPCOrdersConfig().CustomerNames
    if type(names) ~= "table" or #names < 1 then return "Customer" end
    return tostring(names[math.random(1, #names)] or "Customer")
end

local function PugNPCOrdersPickPedModel()
    local peds = PugNPCOrdersConfig().PedModels
    if type(peds) ~= "table" or #peds < 1 then return "a_m_m_business_01" end
    return tostring(peds[math.random(1, #peds)] or "a_m_m_business_01")
end

local function PugNPCOrdersBuildItems(priceList)
    if type(priceList) ~= "table" or #priceList < 1 then return {}, 0 end

    local cfg = PugNPCOrdersConfig()
    local minItems, maxItems = PugNPCOrdersRangeSeconds(cfg.ItemAmount, 1, 3)
    if minItems < 1 then minItems = 1 end
    if maxItems < minItems then maxItems = minItems end

    local count = math.min(#priceList, math.random(math.min(minItems, #priceList), math.min(maxItems, #priceList)))
    local pool = {}
    for i = 1, #priceList do pool[i] = priceList[i] end

    local items = {}
    local total = 0
    for i = 1, count do
        local index = math.random(1, #pool)
        local picked = table.remove(pool, index)
        local price = math.max(0, math.floor(tonumber(picked.price) or 0))
        items[#items + 1] = {
            item = picked.item,
            label = picked.label or picked.item,
            amount = 1,
            price = price,
        }
        total = total + price
    end

    return items, total
end

local function PugNPCOrdersBusinessPayoutSettings()
    local cfg = PugNPCOrdersConfig()
    local payout = type(cfg.BusinessPayout) == "table" and cfg.BusinessPayout or {}
    local multiplier = tonumber(payout.Multiplier or payout.multiplier or cfg.BusinessPayoutMultiplier) or 1.0
    local maxPerItem = tonumber(payout.MaxPerItem or payout.maxPerItem or payout.ItemPriceCap or payout.itemPriceCap or cfg.BusinessPayoutMaxPerItem)
    local maxPerOrder = tonumber(payout.MaxPerOrder or payout.maxPerOrder or payout.OrderCap or payout.orderCap or cfg.BusinessPayoutMaxPerOrder)

    if multiplier < 0 then multiplier = 0.0 end
    if maxPerItem and maxPerItem < 0 then maxPerItem = nil end
    if maxPerOrder and maxPerOrder < 0 then maxPerOrder = nil end

    return multiplier, maxPerItem, maxPerOrder
end

local function PugNPCOrdersCalculateBusinessValue(items, fallbackTotal)
    local multiplier, maxPerItem, maxPerOrder = PugNPCOrdersBusinessPayoutSettings()
    local total = 0

    if type(items) == "table" then
        for _, item in ipairs(items) do
            if type(item) == "table" then
                local amount = math.max(1, math.floor(tonumber(item.amount) or 1))
                local price = math.max(0, math.floor(tonumber(item.price) or 0))
                if maxPerItem then
                    price = math.min(price, math.floor(maxPerItem))
                end
                total = total + (price * amount)
            end
        end
    else
        total = math.max(0, math.floor(tonumber(fallbackTotal) or 0))
    end

    local value = math.max(0, math.floor(total * multiplier))
    if maxPerOrder then
        value = math.min(value, math.floor(maxPerOrder))
    end

    return value
end

local function PugNPCOrdersSafeBusinessValue(order)
    if type(order) ~= "table" then return 0 end

    local cappedValue = PugNPCOrdersCalculateBusinessValue(order.items, order.businessValue)
    local storedValue = tonumber(order.businessValue)
    if storedValue and storedValue >= 0 then
        return math.min(math.floor(storedValue), cappedValue)
    end
    return cappedValue
end

local function PugNPCOrdersCreateOrder(state)
    local priceList = PugNPCOrdersGetPriceList(state.business)
    local items, total = PugNPCOrdersBuildItems(priceList)
    if #items < 1 then return nil end

    PugBusinessNPCOrdersSeq = PugBusinessNPCOrdersSeq + 1
    local businessValue = PugNPCOrdersCalculateBusinessValue(items, total)
    local cfg = PugNPCOrdersConfig()
    local tip = PugNPCOrdersRandomRange(cfg.Tip, 15, 60)
    local now = os.time()
    local orderId = ("%s:%s:%s"):format(state.business, tostring(now), tostring(PugBusinessNPCOrdersSeq))

    local order = {
        id = orderId,
        business = state.business,
        entryIndex = state.entryIndex,
        customerName = PugNPCOrdersPickCustomerName(),
        pedModel = PugNPCOrdersPickPedModel(),
        items = items,
        businessValue = businessValue,
        tip = tip,
        created = now,
        status = "available",
    }

    state.orders[orderId] = order
    return order
end

local function PugNPCOrdersCleanState(state)
    local expireTime = math.floor(tonumber(PugNPCOrdersConfig().OrderExpireTime) or 1800)
    if expireTime < 60 then expireTime = 60 end
    local now = os.time()

    for orderId, order in pairs(state.orders or {}) do
        if type(order) ~= "table" or (order.status == "available" and (now - (tonumber(order.created) or now)) > expireTime) then
            state.orders[orderId] = nil
        end
    end
end

local function PugNPCOrdersMaybeGenerate(state)
    PugNPCOrdersCleanState(state)

    local now = os.time()
    if tonumber(state.nextAt) and now < state.nextAt then return end

    local created = PugNPCOrdersCreateOrder(state)
    local cfg = PugNPCOrdersConfig()
    local nextDelay = PugNPCOrdersRandomRange(cfg.OrderInterval, 300, 600)
    state.nextAt = now + nextDelay
    return created
end

local function PugNPCOrdersFindStation(businessJob, entryIndex, target)
    local rows = MySQL.query.await('SELECT npcorders FROM pug_businesses WHERE LOWER(job) = ? LIMIT 1', { businessJob:lower() }) or {}
    if not rows[1] then return nil, nil, "Business not found." end

    local nodes = PugDecodeBusinessFeatureList(rows[1].npcorders)
    local node, index = PugOrdersFindNode(nodes, entryIndex, target)
    if type(node) ~= "table" then return nil, nil, "NPC order station not found." end
    return node, index
end

local function PugNPCOrdersMenuPayload(state)
    local orders = {}
    for _, order in pairs(state.orders or {}) do
        if type(order) == "table" and order.status == "available" then
            orders[#orders + 1] = {
                id = order.id,
                customerName = order.customerName,
                items = order.items,
                businessValue = PugNPCOrdersSafeBusinessValue(order),
                tip = order.tip,
                created = order.created,
            }
        end
    end
    table.sort(orders, function(a, b) return tostring(a.created or 0) < tostring(b.created or 0) end)
    return orders
end

local function PugNPCOrdersGetItemCount(src, Player, item)
    item = tostring(item or ""):lower()
    if item == "" then return 0 end

    if GetResourceState("ox_inventory") == 'started' then
        return tonumber(exports.ox_inventory:GetItem(src, item, false, true)) or 0
    end
    if Config.InventoryType == "codem-inventory" and GetResourceState("codem-inventory") == 'started' then
        return tonumber(exports['codem-inventory']:GetItemsTotalAmount(src, item)) or 0
    end

    if Framework == "QBCore" and Player and Player.PlayerData and type(Player.PlayerData.items) == "table" then
        local total = 0
        for _, invItem in pairs(Player.PlayerData.items) do
            if invItem and tostring(invItem.name or ""):lower() == item then
                total = total + (tonumber(invItem.amount) or 0)
            end
        end
        return total
    end

    if Framework == "ESX" and FWork and type(FWork.GetPlayerFromId) == "function" then
        local xPlayer = FWork.GetPlayerFromId(src)
        if xPlayer and type(xPlayer.getInventoryItem) == "function" then
            local invItem = xPlayer.getInventoryItem(item)
            return tonumber(invItem and (invItem.count or invItem.amount)) or 0
        end
    end

    if Framework == "ESX" and Player and type(Player.PlayerData) == "table" and type(Player.PlayerData.items) == "table" then
        local total = 0
        for _, invItem in pairs(Player.PlayerData.items) do
            if invItem and tostring(invItem.name or ""):lower() == item then
                total = total + (tonumber(invItem.amount or invItem.count) or 0)
            end
        end
        return total
    end

    return 0
end

local function PugNPCOrdersRemoveItem(src, Player, item, amount)
    item = tostring(item or "")
    amount = math.floor(tonumber(amount) or 0)
    if item == "" or amount <= 0 then return false end

    if GetResourceState("tgiann-inventory") == 'started' then
        exports["tgiann-inventory"]:RemoveItem(src, item, amount)
    elseif GetResourceState("ox_inventory") == 'started' then
        exports.ox_inventory:RemoveItem(src, item, amount)
    elseif Player and type(Player.RemoveItem) == "function" then
        Player.RemoveItem(item, amount)
    else
        return false
    end
    return true
end

local function PugNPCOrdersPlayerHasItems(src, Player, items)
    for _, item in ipairs(items or {}) do
        if PugNPCOrdersGetItemCount(src, Player, item.item, item.amount) < (tonumber(item.amount) or 1) then
            return false, item.label or item.item
        end
    end
    return true
end

local function PugNPCOrdersRemoveItems(src, Player, items)
    for _, item in ipairs(items or {}) do
        if not PugNPCOrdersRemoveItem(src, Player, item.item, item.amount) then
            return false
        end
    end
    return true
end

local function PugNPCOrdersRestoreItems(src, Player, items)
    local restored = true
    for _, item in ipairs(items or {}) do
        local ok, result = pcall(PugOrdersGiveItem, src, Player, item.item, item.amount)
        if not ok or result == false then
            restored = false
        end
    end
    return restored
end

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessNPCOrders:GetOrders', function(source, cb, data)
    local src = source
    local businessJob = PugNormalizeBusinessJobName(type(data) == "table" and (data.business or data.job or data.Business) or nil)
    if not businessJob then
        cb({ ok = false, message = "Business not found." })
        return
    end

    if not PugOrdersCanUseBusiness(src, businessJob) then
        cb({ ok = false, message = "You are not employed here." })
        return
    end

    local node, entryIndex, err = PugNPCOrdersFindStation(businessJob, data and (data.entryIndex or data.EntryIndex), data and (data.target or data.Target))
    if not node then
        cb({ ok = false, message = err or "NPC order station not found." })
        return
    end

    local state = PugNPCOrdersGetState(businessJob, entryIndex)
    PugNPCOrdersMaybeGenerate(state)

    cb({
        ok = true,
        business = businessJob,
        entryIndex = entryIndex,
        orders = PugNPCOrdersMenuPayload(state),
        nextAt = state.nextAt,
    })
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessNPCOrders:Accept', function(source, cb, data)
    local src = source
    if type(data) ~= "table" then
        cb({ ok = false, message = "Unable to accept this order." })
        return
    end

    local businessJob = PugNormalizeBusinessJobName(data.business or data.job or data.Business)
    if not businessJob or not PugOrdersCanUseBusiness(src, businessJob) then
        cb({ ok = false, message = "You are not employed here." })
        return
    end

    local node, entryIndex, err = PugNPCOrdersFindStation(businessJob, data.entryIndex or data.EntryIndex, data.target or data.Target)
    if not node then
        cb({ ok = false, message = err or "NPC order station not found." })
        return
    end

    local state = PugNPCOrdersGetState(businessJob, entryIndex)
    PugNPCOrdersCleanState(state)

    local orderId = tostring(data.orderId or data.id or "")
    local order = state.orders[orderId]
    if type(order) ~= "table" or order.status ~= "available" then
        cb({ ok = false, message = "That NPC order is no longer available." })
        return
    end

    if order.claimedBy and order.claimedBy ~= src then
        cb({ ok = false, message = "Someone already accepted this NPC order." })
        return
    end

    local locations = type(node.DeliveryLocations) == "table" and node.DeliveryLocations or {}
    if #locations < 1 then
        cb({ ok = false, message = "No NPC delivery locations are configured." })
        return
    end

    local chosen = locations[math.random(1, #locations)]
    local coords = chosen and (chosen.coords or chosen.Coords or chosen)
    coords = _pug_sanitize_coords(coords)
    if not coords then
        cb({ ok = false, message = "Delivery location is invalid." })
        return
    end

    order.status = "accepted"
    order.claimedBy = src
    order.claimedAt = os.time()
    order.pedModel = tostring(chosen.model or chosen.Model or order.pedModel or PugNPCOrdersPickPedModel())
    order.businessValue = PugNPCOrdersSafeBusinessValue(order)
    order.delivery = {
        coords = coords,
        heading = tonumber(chosen.heading or chosen.Heading) or 0.0,
    }

    if type(PugBusinessCreator_AddBusinessLog) == "function" then
        PugBusinessCreator_AddBusinessLog(businessJob, "npc_order_accepted", src, ("Accepted %s's NPC order"):format(order.customerName or "Customer"), {
            orderId = orderId,
            customerName = order.customerName,
            businessValue = order.businessValue,
            tip = order.tip,
            itemCount = type(order.items) == "table" and #order.items or 0,
        })
    end

    cb({
        ok = true,
        message = BusinessTranslate("NPCOrderAcceptedDelivery", order.customerName or BusinessTranslate("Customer")),
        order = order,
    })
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessNPCOrders:Complete', function(source, cb, data)
    local src = source
    local businessJob = PugNormalizeBusinessJobName(type(data) == "table" and (data.business or data.job or data.Business) or nil)
    local orderId = tostring(type(data) == "table" and (data.orderId or data.id) or "")
    local phase = string.lower(tostring(type(data) == "table" and (data.phase or data.Phase or data.stage or data.Stage) or "start"))
    local finishing = phase == "finish" or (type(data) == "table" and (data.AnimationComplete == true or data.Finalize == true))

    if not businessJob or orderId == "" or not PugOrdersCanUseBusiness(src, businessJob) then
        cb({ ok = false, message = "Unable to complete this order." })
        return
    end

    local entryIndex = type(data) == "table" and (data.entryIndex or data.EntryIndex) or 1
    local state = PugNPCOrdersGetState(businessJob, entryIndex)
    local order = state.orders[orderId]
    local completingAt = type(order) == "table" and tonumber(order.completingAt) or nil
    if type(order) == "table" and order.status == "completing" and completingAt and (os.time() - completingAt) > 60 then
        order.status = "accepted"
        order.completingBy = nil
        order.completingAt = nil
    end

    if type(order) ~= "table" or (order.status ~= "accepted" and order.status ~= "completing") or order.claimedBy ~= src then
        cb({ ok = false, message = "This NPC order is not assigned to you." })
        return
    end
    if order.status == "completing" and order.completingBy and order.completingBy ~= src then
        cb({ ok = false, message = "This NPC order is already being handed over." })
        return
    end
    if finishing and (order.status ~= "completing" or order.completingBy ~= src) then
        cb({ ok = false, message = "Start the handoff first." })
        return
    end

    local deliveryVec = PugFeatureTargetVector(order.delivery and order.delivery.coords)
    local ped = GetPlayerPed(src)
    if deliveryVec and ped and ped ~= 0 then
        local playerCoords = GetEntityCoords(ped)
        if #(playerCoords - deliveryVec) > 6.0 then
            cb({ ok = false, message = "You are too far from the delivery customer." })
            return
        end
    end

    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if not Player then
        cb({ ok = false, message = "Player not found." })
        return
    end

    local hasItems, missing = PugNPCOrdersPlayerHasItems(src, Player, order.items)
    if not hasItems then
        if finishing then
            order.status = "accepted"
            order.completingBy = nil
            order.completingAt = nil
        end
        cb({ ok = false, message = ("You are missing %s."):format(tostring(missing or "an item")) })
        return
    end

    if not finishing then
        order.status = "completing"
        order.completingBy = src
        order.completingAt = os.time()
        cb({ ok = true, phase = "start", message = "Handing over order." })
        return
    end

    local minCompleteSeconds = math.max(0, math.floor(tonumber(PugNPCOrdersConfig().CompleteAnimationSeconds) or 0))
    completingAt = tonumber(order.completingAt)
    if minCompleteSeconds > 0 and (not completingAt or (os.time() - completingAt) < minCompleteSeconds) then
        cb({ ok = false, message = "Finish the handoff first." })
        return
    end

    if not PugNPCOrdersRemoveItems(src, Player, order.items) then
        order.status = "accepted"
        order.completingBy = nil
        order.completingAt = nil
        cb({ ok = false, message = "Unable to remove the delivered items." })
        return
    end

    local businessValue = PugNPCOrdersSafeBusinessValue(order)
    order.businessValue = businessValue
    local tip = tonumber(order.tip) or 0

    if Framework == "ESX" then
        local societyPaid = businessValue <= 0
        if not societyPaid and type(PugBossMenu_EnsureSocietyAccount) == "function" then
            pcall(PugBossMenu_EnsureSocietyAccount, businessJob, false)
        end
        if not societyPaid and type(PugBossMenu_AddSocietyMoney) == "function" then
            local ok, result = pcall(PugBossMenu_AddSocietyMoney, businessJob, businessValue, false, "NPC order delivery")
            societyPaid = ok and result == true
        end

        if not societyPaid then
            PugNPCOrdersRestoreItems(src, Player, order.items)
            order.status = "accepted"
            order.completingBy = nil
            order.completingAt = nil
            cb({ ok = false, message = "The business payout failed. Your delivered items were returned." })
            return
        end

        local tipPaid = tip <= 0
        if tip > 0 and Player and type(Player.AddMoney) == "function" then
            local ok, result = pcall(Player.AddMoney, "money", tip)
            tipPaid = ok and result == true
        end

        if not tipPaid then
            if businessValue > 0 and type(PugBossMenu_RemoveSocietyMoney) == "function" then
                pcall(PugBossMenu_RemoveSocietyMoney, businessJob, businessValue, false, "NPC order payout rollback")
            end
            PugNPCOrdersRestoreItems(src, Player, order.items)
            order.status = "accepted"
            order.completingBy = nil
            order.completingAt = nil
            cb({ ok = false, message = "Your delivery tip could not be paid. The transaction was rolled back." })
            return
        end
    else
        if type(PugBossMenu_EnsureSocietyAccount) == "function" then
            PugBossMenu_EnsureSocietyAccount(businessJob, false)
        end
        if type(PugBossMenu_AddSocietyMoney) == "function" then
            PugBossMenu_AddSocietyMoney(businessJob, businessValue, false, "NPC order delivery")
        end
        if tip > 0 and Player and type(Player.AddMoney) == "function" then
            Player.AddMoney("cash", tip)
        end
    end

    state.orders[orderId] = nil
    TriggerEvent('qb-log:server:CreateLog', 'business-npc-orders', "npc business order", 'green', GetPlayerName(src) .. " delivered $" .. tostring(businessValue or 0) .. " for " .. businessJob)
    if type(PugBusinessCreator_AddBusinessLog) == "function" then
        PugBusinessCreator_AddBusinessLog(businessJob, "npc_order_completed", src, ("Completed NPC delivery for $%s"):format(tostring(businessValue or 0)), {
            amount = businessValue,
            tip = tip,
            orderId = orderId,
            customerName = order.customerName,
        })
    end
    cb({ ok = true, message = BusinessTranslate("NPCOrderDeliveryComplete", tostring(businessValue or 0), tostring(tip)) })
end)










RegisterNetEvent("Pug:server:AttemptToEditStation", function(Data)
    local src = source
    local Business = Data.Business
    local Feature = Data.Feature
    local Target = Data.Target
    local EntryIndex = tonumber(Data.EntryIndex)
    local requestedTarget = PugFeatureTargetVector(Target)
	local result = MySQL.query.await('SELECT * FROM pug_businesses', {})
    local hasPerms = HasPermission(src)
    if not hasPerms then
        BanBusinessPlayer(src)
        return
    end
	if result[1] ~= nil then
        for k, v in pairs(result) do
            if string.lower(v.job) == string.lower(Business) then
                v = PugNormalizeBusinessRow(v) or v
                local Upgrades = {}
                local TargetToEdit
                local TargetToEditIndex
                for entryIndex, featureValue in pairs(PugDecodeBusinessFeatureList(v[Feature])) do
                    local TargetCoords = PugFeatureTargetVector(featureValue.Target)
                    local editThisTarget = false
                    if EntryIndex ~= nil then
                        editThisTarget = tonumber(entryIndex) == EntryIndex
                    elseif TargetCoords and requestedTarget then
                        editThisTarget = #(TargetCoords - requestedTarget) <= 0.7
                    end
                    if editThisTarget then
                        if not TargetToEdit then
                            TargetToEdit = featureValue
                            TargetToEditIndex = tonumber(entryIndex)
                        else
                            Upgrades[#Upgrades+1] = featureValue
                        end
                    else
                        Upgrades[#Upgrades+1] = featureValue
                    end
                end
                if not TargetToEdit then
                    TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "No "..Feature..Config.LangT["NothingFound"], "error")
                    return
                end
                TargetToEdit.EntryIndex = TargetToEditIndex or EntryIndex
                TargetToEdit.FeatureEntryIndex = TargetToEdit.EntryIndex
                TargetToEdit._EntryIndex = TargetToEdit.EntryIndex
                TargetToEdit.Business = Business
                TargetToEdit.Feature = Feature
                if Feature == "cookstations" then
                    TriggerClientEvent("Pug:client:EditCraftingStation",src, TargetToEdit)
                elseif Feature == "supplies" then
                    TriggerClientEvent("Pug:client:EditSuppliesStation",src, TargetToEdit)
                elseif Feature == "orders" then
                    TriggerClientEvent("Pug:client:EditOrdersStation",src, TargetToEdit)
                end
            end
        end
    end
end)

RegisterNetEvent("Pug:server:UpdateFeatureLocationMeta", function(Data)
    local src = source
    if type(Data) ~= "table" then return end

    local Business = tostring(Data.Business or "")
    local Feature = tostring(Data.Feature or "")
    if Business == "" or Feature == "" then return end
    if not Feature:match("^[%w_]+$") then return end

    local hasPerms = HasPermission(src)
    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if not Player then return end

    if not hasPerms then
        if string.lower(Player.PlayerData.job.name) ~= string.lower(Business) then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "You are not employed here.", "error")
            return
        end

        local targetCoords = PugFeatureTargetVector(Data.ReplaceTarget) or PugFeatureTargetVector(Data.Target)
        if targetCoords then
            local ped = GetPlayerPed(src)
            local pedCoords = GetEntityCoords(ped)
            if #(pedCoords - targetCoords) > 30.0 then
                TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Too far from the business location.", "error")
                return
            end
        end
    end

    PugWithFeatureMutationLock(Business, Feature, function()
    local result = MySQL.query.await('SELECT * FROM pug_businesses', {})
    if not result or not result[1] then
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Business not found", "error")
        return
    end

    for _, v in pairs(result) do
        if string.lower(v.job) == string.lower(Business) then
            local decoded = {}
            if type(v[Feature]) == "string" and v[Feature] ~= "" then
                local ok, tmp = pcall(json.decode, v[Feature])
                if ok and type(tmp) == "table" then decoded = tmp end
            end

            local Upgrades = {}
            local updated = false

            local requestedIndex = tonumber(Data.EntryIndex)
            local requestedTarget = PugFeatureTargetVector(Data.Target)

            for k, entry in pairs(decoded) do
                if type(entry) == "table" and entry.Target and Data.Target then
                    local entryTarget = PugFeatureTargetVector(entry.Target)

                    local isRequestedEntry = false
                    if requestedIndex ~= nil then
                        isRequestedEntry = tonumber(k) == requestedIndex
                    elseif entryTarget and requestedTarget and #(entryTarget - requestedTarget) <= 0.7 then
                        isRequestedEntry = true
                    end

                    if (not updated) and isRequestedEntry then
                        if Data.DisplayName ~= nil then
                            entry.DisplayName = _pug_trim(Data.DisplayName)
                        end
                        if Data.TargetLabel ~= nil then
                            entry.TargetLabel = _pug_trim(Data.TargetLabel)
                        end
                        if Data.ElevatorName ~= nil then
                            entry.ElevatorName = _pug_trim(Data.ElevatorName)
                        end
                        if Data.ElevatorGroup ~= nil then
                            entry.ElevatorGroup = _pug_trim(Data.ElevatorGroup)
                        end
                        if Data.SourceDisplayName ~= nil then
                            entry.SourceDisplayName = _pug_trim(Data.SourceDisplayName)
                        end
                        if Data.TargetIcon ~= nil then
                            entry.TargetIcon = _pug_trim(Data.TargetIcon)
                        end

                        if Data.TargetDistance ~= nil then
                            local dist = tonumber(Data.TargetDistance)
                            if dist and dist > 0 then entry.TargetDistance = dist else entry.TargetDistance = nil end
                        end
                        if Data.TargetRadius ~= nil then
                            local rad = tonumber(Data.TargetRadius)
                            if rad and rad > 0 then entry.TargetRadius = rad else entry.TargetRadius = nil end
                        end

                        if Data.TargetPublic ~= nil then
                            if Data.TargetPublic == true then
                                entry.TargetPublic = true
                            else
                                entry.TargetPublic = nil
                            end
                        end
                        if Data.TargetLockToJob ~= nil then
                            if Data.TargetLockToJob == true then
                                entry.TargetLockToJob = true
                            else
                                entry.TargetLockToJob = nil
                            end
                        end
                        if Data.TargetBossOnly ~= nil then
                            if Data.TargetBossOnly == true then
                                entry.TargetBossOnly = true
                                entry.TargetLockToJob = true
                                entry.TargetPublic = nil
                            else
                                entry.TargetBossOnly = nil
                            end
                        end
                        if entry.TargetPublic == true then
                            entry.TargetLockToJob = nil
                        end

                        if Data.TeleportToAnim ~= nil then
                            if Data.TeleportToAnim == false then
                                entry.TeleportToAnim = false
                            else
                                entry.TeleportToAnim = nil
                            end
                        end

                        if Data.Heading ~= nil then
                            if tostring(Data.Heading or "") == "" then
                                entry.Heading = nil
                            else
                                local h = tonumber(Data.Heading)
                                if h ~= nil then entry.Heading = h end
                            end
                        end

                        if Feature ~= "zone" and Data.ReplaceTarget ~= nil then
                            local replaceTarget = Data.ReplaceTarget
                            local mergedTarget = PugFindNearbyFeatureTarget(decoded, replaceTarget, requestedIndex or k)
                            if mergedTarget then
                                replaceTarget = mergedTarget
                            end
                            entry.Target = _pug_sanitize_coords(replaceTarget)
                        end
                        if Data.PedCoords ~= nil then
                            entry.PedCoords = _pug_sanitize_coords(Data.PedCoords)
                        end
                        if Data.Animation ~= nil then
                            entry.Animation = _pug_sanitize_animation(Data.Animation)
                        end
                        if Feature == "props" and Data.ExactPlacement ~= nil then
                            local exactText = tostring(Data.ExactPlacement or ""):lower()
                            entry.ExactPlacement = (Data.ExactPlacement == true or exactText == "true" or exactText == "1" or exactText == "yes") and true or nil
                        end
                        if Data.SecondCoords ~= nil then
                            entry.SecondCoords = _pug_sanitize_coords(Data.SecondCoords)
                        end
                        if Data.SecondHeading ~= nil then
                            local secondHeading = tonumber(Data.SecondHeading)
                            if secondHeading ~= nil then entry.SecondHeading = secondHeading end
                        end
                        if Data.TargetHeading ~= nil then
                            local targetHeading = tonumber(Data.TargetHeading)
                            if targetHeading ~= nil then entry.TargetHeading = targetHeading end
                        end
                        if Data.CarCoods ~= nil then
                            entry.CarCoods = _pug_sanitize_coords(Data.CarCoods)
                        end
                        if Data.CarHeading ~= nil then
                            local carHeading = tonumber(Data.CarHeading)
                            if carHeading ~= nil then entry.CarHeading = carHeading end
                        end

                        if Data.UrlLink ~= nil then
                            local url = tostring(Data.UrlLink or "")
                            if url == "" then url = "none" end
                            entry.UrlLink = url
                        end

                        if Data.Image ~= nil then
                            local image = tostring(Data.Image or "")
                            if image == "" then image = "none" end
                            entry.Image = image
                        end

                        if Data.CookStationText ~= nil then
                            entry.CookStationText = _pug_trim(Data.CookStationText) or entry.CookStationText
                        end
                        if Feature == "cookstations" and Data.CookStationPreset ~= nil then
                            entry.CookStationPreset = _pug_trim(Data.CookStationPreset)
                        end
                        if Feature == "cookstations" and Data.CookStationPresetHeading ~= nil then
                            local presetHeading = tonumber(Data.CookStationPresetHeading)
                            entry.CookStationPresetHeading = presetHeading
                        end
                        if Feature == "cookstations" and Data.CookStationPresetCoords ~= nil then
                            entry.CookStationPresetCoords = _pug_sanitize_coords(Data.CookStationPresetCoords)
                        end
                        if Feature == "cookstations" and type(Data.CookStationPresetLayout) == "table" then
                            entry.CookStationPresetLayout = Data.CookStationPresetLayout
                        end

                        if Feature == "orders" then
                            if Data.OrderData ~= nil or Data.SuppliesData ~= nil then
                                entry.OrderData = _pug_normalize_supplies(Data.OrderData or Data.SuppliesData or {}) or {}
                            end
                            if Data.PickupCoords ~= nil then
                                entry.PickupCoords = _pug_sanitize_coords(Data.PickupCoords)
                            end
                            if Data.PickupHeading ~= nil then
                                local pickupHeading = tonumber(Data.PickupHeading)
                                if pickupHeading ~= nil then entry.PickupHeading = pickupHeading end
                            end
                            if Data.PickupProp ~= nil then
                                entry.PickupProp = _pug_trim(Data.PickupProp) or entry.PickupProp
                            end
                            if Data.PickupExactPlacement ~= nil or Data.PickupExact ~= nil or Data.ExactPlacement ~= nil then
                                entry.PickupExactPlacement = _pug_boolish(Data.PickupExactPlacement or Data.PickupExact or Data.ExactPlacement)
                            end
                        end

                        if Feature == "stocking" and Data.StockedData ~= nil then
                            entry.StockedData = PugNormalizeStockedData(Data.StockedData)
                        end
                        if Feature == "stocking" and Data.OfflinePurchasesOnly ~= nil then
                            entry.OfflinePurchasesOnly = _pug_boolish(Data.OfflinePurchasesOnly) and true or nil
                        end

                        if Feature == "npcorders" and type(Data.DeliveryLocations) == "table" then
                            local deliveryLocations = {}
                            for _, loc in ipairs(Data.DeliveryLocations) do
                                if type(loc) == "table" then
                                    local coords = _pug_sanitize_coords(loc.coords or loc.Coords or loc)
                                    if coords then
                                        deliveryLocations[#deliveryLocations + 1] = {
                                            coords = coords,
                                            heading = tonumber(loc.heading or loc.Heading) or 0.0,
                                            model = _pug_trim(loc.model or loc.Model),
                                        }
                                    end
                                end
                            end
                            entry.DeliveryLocations = deliveryLocations
                        end

                        if Feature == "garage" and Data.GarageSettings ~= nil then
                            entry.GarageSettings = _pug_normalize_garage_settings(Data.GarageSettings)
                        end
                        if Feature == "garage" and Data.MenuOption ~= nil then
                            local menuOption = _pug_normalize_garage_menu_option(Data.MenuOption)
                            if menuOption then
                                entry.MenuOption = menuOption
                            end
                        end

                        if Feature == "blip" then
                            if Data.Name ~= nil then
                                local name = _pug_trim(Data.Name)
                                if name then entry.Name = name end
                            end
                            if Data.Sprite ~= nil then
                                local sprite = tonumber(Data.Sprite)
                                if sprite and sprite >= 1 and sprite <= 957 then entry.Sprite = math.floor(sprite) end
                            end
                            if Data.Color ~= nil then
                                local color = tonumber(Data.Color)
                                if color and color >= 0 then entry.Color = math.floor(color) end
                            end
                            if Data.Scale ~= nil then
                                local scale = tonumber(Data.Scale)
                                if scale and scale > 0 then entry.Scale = scale end
                            end
                            if Data.Enabled ~= nil then
                                entry.Enabled = Data.Enabled == true or Data.Enabled == 1 or tostring(Data.Enabled) == "true" or tostring(Data.Enabled) == "1"
                            end
                        end

                        if Feature == "zone" then
                            if Data.ReplaceTarget ~= nil then
                                entry.Target = _pug_sanitize_coords(Data.ReplaceTarget)
                            end
                            if Data.MinZ ~= nil then
                                local minZ = tonumber(Data.MinZ)
                                if minZ and minZ >= 0 then entry.MinZ = minZ end
                            end
                            if Data.MaxZ ~= nil then
                                local maxZ = tonumber(Data.MaxZ)
                                if maxZ and maxZ >= 0 then entry.MaxZ = maxZ end
                            end
                            if Data.NotifyOnEnterExit ~= nil then
                                if Data.NotifyOnEnterExit == false then
                                    entry.NotifyOnEnterExit = false
                                else
                                    entry.NotifyOnEnterExit = nil
                                end
                            end
                        end

                        updated = true
                    end
                end
                Upgrades[k] = entry
            end

            if not updated then
                TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "No "..Feature..Config.LangT["NothingFound"], "error")
                return
            end

            MySQL.update('UPDATE pug_businesses SET '.. Feature.. ' = ? WHERE job = ?', { json.encode(Upgrades), Business })
            if type(PugBusinessCreator_AddBusinessLog) == "function" then
                PugBusinessCreator_AddBusinessLog(Business, "feature_updated", src, ("Updated %s location"):format(tostring(Feature)), {
                    feature = Feature,
                    entryIndex = Data.EntryIndex,
                })
            end
            Wait(500)

            local result2 = PugGetBusinessDataForTablet()
            if result2 and result2[1] then
                TriggerClientEvent("Pug:client:UpdateAllBsuinessData", -1, result2)
                for _, row2 in pairs(result2) do
                    if string.lower(row2.job) == string.lower(Business) then
                        TriggerClientEvent("Pug:client:CreateAllTargets"..Feature, -1, row2)
                        break
                    end
                end
            end

            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Updated location", "success")
            return
        end
    end
    end)
end)

RegisterServerEvent('Pug:server:NewGivBusinessItemAfterHacks', function(bool, item, amount, info, SentToken)
    local src = source
    if tokens[src] ~= SentToken then
        print("^1[CHEATER DETECTED] ^2 PLAYER WITH ID: "..src.." IS USING A LUA INJECTION MENU, THEY WERE KICKED FROM THE SERVER WITH A TROLL MESSAGE")
        DropPlayer(src, "Oops that was not meant to happen...")
        return
    end

    local function acknowledge()
        local newToken = GenerateNewToken(src)
        tokens[src] = newToken
        TriggerClientEvent("Pug:client:UpdateBusinessToken", src, newToken)
    end
    local function reject(message)
        TriggerClientEvent('Pug:client:ShowBusinessNotify', src, message, 'error')
        acknowledge()
    end

    local Player = Config.FrameworkFunctions.GetPlayer(src)
    local AmountToGive = tonumber(amount)
    if not Player or type(item) ~= "string" or item == "" or not AmountToGive or
        AmountToGive < 1 or AmountToGive ~= math.floor(AmountToGive) then
        reject(Config.LangT["InvalidIngredients"])
        return
    end
    local ItemToGive = item:lower()
    if Framework == "QBCore" and type(PugBusinessResolveQbInventoryItemName) == "function" then
        ItemToGive = PugBusinessResolveQbInventoryItemName(src, ItemToGive)
    end
    if not ItemToGive then
        reject(Config.LangT["InvalidIngredients"])
        return
    end

    if bool then
        -- A reward must come from a saved recipe at the selected nearby station.
        if type(info) ~= "table" or type(info.CookStationTarget) ~= "table" then
            reject(Config.LangT["InvalidIngredients"])
            return
        end
        local ped = GetPlayerPed(src)
        if not ped or ped == 0 then
            reject(Config.LangT["InvalidIngredients"])
            return
        end
        local playerCoords = GetEntityCoords(ped)
        local target = info.CookStationTarget
        local tx, ty, tz = tonumber(target.x), tonumber(target.y), tonumber(target.z)
        local requestedIndex = tonumber(info.CookStationEntryIndex)
        local requestedRecipeIndex = tonumber(info.CookStationRecipeIndex)
        if not tx or not ty or not tz then
            reject(Config.LangT["InvalidIngredients"])
            return
        end
        local result = MySQL.query.await('SELECT * FROM pug_businesses', {})
        local recipe

        if result then
            for _, business in pairs(result) do
                if business.cookstations then
                    local cookstations = PugDecodeBusinessFeatureList(business.cookstations)
                    for index, station in pairs(cookstations) do
                        local savedTarget = type(station) == "table" and station.Target
                        local sx = savedTarget and tonumber(savedTarget.x)
                        local sy = savedTarget and tonumber(savedTarget.y)
                        local sz = savedTarget and tonumber(savedTarget.z)
                        if sx and sy and sz and (not requestedIndex or tonumber(index) == requestedIndex) then
                            local stationCoords = vector3(sx, sy, sz)
                            if #(playerCoords - stationCoords) <= 3.0 and
                                #(stationCoords - vector3(tx, ty, tz)) <= 0.5 then
                                local recipes = type(station.CookStationData) == "table" and station.CookStationData or {}
                                for recipeIndex, craftData in pairs(recipes) do
                                    if (not requestedRecipeIndex or tonumber(recipeIndex) == requestedRecipeIndex) and
                                        type(craftData) == "table" and type(craftData.MainIngredientItem) == "string" and
                                        craftData.MainIngredientItem:lower() == item:lower() then
                                        recipe = craftData
                                        break
                                    end
                                end
                            end
                        end
                        if recipe then break end
                    end
                end
                if recipe then break end
            end
        end

        if not recipe then
            reject(Config.LangT["InvalidIngredients"])
            return
        end
        local yield = tonumber(recipe.AmountCanCraft)
        if not yield or yield < 1 or yield ~= math.floor(yield) or
            AmountToGive % yield ~= 0 or AmountToGive / yield > 100 then
            reject(Config.LangT["InvalidIngredients"])
            return
        end
        local runs = AmountToGive / yield
        local required = {}
        local ingredients = _pug_normalize_required_items(recipe.RequiredItems or recipe.RequiredItemToCraftIt)
        if #ingredients == 0 then
            reject(Config.LangT["InvalidIngredients"])
            return
        end
        for _, ingredient in ipairs(ingredients) do
            local name = type(ingredient.item) == "string" and ingredient.item:lower() or nil
            local quantity = tonumber(ingredient.amount)
            if not name or name == "" or not quantity or quantity < 1 or quantity ~= math.floor(quantity) then
                reject(Config.LangT["InvalidIngredients"])
                return
            end
            required[name] = (required[name] or 0) + quantity * runs
        end
        for name, quantity in pairs(required) do
            local count = Config.InventoryType == "qb-inventory" and type(PugBusinessGetQbInventoryItemCount) == "function"
                and PugBusinessGetQbInventoryItemCount(src, name) or PugNPCOrdersGetItemCount(src, Player, name)
            if count < quantity then
                reject(Config.LangT["NotEnoughItems"])
                return
            end
        end

        local function inventoryChange(add, name, quantity, metadata)
            local ok, changed = pcall(function()
                if Config.InventoryType == "tgiann-inventory" and GetResourceState("tgiann-inventory") == 'started' then
                    if add then return exports["tgiann-inventory"]:AddItem(src, name, quantity, false, metadata) end
                    return exports["tgiann-inventory"]:RemoveItem(src, name, quantity)
                elseif Config.InventoryType == "ox_inventory" and GetResourceState("ox_inventory") == 'started' then
                    if add then return exports.ox_inventory:AddItem(src, name, quantity, metadata) end
                    return exports.ox_inventory:RemoveItem(src, name, quantity)
                elseif Config.InventoryType == "qb-inventory" and GetResourceState("qb-inventory") == 'started' then
                    if add then return exports["qb-inventory"]:AddItem(src, name, quantity, false, metadata, "pug-businesscreator") end
                    return PugBusinessRemoveQbInventoryItem(src, name, quantity)
                end
                if add then return Player.AddItem(name, quantity, false, metadata) end
                return Player.RemoveItem(name, quantity)
            end)
            return ok and changed ~= false
        end
        local paid = {}
        local function refund()
            local restored = true
            for name, quantity in pairs(paid) do
                if not inventoryChange(true, name, quantity) then
                    print(("[pug-businesscreator] Craft refund failed for player %s: %sx %s"):format(src, quantity, name))
                    restored = false
                end
            end
            return restored
        end
        for name, quantity in pairs(required) do
            if not inventoryChange(false, name, quantity) then
                refund()
                reject(Config.LangT["NotEnoughItems"])
                return
            end
            paid[name] = quantity
        end
        if not inventoryChange(true, ItemToGive, AmountToGive, recipe.Metadata) then
            refund()
            reject(Config.LangT["InvalidIngredients"])
            return
        end
        if Framework == "QBCore" then
            TriggerClientEvent('inventory:client:ItemBox', src, FWork.Shared.Items[ItemToGive], "add", AmountToGive)
        end
    else
        if Config.InventoryType == "tgiann-inventory" and GetResourceState("tgiann-inventory") == 'started' then
            exports["tgiann-inventory"]:RemoveItem(src, ItemToGive, AmountToGive)
        elseif Config.InventoryType == "ox_inventory" and GetResourceState("ox_inventory") == 'started' then
            exports.ox_inventory:RemoveItem(src, ItemToGive, AmountToGive, info)
        elseif Config.InventoryType == "qb-inventory" and GetResourceState("qb-inventory") == 'started' then
            if not PugBusinessRemoveQbInventoryItem(src, ItemToGive, AmountToGive) then
                TriggerClientEvent('Pug:client:ShowBusinessNotify', src, Config.LangT["NotEnoughItems"], 'error')
                return
            end
        else
            Player.RemoveItem(ItemToGive, AmountToGive)
        end
        if Framework == "QBCore" then
            TriggerClientEvent('inventory:client:ItemBox', src, FWork.Shared.Items[ItemToGive], "remove", AmountToGive)
        end
    end

    acknowledge()
end)


RegisterServerEvent('Pug:server:GivBusinessItem', function(bool, item, amount, info)
    local src = source
    MySQL.Async.insert('INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)', {
        GetPlayerName(src),
        GetIdentifiers(src, 'license'),
        GetIdentifiers(src, 'discord'),
        GetIdentifiers(src, 'ip'),
        "BANNED BY PUG | Reach out to staff to appeal. - Tell them to reach out to pug with the ban message. Tried to give himself "..amount.."x "..item,
        2145913200,
        'Business'
    })
    DropPlayer(src, "BANNED BY PUG | Reach out to staff to appeal. - Tell them to reach out to pug with the ban message. Tried to give himself "..amount.."x "..item)
end)

local function PugItemCreator_GetConfig()
    local cfg = Config.ItemCreator or {}
    local ingredients = cfg.Ingredients or {}
    local minIngredients = tonumber(cfg.MinIngredients) or 5
    local maxIngredients = tonumber(cfg.MaxIngredients) or 15
    if maxIngredients < minIngredients then
        maxIngredients = minIngredients
    end
    local amountMin = tonumber(cfg.AmountMin) or 1
    local amountMax = tonumber(cfg.AmountMax) or 25
    if amountMax < amountMin then
        amountMax = amountMin
    end
    local nonFoodCfg = cfg.NonFood or {}
    local nonFoodMin = tonumber(nonFoodCfg.MinIngredients or cfg.NonFoodMinIngredients or cfg.MinIngredients) or minIngredients
    local nonFoodMax = tonumber(nonFoodCfg.MaxIngredients or cfg.NonFoodMaxIngredients or cfg.MaxIngredients) or maxIngredients
    if nonFoodMin < 1 then
        nonFoodMin = 1
    end
    if nonFoodMax < nonFoodMin then
        nonFoodMax = nonFoodMin
    end
    local mysteryCfg = cfg.MysteryBox or {}
    local mysteryRequiredIngredients = tonumber(mysteryCfg.RequiredIngredients or mysteryCfg.IngredientsRequired) or 3
    local mysteryRewardItems = tonumber(mysteryCfg.RewardItems or mysteryCfg.RewardCount) or 3
    local mysteryRareChance = tonumber(mysteryCfg.RequireRareChance or mysteryCfg.RequiredRareChance) or 0.5
    if mysteryRequiredIngredients < 1 then
        mysteryRequiredIngredients = 1
    end
    if mysteryRewardItems < 1 then
        mysteryRewardItems = 1
    end
    local chancePresets = {}
    if type(mysteryCfg.ChancePresets) == "table" and #mysteryCfg.ChancePresets > 0 then
        for _, chance in ipairs(mysteryCfg.ChancePresets) do
            chance = tonumber(chance)
            if chance and chance > 0 then
                chancePresets[#chancePresets + 1] = chance
            end
        end
    end
    if #chancePresets == 0 then
        chancePresets = { 60, 35, 25, 15, 10, 5, 2.5, 1, 0.5 }
    end
    local hasRareChance = false
    for _, chance in ipairs(chancePresets) do
        if math.abs(chance - mysteryRareChance) < 0.001 then
            hasRareChance = true
            break
        end
    end
    if not hasRareChance then
        chancePresets[#chancePresets + 1] = mysteryRareChance
    end
    table.sort(chancePresets, function(a, b) return a > b end)
    local statCaps = cfg.StatCaps or {}
    return {
        ingredients = ingredients,
        minIngredients = minIngredients,
        maxIngredients = maxIngredients,
        amountMin = amountMin,
        amountMax = amountMax,
        nonFood = {
            minIngredients = nonFoodMin,
            maxIngredients = nonFoodMax,
        },
        mysteryBox = {
            requiredIngredients = mysteryRequiredIngredients,
            rewardItems = mysteryRewardItems,
            chancePresets = chancePresets,
            requireRareChance = mysteryRareChance,
        },
        statCaps = statCaps,
    }
end

local function PugItemCreator_Cap(val, capVal)
    val = math.floor(tonumber(val) or 0)
    if val < 0 then
        val = 0
    end
    if capVal and val > capVal then
        val = capVal
    end
    return val
end

local function PugItemCreator_NormalizeIngredients(raw, opts)
    if type(raw) ~= "table" then
        return nil, "Missing ingredients."
    end

    local cfg = PugItemCreator_GetConfig()
    if not cfg.ingredients or next(cfg.ingredients) == nil then
        return nil, "Server item creator ingredients are not configured."
    end

    opts = opts or {}
    local minIngredients = tonumber(opts.minIngredients or cfg.minIngredients) or cfg.minIngredients
    local maxIngredients = tonumber(opts.maxIngredients or cfg.maxIngredients) or cfg.maxIngredients
    if minIngredients < 1 then
        minIngredients = 1
    end
    if maxIngredients < minIngredients then
        maxIngredients = minIngredients
    end

    local normalized = {}
    local count = 0

    for _, v in ipairs(raw) do
        if type(v) == "table" then
            local itemName = tostring(v.item or v.Item or "")
            if itemName ~= "" then
                local def = cfg.ingredients[itemName]
                if not def then
                    return nil, ("Invalid ingredient: %s"):format(itemName)
                end

                local amount = math.floor(tonumber(v.amount or v.Amount or 1) or 1)
                if amount < cfg.amountMin then
                    amount = cfg.amountMin
                elseif amount > cfg.amountMax then
                    amount = cfg.amountMax
                end

                normalized[#normalized + 1] = { item = itemName, amount = amount }
                count = count + 1

                if count >= maxIngredients then
                    break
                end
            end
        end
    end

    if #normalized < minIngredients then
        return nil, ("You must select at least %d ingredients."):format(minIngredients)
    end

    return normalized
end

local function PugItemCreator_IngredientsToRequiredItems(ingredients)
    local merged = {}
    for _, ing in ipairs(ingredients or {}) do
        if type(ing) == "table" then
            local item = tostring(ing.item or ing.Item or "")
            local amount = tonumber(ing.amount or ing.Amount) or 1
            if item ~= "" and amount > 0 then
                merged[item] = (merged[item] or 0) + math.floor(amount)
            end
        end
    end

    local out = {}
    for item, amount in pairs(merged) do
        out[#out + 1] = { item = item, amount = amount }
    end

    table.sort(out, function(a, b)
        return tostring(a.item or "") < tostring(b.item or "")
    end)

    return out
end


local function PugItemCreator_CalcTotals(ingredients)
    local cfg = PugItemCreator_GetConfig()
    local totals = { hunger = 0, water = 0, health = 0, armor = 0, stress = 0 }

    for _, ing in ipairs(ingredients) do
        local def = cfg.ingredients[ing.item]
        if def then
            local amt = tonumber(ing.amount) or 1
            totals.hunger = totals.hunger + (tonumber(def.hunger) or 0) * amt
            totals.water = totals.water + (tonumber(def.water) or 0) * amt
            totals.health = totals.health + (tonumber(def.health) or 0) * amt
            totals.armor = totals.armor + (tonumber(def.armor) or 0) * amt
            totals.stress = totals.stress + (tonumber(def.stress) or 0) * amt
        end
    end

    totals.hunger = PugItemCreator_Cap(totals.hunger, tonumber(cfg.statCaps.hunger))
    totals.water = PugItemCreator_Cap(totals.water, tonumber(cfg.statCaps.water))
    totals.health = PugItemCreator_Cap(totals.health, tonumber(cfg.statCaps.health))
    totals.armor = PugItemCreator_Cap(totals.armor, tonumber(cfg.statCaps.armor))
    totals.stress = PugItemCreator_Cap(totals.stress, tonumber(cfg.statCaps.stress))

    return totals
end

local function PugItemCreator_NormalizeType(itemType)
    itemType = tostring(itemType or "food"):lower()
    if itemType == "nonfood" or itemType == "non-food" or itemType == "nonefood" or itemType == "non_food" or itemType == "neither" then
        return "neither"
    end
    if itemType == "mystery" or itemType == "mystery_box" or itemType == "mystery-box" or itemType == "mysterybox" then
        return "mysterybox"
    end
    return "food"
end

function PugItemCreator_NormalizeItemNamePart(value)
    value = tostring(value or ""):lower()
    value = value:gsub("%s+", "_")
    value = value:gsub("[^%w_]", "_")
    value = value:gsub("_+", "_")
    value = value:gsub("^_+", ""):gsub("_+$", "")
    return value
end

function PugItemCreator_ApplyBusinessSuffix(itemName, business)
    local base = PugItemCreator_NormalizeItemNamePart(itemName)
    local suffix = PugItemCreator_NormalizeItemNamePart(business)
    if base == "" or suffix == "" then
        return base
    end

    local wantedSuffix = "_" .. suffix
    if base:sub(-#wantedSuffix) == wantedSuffix then
        return base
    end

    return base .. wantedSuffix
end

local function PugItemCreator_DecodeTable(value, fallback)
    if type(value) == "string" and value ~= "" then
        local ok, decoded = pcall(json.decode, value)
        if ok and type(decoded) == "table" then
            return decoded
        end
    elseif type(value) == "table" then
        return value
    end
    return fallback or {}
end

local function PugItemCreator_RecipeOutputItem(recipe)
    if type(recipe) ~= "table" then
        return ""
    end

    local keys = {
        "MainIngredientItem",
        "mainIngredientItem",
        "Item",
        "item",
        "Name",
        "name",
        "Output",
        "output",
        "ItemToGive",
        "itemToGive",
        "ItemToCraft",
        "itemToCraft",
    }

    for _, key in ipairs(keys) do
        local itemName = tostring(recipe[key] or ""):lower()
        if itemName ~= "" then
            return itemName
        end
    end

    return ""
end

local function PugItemCreator_GetCraftedItemMap(cookstations)
    local map = {}
    for _, station in pairs(cookstations or {}) do
        if type(station) == "table" then
            local stationData = PugItemCreator_DecodeTable(station.CookStationData or station["CookStationData"], {})
            for _, recipe in pairs(stationData) do
                if type(recipe) == "table" then
                    local itemName = PugItemCreator_RecipeOutputItem(recipe)
                    if itemName ~= "" then
                        map[itemName] = true
                    end
                end
            end
        end
    end
    return map
end

local function PugItemCreator_GetCreatedItemTypes(businessRow)
    local types = {}
    local createdItems = businessRow and businessRow.createditems
    if type(createdItems) == "string" and createdItems ~= "" then
        local ok, decoded = pcall(json.decode, createdItems)
        if ok and type(decoded) == "table" then
            createdItems = decoded
        else
            createdItems = {}
        end
    end

    if type(createdItems) == "table" then
        for _, itemInfo in pairs(createdItems) do
            if type(itemInfo) == "table" and itemInfo.Item then
                types[tostring(itemInfo.Item):lower()] = PugItemCreator_NormalizeType(itemInfo.Type)
            end
        end
    end

    return types
end

local function PugItemCreator_ChanceAllowed(chance, presets)
    chance = tonumber(chance)
    if not chance or chance <= 0 then
        return false
    end
    for _, preset in ipairs(presets or {}) do
        if math.abs(chance - (tonumber(preset) or 0)) < 0.001 then
            return true
        end
    end
    return false
end

local function PugItemCreator_NormalizeMysteryGuaranteed(raw, cookstations, businessRow)
    local cfg = PugItemCreator_GetConfig()
    if type(raw) == "table" then
        raw = raw.Guaranteed or raw.GuaranteedItems or raw.guaranteed or raw.guaranteedItems or raw.Items or raw.items or raw.Ingredients or raw.ingredients or raw
    end
    if type(raw) ~= "table" then
        return nil, "Missing guaranteed mystery box items."
    end

    local requiredCount = tonumber(cfg.mysteryBox.requiredIngredients) or 3
    local craftedItems = PugItemCreator_GetCraftedItemMap(cookstations)
    local createdTypes = PugItemCreator_GetCreatedItemTypes(businessRow)
    local guaranteed, seen = {}, {}

    for _, entry in ipairs(raw) do
        if #guaranteed >= requiredCount then
            break
        end
        if type(entry) == "table" then
            local itemName = tostring(entry.item or entry.Item or entry.name or entry.Name or ""):lower()
            if itemName == "" then
                return nil, "Guaranteed mystery item is missing."
            end
            if not craftedItems[itemName] then
                return nil, ("Guaranteed mystery item %s must already be in this business's crafting stations."):format(itemName)
            end
            if createdTypes[itemName] == "mysterybox" then
                return nil, "Guaranteed mystery items cannot be mystery boxes."
            end
            if seen[itemName] then
                return nil, "Guaranteed mystery items cannot be duplicated."
            end

            seen[itemName] = true
            guaranteed[#guaranteed + 1] = {
                item = itemName,
                label = tostring(entry.label or entry.Label or itemName),
                amount = 1,
            }
        end
    end

    if #guaranteed ~= requiredCount then
        return nil, ("Mystery boxes require exactly %d guaranteed items."):format(requiredCount)
    end

    return guaranteed
end

local function PugItemCreator_NormalizeMysteryRewards(raw, cookstations, businessRow)
    local cfg = PugItemCreator_GetConfig()
    if type(raw) == "table" and type(raw.Rewards) == "table" then
        raw = raw.Rewards
    end
    if type(raw) ~= "table" then
        return nil, "Missing mystery box rewards."
    end

    local minimumRewardCount = tonumber(cfg.mysteryBox.rewardItems) or 3
    local rareChance = tonumber(cfg.mysteryBox.requireRareChance) or 0.5
    local craftedItems = PugItemCreator_GetCraftedItemMap(cookstations)
    local createdTypes = PugItemCreator_GetCreatedItemTypes(businessRow)
    local rewards, seen = {}, {}
    local hasRare = false
    local totalChance = 0.0

    for _, reward in ipairs(raw) do
        if type(reward) == "table" then
            local itemName = tostring(reward.item or reward.Item or reward.reward or reward.Reward or ""):lower()
            local chance = tonumber(reward.chance or reward.Chance or reward.percent or reward.Percent)
            if itemName == "" then
                return nil, "Mystery reward item is missing."
            end
            if not craftedItems[itemName] then
                return nil, ("Mystery reward %s must already be in this business's crafting stations."):format(itemName)
            end
            if createdTypes[itemName] == "neither" or createdTypes[itemName] == "mysterybox" then
                return nil, ("Mystery reward %s must be a food/drink crafted item."):format(itemName)
            end
            if seen[itemName] then
                return nil, "Mystery reward items cannot be duplicated."
            end
            if not PugItemCreator_ChanceAllowed(chance, cfg.mysteryBox.chancePresets) then
                return nil, "Mystery reward chance must use a configured preset."
            end

            seen[itemName] = true
            if math.abs(chance - rareChance) < 0.001 then
                hasRare = true
            end
            totalChance = totalChance + chance
            rewards[#rewards + 1] = {
                item = itemName,
                label = tostring(reward.label or reward.Label or itemName),
                chance = chance,
            }
        end
    end

    if #rewards < minimumRewardCount then
        return nil, ("Mystery boxes require at least %d reward items."):format(minimumRewardCount)
    end
    if not hasRare then
        return nil, ("One mystery reward must use the %.1f%% chance."):format(rareChance)
    end
    if totalChance > 100.0 then
        return nil, "Mystery reward chances cannot total over 100%."
    end

    return rewards
end



-- [ITEM CREATOR INVENTORY FILE HELPERS] --
local function PugStringTrim(value)
    if value == nil then return nil end
    value = tostring(value)
    value = value:gsub("^%s+", ""):gsub("%s+$", "")
    if value == "" then return nil end
    return value
end

local function PugLuaQuote(value)
    value = tostring(value or "")
    value = value:gsub("\\", "\\\\"):gsub("\r", "\\r"):gsub("\n", "\\n"):gsub("'", "\\'")
    return "'" .. value .. "'"
end

local function PugIsQbox()
    return GetResourceState("qbx_core") == "started" or GetResourceState("qbx-core") == "started"
end

local function PugGetItemImage(itemInfo)
    local img = PugStringTrim(itemInfo and (itemInfo.Image or itemInfo.image))
    if not img then
        return nil
    end
    return img
end
local function PugNormalizeImageUrl(url)
    url = PugStringTrim(url)
    if not url then
        return nil, "Missing item image."
    end

    -- Allow local image names (e.g. "burger.png") or any scheme URLs (e.g. http(s)://, nui://).
    if not url:match("^[%w]+://") then
        if url:find("/") or url:find("\\") or url:find("%.%.") then
            return nil, "Invalid local image name."
        end
        return url, nil
    end

    -- Optional domain allowlist via Config.ItemImage.AllowedDomains (applies to http(s) only)
    if url:match("^https?://") then
        local cfg = Config.ItemImage or {}
        local allowed = cfg.AllowedDomains
        if type(allowed) == "table" and #allowed > 0 then
            local host = url:match("^https?://([^/]+)") or ""
            host = host:gsub(":%d+$", ""):lower()
            local ok = false
            for _, dom in ipairs(allowed) do
                dom = tostring(dom or ""):lower()
                if dom ~= "" then
                    if host == dom or host:sub(-(#dom + 1)) == "." .. dom then
                        ok = true
                        break
                    end
                end
            end
            if not ok then
                return nil, "Image host is not allowed."
            end
        end
    end

    return url, nil
end

local function PugDetectQBCoreItemsRef(content)
    if content and content:find("QBShared%.Items") then
        return "QBShared.Items"
    elseif content and content:find("QBCore%.Shared%.Items") then
        return "QBCore.Shared.Items"
    end
    return "QBShared.Items"
end

local function PugBuildQBCoreItemData(itemInfo)
    local itemName = tostring(itemInfo.Item)
    local image = PugGetItemImage(itemInfo) or (itemName .. ".png")

    return {
        name = itemName,
        label = tostring(itemInfo.Label or itemName),
        weight = math.ceil((tonumber(itemInfo.Weight) or 0) * 1000),
        type = "item",
        image = image,
        unique = itemInfo.Unique == true,
        useable = true,
        shouldClose = true,
        combinable = false,
        description = tostring(itemInfo.Description or ""),
    }
end

local function PugBuildOxItemData(itemInfo)
    local itemName = tostring(itemInfo.Item)
    return {
        label = tostring(itemInfo.Label or itemName),
        weight = math.ceil((tonumber(itemInfo.Weight) or 0) * 1000),
        stack = not (itemInfo.Unique == true),
        close = true,
        consume = 0,
        description = tostring(itemInfo.Description or ""),
    }
end

local function PugUpsertQBCoreItemsFile(itemInfo)
    local resource = Config.CoreName or "qb-core"
    local path = "shared/items.lua"
    local content = LoadResourceFile(resource, path)
    if not content then
        return false, ("Unable to read %s/%s"):format(resource, path)
    end

    local itemName = tostring(itemInfo.Item or ""):lower()
    if itemName == "" then
        return false, "Invalid item name"
    end

    local escaped = itemName:gsub("([^%w_])", "%%%1")
    local itemsRef = PugDetectQBCoreItemsRef(content)
    local itemsRefPattern = itemsRef:gsub("([^%w_])", "%%%1")

    -- Key can be `foo = {}` OR `['foo'] = {}`
    if content:find("\n%s*" .. escaped .. "%s*=%s*{") or content:find("%[%s*['\"]" .. escaped .. "['\"]%s*%]") then
        return true, "exists"
    end
    if content:find(itemsRefPattern .. "%[%s*['\"]" .. escaped .. "['\"]%s*%]") then
        return true, "exists"
    end

    local data = PugBuildQBCoreItemData(itemInfo)
    local entry = ("\n%s[%s] = { name = %s, label = %s, weight = %d, type = 'item', image = %s, unique = %s, useable = %s, shouldClose = true, combinable = false, description = %s }\n"):format(
        itemsRef,
        PugLuaQuote(itemName),
        PugLuaQuote(itemName),
        PugLuaQuote(data.label),
        tonumber(data.weight) or 0,
        PugLuaQuote(data.image),
        tostring(data.unique == true),
        tostring(data.useable == true),
        PugLuaQuote(data.description)
    )

    local insertAt
    local searchFrom = 1
    while true do
        local s = content:find("\nreturn%s", searchFrom)
        if not s then
            break
        end
        insertAt = s
        searchFrom = s + 1
    end

    local newContent
    if insertAt then
        newContent = content:sub(1, insertAt - 1) .. entry .. content:sub(insertAt)
    else
        newContent = content .. entry
    end

    SaveResourceFile(resource, path, newContent, -1)
    return true, "written"
end

local function PugRemoveQBCoreItemsFile(itemName)
    local resource = Config.CoreName or "qb-core"
    local path = "shared/items.lua"
    local content = LoadResourceFile(resource, path)
    if not content then return false end

    itemName = tostring(itemName or ""):lower()
    if itemName == "" then return false end

    local escaped = itemName:gsub("([^%w_])", "%%%1")
    local itemsRef = PugDetectQBCoreItemsRef(content)
    local itemsRefPattern = itemsRef:gsub("([^%w_])", "%%%1")

    local patternAssign = itemsRefPattern .. "%[%s*['\"]" .. escaped .. "['\"]%s*%]%s*=%s*%b{}%s*,?\n?"
    local newContent, n1 = content:gsub(patternAssign, "")

    local patternTable = "\n%s*" .. escaped .. "%s*=%s*%b{}%s*,?\n?"
    newContent, n2 = newContent:gsub(patternTable, "\n")

    if (n1 or 0) + (n2 or 0) > 0 then
        SaveResourceFile(resource, path, newContent, -1)
        return true
    end
    return false
end

local function PugUpsertOxInventoryItemsFile(itemInfo)
    local resource = "ox_inventory"
    local path = "data/items.lua"
    local content = LoadResourceFile(resource, path)
    if not content then
        return false, ("Unable to read %s/%s"):format(resource, path)
    end

    -- Compile only; never execute an inventory file while checking its syntax.
    local validOriginal = load(content:gsub("^\239\187\191", ""), "@ox_inventory/data/items.lua", "t", {})
    if not validOriginal then
        return false, "Existing ox_inventory/data/items.lua has invalid Lua syntax"
    end

    local itemName = tostring(itemInfo.Item or ""):lower()
    if itemName == "" then
        return false, "Invalid item name"
    end

    local escaped = itemName:gsub("([^%w_])", "%%%1")
    if content:find("%[%s*['\"]" .. escaped .. "['\"]%s*%]%s*=%s*%b{}") or content:find("\n%s*" .. escaped .. "%s*=%s*%b{}") then
        return true, "exists"
    end

    local data = PugBuildOxItemData(itemInfo)
    local insertPos = content:match("()%s*}%s*$")
    if not insertPos then
        return false, "Could not locate end of items table"
    end

    local image = PugGetItemImage(itemInfo) or (itemName .. ".png")
    local imageLine = ("        client = { image = %s },\n"):format(PugLuaQuote(image))

    local entry = ("\n    [%s] = {\n        label = %s,\n        weight = %d,\n        stack = %s,\n        close = true,\n        consume = 0,\n        description = %s,\n%s    },\n"):format(
        PugLuaQuote(itemName),
        PugLuaQuote(data.label),
        tonumber(data.weight) or 0,
        tostring(data.stack == true),
        PugLuaQuote(data.description),
        imageLine
    )

    local newContent = content:sub(1, insertPos - 1) .. entry .. content:sub(insertPos)
    local validResult = load(newContent:gsub("^\239\187\191", ""), "@ox_inventory/data/items.lua", "t", {})
    if not validResult then
        -- Lua allows the previous last field to omit its separator.
        newContent = content:sub(1, insertPos - 1) .. "\n," .. entry .. content:sub(insertPos)
        validResult = load(newContent:gsub("^\239\187\191", ""), "@ox_inventory/data/items.lua", "t", {})
    end
    if not validResult then
        return false, "Unable to append item without invalidating ox_inventory/data/items.lua"
    end
    if SaveResourceFile(resource, path, newContent, -1) == false then
        return false, "Unable to save ox_inventory/data/items.lua"
    end
    return true, "written"
end

local function PugRemoveOxInventoryItemsFile(itemName)
    local resource = "ox_inventory"
    local path = "data/items.lua"
    local content = LoadResourceFile(resource, path)
    if not content then return false end

    itemName = tostring(itemName or ""):lower()
    if itemName == "" then return false end

    local escaped = itemName:gsub("([^%w_])", "%%%1")
    local pattern = "%[%s*['\"]" .. escaped .. "['\"]%s*%]%s*=%s*%b{}%s*,?\n?"
    local newContent, n = content:gsub(pattern, "")

    if (n or 0) > 0 then
        SaveResourceFile(resource, path, newContent, -1)
        return true
    end

    return false
end

local function PugRuntimeRegisterOxItem(itemInfo)
    if GetResourceState("ox_inventory") ~= "started" then
        return false
    end

    local items = exports.ox_inventory:Items()
    if type(items) ~= "table" then
        return false
    end

    local itemName = tostring(itemInfo.Item or ""):lower()
    if itemName == "" then
        return false
    end

    if items[itemName] then
        return true
    end

    items[itemName] = PugBuildOxItemData(itemInfo)
    return true
end


function PugRuntimeRegisterQBCoreItem(itemInfo)
    if Framework ~= "QBCore" then
        return false
    end

    local itemName = tostring(itemInfo and itemInfo.Item or ""):lower()
    if itemName == "" then
        return false
    end

    local data = PugBuildQBCoreItemData(itemInfo)

    if FWork and FWork.Shared and type(FWork.Shared.Items) == "table" then
        FWork.Shared.Items[itemName] = data
        return true
    end

    if QBCore and QBCore.Shared and type(QBCore.Shared.Items) == "table" then
        QBCore.Shared.Items[itemName] = data
        return true
    end

    return false
end

local function PugIsResourceStarted(name)
    return name ~= nil and GetResourceState(name) == "started"
end

local function PugGetQBCoreResource()
    if Framework == "QBCore" and PugIsResourceStarted(Config.CoreName) then
        return Config.CoreName
    end
    if PugIsResourceStarted("qb-core") then
        return "qb-core"
    end
    return nil
end

local function PugTryRegisterItem_QBCore(itemInfo)
    local core = PugGetQBCoreResource()
    if not core then
        return false
    end

    local ok, res = pcall(function()
        return exports[core]:PugRegisterItem(itemInfo, { persist = true })
    end)

    if ok and res == true then
        PugRuntimeRegisterQBCoreItem(itemInfo)
        return true
    end

    -- Fallback: runtime-only (no persistence)
    return PugRuntimeRegisterQBCoreItem(itemInfo)
end

local function PugTryRegisterItem_OxInventory(itemInfo)
    if not PugIsResourceStarted("ox_inventory") then
        return false
    end

    -- Own persistence so older integration hooks cannot append invalid Lua.
    -- Saving to data/items.lua is best effort. A failed save must not stop the item
    -- from being registered, because created items are registered again from the
    -- database on every start.
    local okPersist, persisted, persistMsg = pcall(PugUpsertOxInventoryItemsFile, itemInfo)
    if not okPersist then
        persisted, persistMsg = false, persisted
    end
    if not persisted then
        print(("[pug-businesscreator] Could not save item %s to ox_inventory/data/items.lua directly (%s). Asking ox_inventory to save it through the PugRegisterItem export instead."):format(tostring(itemInfo.Item), tostring(persistMsg)))
    end

    local ok, res, msg = pcall(function()
        -- If our own save failed, let ox_inventory save its own data/items.lua (no filesystem permission needed).
        return exports.ox_inventory:PugRegisterItem(itemInfo, { persist = not persisted, broadcast = true })
    end)

    if ok and res == true then
        if not persisted then
            print(("[pug-businesscreator] ox_inventory export result for %s: %s"):format(tostring(itemInfo.Item), tostring(msg)))
        end
        return true
    end

    print(("[pug-businesscreator] ox_inventory PugRegisterItem export did not register %s (%s). Using runtime registration instead."):format(tostring(itemInfo.Item), tostring(ok and (msg or res) or res)))
    return PugRuntimeRegisterOxItem(itemInfo)
end

local function PugRegisterCreatedItemInBackends(itemInfo)
    local okCore = true
    local okOx = true

    if PugGetQBCoreResource() then
        okCore = PugTryRegisterItem_QBCore(itemInfo)
    end

    if PugIsResourceStarted("ox_inventory") then
        okOx = PugTryRegisterItem_OxInventory(itemInfo)
    end

    if not okCore or not okOx then
        print(("[pug-businesscreator] Item register failed for %s (qb-core: %s, ox_inventory: %s)."):format(tostring(itemInfo and itemInfo.Item), tostring(okCore), tostring(okOx)))
    end

    return okCore and okOx
end

local PugUseMysteryBoxItem

local function PugRegisterCreatedItemUsable(itemInfo)
    local itemName = tostring(itemInfo.Item or ""):lower()
    if itemName == "" then
        return false
    end

    local itemType = PugItemCreator_NormalizeType(itemInfo.Type)

    if PugIsQbox() and GetResourceState("qbx_core") == "started" then
        local ok = pcall(function()
            exports["qbx_core"]:CreateUseableItem(itemName, function(source, item)
                if itemType == "mysterybox" and PugUseMysteryBoxItem then
                    PugUseMysteryBoxItem(source, itemInfo)
                else
                    TriggerClientEvent("Pug:client:ConsumeItem", source, itemInfo)
                end
            end)
        end)
        return ok
    end

    if Framework == "QBCore" and FWork and FWork.Functions and FWork.Functions.CreateUseableItem then
        FWork.Functions.CreateUseableItem(itemName, function(source, item)
            if itemType == "mysterybox" and PugUseMysteryBoxItem then
                PugUseMysteryBoxItem(source, itemInfo)
            else
                TriggerClientEvent("Pug:client:ConsumeItem", source, itemInfo)
            end
        end)
        return true
    end

    if Framework == "ESX" and FWork and FWork.RegisterUsableItem then
        FWork.RegisterUsableItem(itemName, function(source)
            if itemType == "mysterybox" and PugUseMysteryBoxItem then
                PugUseMysteryBoxItem(source, itemInfo)
            else
                TriggerClientEvent("Pug:client:ConsumeItem", source, itemInfo)
            end
        end)
        return true
    end

    return false
end

function PugBusinessCreator_RegisterCreatedItemsForRow(row)
    local decoded = PugDecodeBusinessFeatureList(row and row.createditems)
    for _, itemInfo in pairs(decoded) do
        if type(itemInfo) == "table" and itemInfo.Item then
            itemInfo.Item = tostring(itemInfo.Item):lower()
            pcall(function()
                PugRegisterCreatedItemInBackends(itemInfo)
            end)
            pcall(function()
                PugRegisterCreatedItemUsable(itemInfo)
            end)
        end
    end
end

local function PugInventoryAdd(src, itemName, amount, metadata)
    amount = tonumber(amount) or 1

    if GetResourceState("tgiann-inventory") == "started" then
        local ok, res = pcall(function()
            return exports["tgiann-inventory"]:AddItem(src, itemName, amount, false, metadata)
        end)
        return ok and res ~= false
    end

    if GetResourceState("ox_inventory") == "started" then
        local ok, res = pcall(function()
            return exports.ox_inventory:AddItem(src, itemName, amount, metadata)
        end)
        return ok and res ~= false
    end

    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if Player and Player.AddItem then
        local ok, res = pcall(function()
            return Player.AddItem(itemName, amount, false, metadata)
        end)
        return ok and res ~= false
    end

    return false
end

local function PugInventoryRemove(src, itemName, amount, metadata)
    amount = math.floor(tonumber(amount) or 1)
    if amount <= 0 then
        return false
    end

    if GetResourceState("tgiann-inventory") == "started" then
        local ok, res = pcall(function()
            return exports["tgiann-inventory"]:RemoveItem(src, itemName, amount)
        end)
        return ok and res ~= false
    end

    if GetResourceState("ox_inventory") == "started" then
        local ok, res = pcall(function()
            return exports.ox_inventory:RemoveItem(src, itemName, amount, metadata)
        end)
        return ok and res ~= false
    end

    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if Player and Player.RemoveItem then
        local ok, res = pcall(function()
            return Player.RemoveItem(itemName, amount)
        end)
        return ok and res ~= false
    end

    return false
end

local function PugPickMysteryReward(rewards)
    if type(rewards) ~= "table" or #rewards == 0 then
        return nil
    end

    local fallback = rewards[1]
    for _, reward in ipairs(rewards) do
        if (tonumber(reward.chance) or 0) > (tonumber(fallback and fallback.chance) or 0) then
            fallback = reward
        end
    end

    local roll = math.random() * 100.0
    local running = 0.0
    for _, reward in ipairs(rewards) do
        running = running + (tonumber(reward.chance) or 0)
        if roll <= running then
            return reward
        end
    end

    return fallback
end

local function PugMysteryBoxOpenDuration(itemInfo)
    local animation = Config.ItemconsumerAnimation and Config.ItemconsumerAnimation.mystery_box_open
    local duration = animation and animation.AnimationOptions and tonumber(animation.AnimationOptions.EmoteDuration)
    if not duration or duration <= 0 then
        duration = 5500
    end

    return math.floor(duration)
end

PugUseMysteryBoxItem = function(src, itemInfo)
    if type(itemInfo) ~= "table" then
        return
    end

    local boxItem = tostring(itemInfo.Item or ""):lower()
    local rewards = itemInfo.MysteryBox and itemInfo.MysteryBox.Rewards or itemInfo.MysteryRewards
    local guaranteed = itemInfo.MysteryBox and itemInfo.MysteryBox.Guaranteed or itemInfo.MysteryGuaranteed or itemInfo.GuaranteedItems
    if boxItem == "" or type(rewards) ~= "table" or #rewards == 0 then
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "This mystery box is not configured correctly.", "error")
        return
    end

    local reward = PugPickMysteryReward(rewards)
    if not reward or not reward.item then
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "This mystery box has no valid rewards.", "error")
        return
    end

    if not PugInventoryRemove(src, boxItem, 1, nil) then
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "You do not have this mystery box.", "error")
        return
    end

    if Framework == "QBCore" and FWork and FWork.Shared and FWork.Shared.Items and FWork.Shared.Items[boxItem] then
        TriggerClientEvent('inventory:client:ItemBox', src, FWork.Shared.Items[boxItem], "remove", 1)
    end

    local openDuration = PugMysteryBoxOpenDuration(itemInfo)
    itemInfo.Type = "mysterybox"
    TriggerClientEvent("Pug:client:PlayMysteryBoxOpenAnimation", src, itemInfo, openDuration)
    Wait(openDuration)

    local addedItems = {}
    for _, guaranteedItem in ipairs(type(guaranteed) == "table" and guaranteed or {}) do
        if type(guaranteedItem) == "table" then
            local guaranteedName = tostring(guaranteedItem.item or guaranteedItem.Item or ""):lower()
            local guaranteedAmount = math.max(1, math.floor(tonumber(guaranteedItem.amount or guaranteedItem.Amount) or 1))
            if guaranteedName ~= "" then
                local guaranteedAdded = PugInventoryAdd(src, guaranteedName, guaranteedAmount, nil)
                if not guaranteedAdded then
                    PugInventoryAdd(src, boxItem, 1, nil)
                    for _, added in ipairs(addedItems) do
                        PugInventoryRemove(src, added.item, added.amount, nil)
                    end
                    TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Your inventory could not accept the guaranteed mystery items.", "error")
                    return
                end
                addedItems[#addedItems + 1] = { item = guaranteedName, amount = guaranteedAmount }
                if Framework == "QBCore" and FWork and FWork.Shared and FWork.Shared.Items and FWork.Shared.Items[guaranteedName] then
                    TriggerClientEvent('inventory:client:ItemBox', src, FWork.Shared.Items[guaranteedName], "add", guaranteedAmount)
                end
            end
        end
    end

    local rewardItem = tostring(reward.item or ""):lower()
    local added = PugInventoryAdd(src, rewardItem, 1, nil)
    if not added then
        PugInventoryAdd(src, boxItem, 1, nil)
        for _, addedItem in ipairs(addedItems) do
            PugInventoryRemove(src, addedItem.item, addedItem.amount, nil)
        end
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Your inventory could not accept the mystery reward.", "error")
        return
    end

    if Framework == "QBCore" and FWork and FWork.Shared and FWork.Shared.Items and FWork.Shared.Items[rewardItem] then
        TriggerClientEvent('inventory:client:ItemBox', src, FWork.Shared.Items[rewardItem], "add", 1)
    end

    TriggerClientEvent("Pug:client:ShowBusinessNotify", src, ("Mystery box opened: %s"):format(tostring(reward.label or rewardItem)), "success")
end

RegisterServerEvent('Pug:server:CreateNewServerItem', function(ItemInfo)
    local src = source

    if not IsBusinessCreatorJob(src) then
        return
    end

    local ok, err = pcall(function()
        if type(ItemInfo) ~= "table" then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Invalid item payload.", "error")
            return
        end

        ItemInfo.Job = tostring(ItemInfo.Job or "")
        if ItemInfo.Job == "" then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Missing business job.", "error")
            return
        end

        ItemInfo.Item = PugItemCreator_ApplyBusinessSuffix(ItemInfo.Item, ItemInfo.Job)
        if ItemInfo.Item == "" then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Missing item name.", "error")
            return
        end

        local itemType = PugItemCreator_NormalizeType(ItemInfo.Type or ItemInfo.ItemType)
        ItemInfo.Type = itemType
        local creatorCfg = PugItemCreator_GetConfig()
        local ingredientLimits = nil
        if itemType == "mysterybox" then
            ingredientLimits = {
                minIngredients = creatorCfg.mysteryBox.requiredIngredients,
                maxIngredients = creatorCfg.mysteryBox.requiredIngredients,
            }
        elseif itemType == "neither" then
            ingredientLimits = {
                minIngredients = creatorCfg.nonFood.minIngredients,
                maxIngredients = creatorCfg.nonFood.maxIngredients,
            }
        end

        local benchTarget = ItemInfo.CookStationTarget or ItemInfo.BenchTarget or ItemInfo.CraftingBenchTarget
        if type(benchTarget) ~= "table" or benchTarget.x == nil or benchTarget.y == nil or benchTarget.z == nil then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "You must select a crafting bench.", "error")
            return
        end

        local benchVec = vector3(tonumber(benchTarget.x) or 0.0, tonumber(benchTarget.y) or 0.0, tonumber(benchTarget.z) or 0.0)
        ItemInfo.CookStationTarget = { x = benchVec.x + 0.0, y = benchVec.y + 0.0, z = benchVec.z + 0.0 }

        local ingredients = {}
        if itemType ~= "mysterybox" then
            local ingErr
            ingredients, ingErr = PugItemCreator_NormalizeIngredients(ItemInfo.Ingredients, ingredientLimits)
            if not ingredients then
                TriggerClientEvent("Pug:client:ShowBusinessNotify", src, ingErr or "Invalid ingredients.", "error")
                return
            end
        end

        ItemInfo.Label = tostring(ItemInfo.Label or ItemInfo.Item)
        ItemInfo.Description = tostring(ItemInfo.Description or "")
        ItemInfo.Ingredients = ingredients

        local totals = itemType == "mysterybox" and { hunger = 0, water = 0, health = 0, armor = 0, stress = 0 } or PugItemCreator_CalcTotals(ingredients)
        if itemType == "neither" then totals = { hunger = 0, water = 0, health = 0, armor = 0, stress = 0 } end
        ItemInfo.Increase = totals.hunger
        ItemInfo.IncreaseWater = totals.water
        ItemInfo.IncreaseHealth = totals.health
        ItemInfo.IncreaseArmor = totals.armor
        ItemInfo.IncreaseStress = totals.stress

        ItemInfo.Weight = math.floor(tonumber(ItemInfo.Weight) or 1)
        if ItemInfo.Weight < 1 then
            ItemInfo.Weight = 1
        elseif ItemInfo.Weight > 5 then
            ItemInfo.Weight = 5
        end

        -- Use the URL directly; do not fetch/write images anywhere.
        local image = PugGetItemImage(ItemInfo)
        ItemInfo.Image = image or ItemInfo.Image
        -- Validate image URL (stored + used as-is; no downloads, no cross-resource file writes).
        local imageUrl, imgErr = PugNormalizeImageUrl(ItemInfo.Image)
        if not imageUrl then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, tostring(imgErr or "Invalid image URL."), "error")
            return
        end
        ItemInfo.Image = imageUrl

        -- Fetch business row once (we need cookstations + createditems).
        local result = MySQL.query.await('SELECT * FROM pug_businesses', {})
        local businessRow = nil
        if result and result[1] ~= nil then
            for _, v in pairs(result) do
                if tostring(v.job or ""):lower() == ItemInfo.Job:lower() then
                    businessRow = v
                    break
                end
            end
        end

        if not businessRow then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Business not found.", "error")
            return
        end

        -- Decode cookstations and ensure the chosen bench exists in this business.
        local cookstations = {}
        if type(businessRow.cookstations) == "string" and businessRow.cookstations ~= "" then
            local okDec, decoded = pcall(json.decode, businessRow.cookstations)
            if okDec and type(decoded) == "table" then
                cookstations = decoded
            end
        elseif type(businessRow.cookstations) == "table" then
            cookstations = businessRow.cookstations
        end

        local stationKey = nil
        local requestedStationIndex = tonumber(ItemInfo.CookStationEntryIndex or ItemInfo.CookStationIndex or ItemInfo.EntryIndex)
        if requestedStationIndex ~= nil and type(cookstations[requestedStationIndex]) == "table" then
            local stationVec = PugFeatureTargetVector(cookstations[requestedStationIndex].Target)
            if stationVec and #(stationVec - benchVec) <= PUG_TARGET_MERGE_DISTANCE then
                stationKey = requestedStationIndex
            end
        end

        for k, station in pairs(cookstations) do
            if stationKey then break end
            if type(station) == "table" and station.Target and station.Target.x and station.Target.y and station.Target.z then
                local stationVec = vector3(station.Target.x + 0.0, station.Target.y + 0.0, station.Target.z + 0.0)
                if #(stationVec - benchVec) <= PUG_TARGET_MERGE_DISTANCE then
                    stationKey = k
                    break
                end
            end
        end

        if not stationKey then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Crafting bench not found for this business.", "error")
            return
        end

        if itemType == "mysterybox" then
            local guaranteed, guaranteedErr = PugItemCreator_NormalizeMysteryGuaranteed(ItemInfo.MysteryBox or ItemInfo.MysteryGuaranteed or ItemInfo.GuaranteedItems or ItemInfo.Ingredients, cookstations, businessRow)
            if not guaranteed then
                TriggerClientEvent("Pug:client:ShowBusinessNotify", src, guaranteedErr or "Invalid guaranteed mystery box items.", "error")
                return
            end
            ingredients = guaranteed
            ItemInfo.Ingredients = guaranteed

            local rewards, rewardErr = PugItemCreator_NormalizeMysteryRewards(ItemInfo.MysteryBox or ItemInfo.MysteryRewards, cookstations, businessRow)
            if not rewards then
                TriggerClientEvent("Pug:client:ShowBusinessNotify", src, rewardErr or "Invalid mystery box rewards.", "error")
                return
            end
            ItemInfo.MysteryBox = { Guaranteed = guaranteed, Rewards = rewards }
        else
            ItemInfo.MysteryBox = nil
        end

        -- Register item in any running item backends (qb-core shared + ox_inventory items).
        local registered = PugRegisterCreatedItemInBackends(ItemInfo)
        if not registered then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Item register failed. Ensure qb-core and/or ox_inventory exports are installed and the resources are started.", "error")
            return
        end

        
        -- Invalidate cached ox_inventory item lookups on all clients (so newly created items show immediately).
        if GetResourceState("ox_inventory") == "started" then
            TriggerClientEvent("Pug:client:RefreshOxItemsCache", -1, ItemInfo.Item)
        end

        

        if Framework == "QBCore" then
            TriggerClientEvent("Pug:client:RefreshTempFworkCache", -1)
        end
        -- Register usable item callback
        pcall(function()
            PugRegisterCreatedItemUsable(ItemInfo)
        end)

        -- Patch the selected bench with the new recipe (replaces existing recipe with same output item).
        local station = cookstations[stationKey] or {}
        local stationData = {}
        if type(station.CookStationData) == "table" then
            for _, recipe in pairs(station.CookStationData) do
                if type(recipe) == "table" then
                    stationData[#stationData + 1] = recipe
                end
            end
        end

        local requiredItems = PugItemCreator_IngredientsToRequiredItems(ingredients)
        local recipeEntry = {
            MainIngredientItem = ItemInfo.Item,
            AmountCanCraft = 1,
            RequiredItems = requiredItems,
        }

        local replaced = false
        for i, recipe in ipairs(stationData) do
            if type(recipe) == "table" and recipe.MainIngredientItem and tostring(recipe.MainIngredientItem):lower() == ItemInfo.Item then
                stationData[i] = recipeEntry
                replaced = true
                break
            end
        end

        if not replaced then
            stationData[#stationData + 1] = recipeEntry
        end

        station.CookStationData = stationData
        cookstations[stationKey] = station

        -- Update created item list for this business.
        local existingItems = {}
        if type(businessRow.createditems) == "string" and businessRow.createditems ~= "" then
            local okItems, decoded = pcall(json.decode, businessRow.createditems)
            if okItems and type(decoded) == "table" then
                existingItems = decoded
            end
        elseif type(businessRow.createditems) == "table" then
            existingItems = businessRow.createditems
        end

        local Upgrades = { ItemInfo }
        for _, i in pairs(existingItems) do
            Upgrades[#Upgrades + 1] = i
        end

        MySQL.update.await('UPDATE pug_businesses SET createditems = ?, cookstations = ? WHERE LOWER(job) = ?', {
            json.encode(Upgrades),
            json.encode(cookstations),
            tostring(ItemInfo.Job or ""):lower()
        })

        -- Refresh clients so the new recipe shows up immediately.
        local result2 = PugGetBusinessDataForTablet()
        if result2 and result2[1] then
            TriggerClientEvent("Pug:client:UpdateAllBsuinessData", -1, result2)
            for _, row2 in pairs(result2) do
                if tostring(row2.job or ""):lower() == ItemInfo.Job:lower() then
                    TriggerClientEvent("Pug:client:CreateAllTargetscookstations", -1, row2)
                    break
                end
            end
        end

        -- Give item to player (best-effort; may require inventory restart on ox/qbox).
        local added = PugInventoryAdd(src, ItemInfo.Item, 1, nil)
        if not added then
            print(("[pug-businesscreator] Failed to give %s to %s (inventory may need restart)."):format(ItemInfo.Item, tostring(src)))
        end

        if Framework == "QBCore" and FWork and FWork.Shared and FWork.Shared.Items and FWork.Shared.Items[ItemInfo.Item] then
            TriggerClientEvent('inventory:client:ItemBox', src, FWork.Shared.Items[ItemInfo.Item], "add", 1)
        end

        local restartMsg = "Item created and added to the selected crafting bench. This resource will re-register all created items on restart."
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, restartMsg, "success")
    end)

    if not ok then
        print(("[pug-businesscreator] CreateNewServerItem crashed: %s"):format(tostring(err)))
        TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "Item creation failed (see server console).", "error")
    end
end)



CreateThread(function()
    CreateDataBaseIfDoesNotExist()

    local result = MySQL.query.await('SELECT * FROM pug_businesses', {})
    if not result or result[1] == nil then
        return
    end

    for _, v in pairs(result) do
        local decoded = json.decode(v["createditems"] or "[]") or {}
        for _, j in pairs(decoded) do
            if type(j) == "table" and j.Item then
                j.Item = tostring(string.lower(j.Item))

                -- Register item in any running item backends (qb-core shared + ox_inventory items).
                pcall(function()
                    PugRegisterCreatedItemInBackends(j)
                end)

                -- Ensure items stay usable after restart
                pcall(function()
                    PugRegisterCreatedItemUsable(j)
                end)
            end
        end
    end
end)

RegisterNetEvent("Pug:server:RemoveCustomBusinessitem", function(Data)
    local src = source
    local hasPerms = HasPermission(src)
    if not hasPerms then
        BanBusinessPlayer(src)
        return
    end

    local jobName = tostring(Data and Data.Job or "")
    local itemName = tostring(Data and Data.Item or ""):lower()
    if jobName == "" or itemName == "" then
        return
    end

    local result = MySQL.query.await('SELECT * FROM pug_businesses', {})
    if not result or result[1] == nil then
        return
    end

    local Upgrades = {}
    for k, v in pairs(result) do
        local ThisJob = result[k]["job"]
        if ThisJob == jobName then
            local DecodedFeatureData = json.decode(v["createditems"] or "[]") or {}

            for _, j in pairs(DecodedFeatureData) do
                if type(j) == "table" and tostring(j.Item or ""):lower() == itemName then
                    for _, pid in pairs(Config.FrameworkFunctions.GetPlayers()) do
                        local Player = Config.FrameworkFunctions.GetPlayer(pid)
                        if Player ~= nil then
                            local ItemAmount

                            if Config.InventoryType == "ox_inventory" and GetResourceState("ox_inventory") == "started" then
                                ItemAmount = exports.ox_inventory:GetItem(pid, itemName, false, true)
                            elseif Config.InventoryType == "codem-inventory" then
                                ItemAmount = exports["codem-inventory"]:GetItemsTotalAmount(pid, itemName)
                            else
                                local item1 = GetItemByName(pid, itemName)
                                if item1 ~= nil then
                                    ItemAmount = item1.amount
                                end
                            end

                            ItemAmount = tonumber(ItemAmount) or 0
                            if ItemAmount > 0 then
                                if GetResourceState("tgiann-inventory") == "started" then
                                    exports["tgiann-inventory"]:RemoveItem(pid, itemName, ItemAmount)
                                elseif GetResourceState("ox_inventory") == "started" then
                                    exports.ox_inventory:RemoveItem(pid, itemName, ItemAmount)
                                else
                                    Player.RemoveItem(itemName, ItemAmount)
                                end
                            end
                        end
                    end

                    Wait(250)

                    -- runtime + file removal
                    if Framework == "QBCore" and not PugIsQbox() then
                        pcall(function()
                            exports[Config.CoreName]:RemoveItem(itemName)
                        end)
                    else
                        if GetResourceState("ox_inventory") == "started" then
                            local items = exports.ox_inventory:Items()
                            if type(items) == "table" then
                                items[itemName] = nil
                            end
                        end
                    end
                    if GetResourceState("ox_inventory") == "started" then
                        TriggerClientEvent("Pug:client:RefreshOxItemsCache", -1, itemName)
                    end
                else
                    Upgrades[#Upgrades + 1] = j
                end
            end
        end
    end

    MySQL.update('UPDATE pug_businesses SET createditems = ? WHERE job = ?', { json.encode(Upgrades), jobName })
end)

------------------------------

---------- [Callbacks] ----------
Config.FrameworkFunctions.CreateCallback('Pug:serverCB:GetBusinessData', function(source, cb)
	local result = PugGetBusinessDataForTablet()
	if result[1] ~= nil then
		cb(result)
	else
		cb(false)
	end
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessPresets:List', function(source, cb)
    if not HasPermission(source) then
        cb({ ok = false, message = "You do not have permission to view business presets." })
        return
    end

    cb({ ok = true, presets = PugBusinessPresetList() })
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessPresets:Export', function(source, cb, jobName)
    cb(PugBusinessPresetExport(source, jobName))
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessPresets:Import', function(source, cb, data)
    cb(PugBusinessPresetImport(source, data or {}))
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessPresets:Delete', function(source, cb, data)
    cb(PugBusinessPresetDelete(source, data or {}))
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:GetBusinessTargetData', function(source, cb)
	local result = PugGetBusinessTargetData()
	if result[1] ~= nil then
		cb(result)
	else
		cb(false)
	end
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:GetCookStationRecipes', function(source, cb, jobName, target, entryIndex)
    if type(jobName) ~= "string" or jobName == "" then
        cb({})
        return
    end

    local jobLower = tostring(jobName):lower()
    local rows = MySQL.query.await('SELECT cookstations FROM pug_businesses WHERE LOWER(job) = ?', { jobLower })
    if not rows or not rows[1] or not rows[1].cookstations then
        cb({})
        return
    end

    local ok, cookstations = pcall(json.decode, rows[1].cookstations or "[]")
    if not ok or type(cookstations) ~= "table" then
        cb({})
        return
    end

    local requestedIndex = tonumber(entryIndex)
    if requestedIndex ~= nil and type(cookstations[requestedIndex]) == "table" then
        local requestedStation = cookstations[requestedIndex]
        local targetVec = PugFeatureTargetVector(target)
        local stationVec = PugFeatureTargetVector(requestedStation.Target)
        if not targetVec or not stationVec or #(stationVec - targetVec) <= PUG_TARGET_MERGE_DISTANCE then
            cb(requestedStation.CookStationData or {})
            return
        end
    end

    if type(target) ~= "table" or target.x == nil or target.y == nil or target.z == nil then
        cb({})
        return
    end

    local tgt = vector3(tonumber(target.x) or 0.0, tonumber(target.y) or 0.0, tonumber(target.z) or 0.0)
    for _, station in pairs(cookstations) do
        if type(station) == "table" and station.Target and station.Target.x and station.Target.y and station.Target.z then
            local s = vector3(station.Target.x + 0.0, station.Target.y + 0.0, station.Target.z + 0.0)
            if #(s - tgt) <= PUG_TARGET_MERGE_DISTANCE then
                cb(station.CookStationData or {})
                return
            end
        end
    end

    cb({})
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:GetNearbyCusomers', function(source, cb, PlyCoords)
	local src = source
    local ClosestPlayerData = {}
    for k, v in pairs(Config.FrameworkFunctions.GetPlayers()) do
        local Distance = #(GetEntityCoords(GetPlayerPed(v)) - PlyCoords)
        if Distance < 15.0 then
            local Player = Config.FrameworkFunctions.GetPlayer(v)
            if Player then
                if Config.Input == "ox_lib" then
                    ClosestPlayerData[#ClosestPlayerData+1] = { value = tonumber(v), label = Config.FrameworkFunctions.GetPlayer(v).PlayerData.charinfo.firstname.." | ID: ("..v..")"  }
                else
                    ClosestPlayerData[#ClosestPlayerData+1] = { value = tonumber(v), text = Config.FrameworkFunctions.GetPlayer(v).PlayerData.charinfo.firstname.." | ID: ("..v..")"  }
                end
            end
        end
	end
	cb(ClosestPlayerData) 
end)

local function PugGetSharedVehicleTable()
    if Framework == "QBCore" then
        if type(FWork) == "table" and type(FWork.Shared) == "table" and type(FWork.Shared.Vehicles) == "table" then
            return FWork.Shared.Vehicles
        end
        if type(QBShared) == "table" and type(QBShared.Vehicles) == "table" then
            return QBShared.Vehicles
        end

        local ok, core = pcall(function()
            return exports[Config.CoreName]:GetCoreObject()
        end)
        if ok and type(core) == "table" and type(core.Shared) == "table" and type(core.Shared.Vehicles) == "table" then
            return core.Shared.Vehicles
        end
    elseif Framework == "ESX" then
        if MySQL and MySQL.query and type(MySQL.query.await) == "function" then
            local ok, rows = pcall(function()
                return MySQL.query.await([[
                    SELECT vehicles.*, vehicle_categories.label AS categoryLabel
                    FROM vehicles
                    LEFT JOIN vehicle_categories ON vehicles.category = vehicle_categories.name
                ]], {})
            end)

            if ok and type(rows) == "table" and #rows > 0 then
                return rows
            end

            ok, rows = pcall(function()
                return MySQL.query.await("SELECT * FROM vehicles", {})
            end)

            if ok and type(rows) == "table" then
                return rows
            end
        end
    end

    return {}
end

local function PugNormalizeGarageVehicleOption(key, data)
    local model
    local label
    local brand
    local category
    local shop
    local price

    if type(data) == "table" then
        model = _pug_trim(data.model) or _pug_trim(key)
        brand = _pug_trim(data.brand)
        local name = _pug_trim(data.name) or _pug_trim(data.label)
        if brand and name then
            label = brand .. " " .. name
        else
            label = name or brand or model
        end
        category = _pug_trim(data.categoryLabel) or _pug_trim(data.category)
        shop = _pug_trim(data.shop)
        price = tonumber(data.price)
    elseif type(data) == "string" then
        model = _pug_trim(data)
        label = model
    else
        model = _pug_trim(key)
        label = model
    end

    if not model then return nil end

    return {
        value = model,
        model = model,
        label = label or model,
        brand = brand,
        category = category,
        shop = shop,
        price = price,
    }
end

local function PugGetGarageVehicleList()
    local vehicles = PugGetSharedVehicleTable()
    local out = {}
    local seen = {}

    for key, data in pairs(vehicles) do
        local option = PugNormalizeGarageVehicleOption(key, data)
        if option and not seen[string.lower(option.model)] then
            seen[string.lower(option.model)] = true
            out[#out + 1] = option
        end
    end

    table.sort(out, function(a, b)
        return string.lower(a.label or a.model or "") < string.lower(b.label or b.model or "")
    end)

    return out
end

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:GetGarageVehicleList', function(source, cb)
    cb(PugGetGarageVehicleList())
end)

Config.FrameworkFunctions.CreateCallback('Pug:server:GetUpdatedCoreDataBusinessCreator', function(source, cb)
    local TempWork
    if GetResourceState("core_inventory") == 'started' then
        TempWork = exports.core_inventory:getItemsList()
    elseif Framework == "QBCore" then
        TempWork = exports[Config.CoreName]:GetCoreObject()
    else
        TempWork = exports[Config.CoreName]:getSharedObject()
    end
	cb(TempWork)
end)
------------------------------

---------- [Commands] ----------
if Framework == "QBCore" then
    -- Business Creator Menu Command
    FWork.Commands.Add(Config.BusinessMenuCommand, "Create business menu", {}, false, function(source, args)
        local src = source
        if not HasPermission(src) then
            TriggerClientEvent('QBCore:Notify', src, BusinessTranslate("NoPermissionPlain"), "error")
            return
        end

        local result = PugGetBusinessDataForTablet()
        if result and result[1] ~= nil then
            TriggerClientEvent("Pug:client:OpenBusinessCreatorUI", src, result)
        else
            TriggerClientEvent("Pug:client:OpenBusinessCreatorUI", src, false)
        end
    end)
    -- View All Created Items Command
    FWork.Commands.Add(Config.ViewAllCreatedItemsCommand, "View or remove any created item", {}, false, function(source, args)
        local src = source
        if not HasPermission(src) then
            TriggerClientEvent('QBCore:Notify', src, BusinessTranslate("NoPermissionPlain"), "error")
            return
        end

        local result = PugGetBusinessDataForTablet()
        if result and result[1] ~= nil then
            TriggerClientEvent("Pug:client:ViewCreatedItemsMenu", src, result)
        else
            TriggerClientEvent('QBCore:Notify', src, BusinessTranslate("NoCreatedItemsFound"), "error")
        end
    end)

else
    -- Business Creator Menu Command
    FWork.RegisterCommand(Config.BusinessMenuCommand, 'user', function(xPlayer, args)
        local src = xPlayer.source
        if not HasPermission(src) then
            TriggerClientEvent('esx:showNotification', src, BusinessTranslate("NoPermissionPlain"))
            return
        end

        local result = PugGetBusinessDataForTablet()
        if result and result[1] ~= nil then
            TriggerClientEvent("Pug:client:OpenBusinessCreatorUI", src, result)
        else
            TriggerClientEvent("Pug:client:OpenBusinessCreatorUI", src, false)
        end
    end, true, {help = 'Create business menu', validate = true, arguments = {}})
    -- View All Created Items Command
    FWork.RegisterCommand(Config.ViewAllCreatedItemsCommand, 'user', function(xPlayer, args)
        local src = xPlayer.source
        if not HasPermission(src) then
            TriggerClientEvent('esx:showNotification', src, BusinessTranslate("NoPermissionPlain"))
            return
        end

        local result = PugGetBusinessDataForTablet()
        if result and result[1] ~= nil then
            TriggerClientEvent("Pug:client:ViewCreatedItemsMenu", src, result)
        else
            TriggerClientEvent('esx:showNotification', src, BusinessTranslate("NoCreatedItemsFound"))
        end
    end, true, {help = 'View or remove any created item', validate = true, arguments = {}})
end

------------------------------

--// FRAMEWORK STUFF //--
if Framework == "ESX" then
    Config.FrameworkFunctions.CreateCallback('Pug:serverESX:GetItemESXBusinessCreator', function(source, cb, item, amount)
        local retval = false
        local Player = FWork.GetPlayerFromId(source)
        local PlayerItem = Player.getInventoryItem(item)
        local Cost = amount or 1
        if PlayerItem then
            if PlayerItem.count >= Cost then
                retval = true
            end
        end
        cb(retval)
    end)
elseif Framework == "QBCore" then
    local function PugBusinessNormalizeInventoryItem(value)
        value = tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
        return value:lower()
    end

    local function PugBusinessInventoryEntryAmount(item)
        if type(item) ~= "table" then return 0 end
        local amount = item.amount or item.count or item.quantity or item.qty or item.Amount or item.Count
        if amount == nil then return 1 end
        return math.floor(tonumber(amount) or 0)
    end

    local function PugBusinessQbInventoryNameCandidates(itemName)
        local requested = PugBusinessNormalizeInventoryItem(itemName)
        if requested == "" then return {}, nil end
        local sharedItems = FWork and FWork.Shared and FWork.Shared.Items or nil
        if type(sharedItems) ~= "table" then
            return { [requested] = true }, requested
        end

        -- Item identifiers take priority over display labels, regardless of
        -- which same-label items the player happens to carry.
        local exactNames, labelNames = {}, {}
        for key, sharedItem in pairs(sharedItems) do
            if type(sharedItem) == "table" then
                local keyName = PugBusinessNormalizeInventoryItem(key)
                local itemNameValue = PugBusinessNormalizeInventoryItem(sharedItem.name or sharedItem.item or sharedItem.Name or sharedItem.Item or key)
                local labelValue = PugBusinessNormalizeInventoryItem(sharedItem.label or sharedItem.Label)
                if itemNameValue == "" then itemNameValue = keyName end
                if itemNameValue ~= "" then
                    if keyName == requested or itemNameValue == requested then
                        exactNames[itemNameValue] = true
                    end
                    if labelValue == requested then
                        labelNames[itemNameValue] = true
                    end
                end
            end
        end

        local matches = next(exactNames) and exactNames or labelNames
        local resolved = next(matches)
        -- Legacy label-only entries are safe only when there is one identity.
        if resolved and next(matches, resolved) then return {}, nil end
        resolved = resolved or requested
        return { [resolved] = true }, resolved
    end

    function PugBusinessGetQbInventoryItemCount(source, itemName)
        local itemNames = PugBusinessQbInventoryNameCandidates(itemName)
        if next(itemNames) == nil then return 0 end

        local Player = FWork and FWork.Functions and FWork.Functions.GetPlayer(source) or nil
        local items = Player and Player.PlayerData and (Player.PlayerData.items or Player.PlayerData.Items) or nil
        local total = 0
        if type(items) == "table" then
            for _, item in pairs(items) do
                local inventoryName = type(item) == "table" and PugBusinessNormalizeInventoryItem(item.name or item.item or item.Name or item.Item) or ""
                if itemNames[inventoryName] then
                    total = total + PugBusinessInventoryEntryAmount(item)
                end
            end
        end
        return total
    end

    function PugBusinessResolveQbInventoryItemName(source, itemName)
        local _, resolved = PugBusinessQbInventoryNameCandidates(itemName)
        return resolved
    end

    local function PugBusinessRepairQbInventoryAmounts(items)
        if type(items) ~= "table" then return false end

        for _, item in pairs(items) do
            if type(item) == "table" then
                local amount = PugBusinessInventoryEntryAmount(item)
                if amount > 0 then
                    item.amount = amount
                    item.count = nil
                    item.quantity = nil
                    item.qty = nil
                end
            end
        end

        return true
    end

    local function PugBusinessSetQbInventoryItems(source, player, items, inventoryKey)
        if not PugBusinessRepairQbInventoryAmounts(items) then return false end

        if GetResourceState("qb-inventory") == "started" then
            local ok, result = pcall(function()
                return exports["qb-inventory"]:SetInventory(source, items)
            end)
            if ok and result ~= false then
                return true
            end
        end

        if player and player.Functions and type(player.Functions.SetInventory) == "function" then
            player.Functions.SetInventory(items)
            return true
        end

        if player and player.Functions and type(player.Functions.SetPlayerData) == "function" then
            player.Functions.SetPlayerData(inventoryKey or "items", items)
            return true
        end

        if player and player.PlayerData then
            player.PlayerData[inventoryKey or "items"] = items
            return true
        end

        return false
    end

    function PugBusinessRemoveQbInventoryItem(source, itemName, amount)
        amount = math.floor(tonumber(amount) or 1)
        if amount <= 0 then return false end

        local itemNames = PugBusinessQbInventoryNameCandidates(itemName)
        if next(itemNames) == nil then return false end
        if PugBusinessGetQbInventoryItemCount(source, itemName) < amount then return false end

        local Player = FWork and FWork.Functions and FWork.Functions.GetPlayer(source) or nil
        local inventoryKey = Player and Player.PlayerData and (Player.PlayerData.items and "items" or "Items") or "items"
        local items = Player and Player.PlayerData and (Player.PlayerData.items or Player.PlayerData.Items) or nil
        if type(items) ~= "table" then return false end

        local remaining = amount
        for slot, item in pairs(items) do
            if type(item) == "table" then
                local inventoryName = PugBusinessNormalizeInventoryItem(item.name or item.item or item.Name or item.Item)
                if itemNames[inventoryName] then
                    local currentAmount = PugBusinessInventoryEntryAmount(item)
                    if currentAmount > 0 then
                        local removeAmount = math.min(currentAmount, remaining)
                        local newAmount = currentAmount - removeAmount
                        remaining = remaining - removeAmount

                        if newAmount > 0 then
                            item.amount = newAmount
                            item.count = nil
                            item.quantity = nil
                            item.qty = nil
                        else
                            items[slot] = nil
                        end

                        if remaining <= 0 then
                            break
                        end
                    end
                end
            end
        end

        if remaining > 0 then
            return false
        end

        return PugBusinessSetQbInventoryItems(source, Player, items, inventoryKey)
    end

    local function PugBusinessHasQbInventoryItems(source, items, amount)
        if amount == "hidden" then amount = 1 end
        amount = tonumber(amount)

        if type(items) == "table" then
            local hasArrayValue = items[1] ~= nil
            local requiredCount = 0
            local passedCount = 0
            for key, value in pairs(items) do
                requiredCount = requiredCount + 1
                if hasArrayValue then
                    if PugBusinessGetQbInventoryItemCount(source, value) >= (amount or 1) then
                        passedCount = passedCount + 1
                    end
                else
                    if PugBusinessGetQbInventoryItemCount(source, key) >= (tonumber(value) or amount or 1) then
                        passedCount = passedCount + 1
                    end
                end
            end
            return requiredCount > 0 and passedCount == requiredCount
        end

        return PugBusinessGetQbInventoryItemCount(source, items) >= (amount or 1)
    end

    local function GetFirstSlotByItem(items, itemName)
        if not items then return nil end
        local itemNames = PugBusinessQbInventoryNameCandidates(itemName)
        for slot, item in pairs(items) do
            local inventoryName = type(item) == "table" and PugBusinessNormalizeInventoryItem(item.name or item.item or item.Name or item.Item) or ""
            if itemNames[inventoryName] then
                return tonumber(slot)
            end
        end
        return nil
    end
    function GetItemByName(source, item)
        local Player = Config.FrameworkFunctions.GetPlayer(source)
        item = PugBusinessNormalizeInventoryItem(item)
        if not Player or not Player.PlayerData then return nil end
        local items = Player.PlayerData.items or Player.PlayerData.Items
        local slot = GetFirstSlotByItem(items, item)
        return slot and items[slot] or nil
    end
    Config.FrameworkFunctions.CreateCallback('Pug:serverESX:GetItemQBCoreBusinessCreator', function(source, cb, items, amount)
        local src = source
        if Config.InventoryType == "ox_inventory" then
            local ox_inventory = exports.ox_inventory
            if (tonumber(ox_inventory:GetItem(src, items, false, true)) or 0) >= (tonumber(amount) or 1) then
                cb(true)
            else
                cb(false)
            end
        elseif Config.InventoryType == "codem-inventory" then
            if exports['codem-inventory']:GetItemsTotalAmount(src,items) >= amount then
                cb(true)
            else
                cb(false)
            end
        else
            cb(PugBusinessHasQbInventoryItems(src, items, amount))
        end
    end)

    Config.FrameworkFunctions.CreateCallback('Pug:serverCB:GetBusinessItemCount', function(source, cb, item)
        cb(PugBusinessGetQbInventoryItemCount(source, item))
    end)
end

RegisterServerEvent('Pug:Server:BanBusinessPlayer', function(Message)
    local src = source
    -- MySQL.Async.insert('INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)', {
    --     GetPlayerName(src),
    --     GetIdentifiers(src, 'license'),
    --     GetIdentifiers(src, 'discord'),
    --     GetIdentifiers(src, 'ip'),
    --     Message,
    --     2145913200,
    --     'Business'
    -- })
    DropPlayer(src, Message)
end)

local function tableExists(tableName)
    local result = MySQL.query.await('SHOW TABLES LIKE @tableName', {['@tableName'] = tableName})
    return result[1] ~= nil
end

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        CreateThread(function()
            CreateDataBaseIfDoesNotExist()
            PugRestoreBusinessFrameworkJobs()
            local result = MySQL.query.await('SELECT * FROM pug_businesses', {})
            if result[1] ~= nil then
                local inventoriesExists = tableExists('inventories')
                local jaksamStashesExists = tableExists('jaksam_inventory_stashes')
                for k, v in pairs(result) do
                    local ThisJob = result[k]["job"]
                    local success, trashcans = pcall(function()
                        return json.decode(result[k]["trashcans"])
                    end)
                    trashcans = (success and type(trashcans) == "table") and trashcans or {}

                    for u, i in pairs(trashcans) do
                        local TargetName = ThisJob..u.."trashcans"
                        local stashExists = false
                        
                        if Config.InventoryType == "ox_inventory" and Framework == "ESX" or Config.InventoryType == "ox_inventory" and GetResourceState("qbx_core") == 'started' then
                            local stashCheck = MySQL.query.await('SELECT * FROM ox_inventory WHERE name=@name', {['@name'] = TargetName})
                            if stashCheck[1] ~= nil then
                                stashExists = true
                            end
                        elseif Config.InventoryType == "codem-inventory" then
                            local stashCheck = MySQL.query.await('SELECT * FROM codem_new_stash WHERE stashname=@stashname', {['@stashname'] = TargetName})
                            if stashCheck[1] ~= nil then
                                stashExists = true
                            end
                        elseif Config.InventoryType == "qs-inventory" then
                            local stashCheck = MySQL.query.await('SELECT * FROM inventory_stash WHERE stash=@stash', {['@stash'] = TargetName})
                            if stashCheck[1] ~= nil then
                                stashExists = true
                            end
                        elseif Config.InventoryType == "jaksam_inventory" and jaksamStashesExists then
                            local stashCheck = MySQL.query.await('SELECT * FROM jaksam_inventory_stashes WHERE id=@id OR label=@label OR config LIKE @config', {
                                ['@id'] = TargetName,
                                ['@label'] = TargetName,
                                ['@config'] = '%'..TargetName..'%',
                            })
                            if stashCheck[1] ~= nil then
                                stashExists = true
                            end
                        else
                            if inventoriesExists then
                                local stashCheck = MySQL.query.await('SELECT * FROM inventories WHERE identifier=@identifier', {['@identifier'] = TargetName})
                                if stashCheck[1] ~= nil then
                                    stashExists = true
                                end
                            else
                                local stashCheck = MySQL.query.await('SELECT * FROM stashitems WHERE stash=@stash', {['@stash'] = TargetName})
                                if stashCheck[1] ~= nil then
                                    stashExists = true
                                end
                            end
                        end
                        Wait(0)
                        
                        if stashExists then
                            if Config.InventoryType == "ox_inventory" and Framework == "ESX" or Config.InventoryType == "ox_inventory" and GetResourceState("qbx_core") == 'started' then
                                MySQL.query('DELETE FROM ox_inventory WHERE name=@name', {['@name'] = TargetName})
                            elseif Config.InventoryType == "codem-inventory" then
                                MySQL.query('DELETE FROM codem_new_stash WHERE stashname=@stashname', {['@stashname'] = TargetName})
                            elseif Config.InventoryType == "qs-inventory" then
                                MySQL.query('DELETE FROM inventory_stash WHERE stash=@stash', {['@stash'] = TargetName})
                            elseif Config.InventoryType == "jaksam_inventory" and jaksamStashesExists then
                                MySQL.query('DELETE FROM jaksam_inventory_stashes WHERE id=@id OR label=@label OR config LIKE @config', {
                                    ['@id'] = TargetName,
                                    ['@label'] = TargetName,
                                    ['@config'] = '%'..TargetName..'%',
                                })
                            else
                                if inventoriesExists then
                                    MySQL.query('DELETE FROM inventories WHERE identifier=@identifier', {['@identifier'] = TargetName})
                                else
                                    MySQL.query('DELETE FROM stashitems WHERE stash=@stash', {['@stash'] = TargetName})
                                end
                            end
                        end
                    end
                    Wait(0)
                end
            end
        end)
    end
end)

RegisterNetEvent('Pug:Server:SetUpdateMetaDataBusiness', function(meta, data)
    local src = source
    meta = tostring(meta or "")
    data = tonumber(data) or 0

    if Framework == "ESX" then
        if meta == 'hunger' or meta == 'food' or meta == 'thirst' or meta == 'water' then
            local statusName = (meta == 'hunger' or meta == 'food') and 'hunger' or 'thirst'
            if data > 100 then
                data = 100
            elseif data < 0 then
                data = 0
            end
            TriggerClientEvent('esx_status:set', src, statusName, data * 10000)
        end
        return
    end

    if Framework ~= "QBCore" or not FWork or not FWork.Functions or not FWork.Functions.GetPlayer then return end

    local Player = FWork.Functions.GetPlayer(src)
    if not Player then return end
    if meta == 'hunger' or meta == 'thirst' then
        if data > 100 then
            data = 100
        elseif data < 0 then
            data = 0
        end
    end
    Player.Functions.SetMetaData(meta, data)
    TriggerClientEvent('hud:client:UpdateNeeds', src, Player.PlayerData.metadata['hunger'], Player.PlayerData.metadata['thirst'])
end)
------------------------------

---------- [OX_INVENTORY SHOP SUPPORT] ----------
local BUSINESS_SUPPLIES_OPEN_DIST = 3.0 -- tighten if you want

local function BuildShopFromSuppliesData(label, suppliesData)
    local items = {}
    local finalSlot = 0

    if type(suppliesData) ~= "table" then
        return { label = label, slots = 0, items = {} }
    end

    -- New compact format: array of {item, amount, price}
    if suppliesData[1] ~= nil and type(suppliesData[1]) == "table" then
        for idx, entry in ipairs(suppliesData) do
            local name = entry.item or entry.name or entry.Item or entry.Name
            local price = tonumber(entry.price or entry.Price)
            local amount = tonumber(entry.amount or entry.Amount)

            if type(name) == "string" and name ~= "" and price and amount then
                items[idx] = {
                    name = name,
                    price = price,
                    amount = amount,
                    info = {},
                    type = "item",
                    slot = idx
                }
                finalSlot = idx
            end
        end

        return {
            label = label,
            slots = finalSlot,
            items = items
        }
    end

    -- Legacy format: Supplies1/SuppliesAmount1/SuppliesPrice1
    for k, v in pairs(suppliesData) do
        if type(k) == "string" then
            local supplyNum = k:match("^Supplies(%d+)$")
            if supplyNum then
                local slot = tonumber(supplyNum)
                local name = v
                local price = tonumber(suppliesData["SuppliesPrice" .. supplyNum])
                local amount = tonumber(suppliesData["SuppliesAmount" .. supplyNum])

                if slot and type(name) == "string" and name ~= "" and price and amount then
                    items[slot] = {
                        name = name,
                        price = price,
                        amount = amount,
                        info = {},
                        type = "item",
                        slot = slot
                    }
                    if slot > finalSlot then finalSlot = slot end
                end
            end
        end
    end

    return {
        label = label,
        slots = finalSlot,
        items = items
    }
end

local function ShopsEqual(clientShop, serverShop)
    if type(clientShop) ~= "table" or type(serverShop) ~= "table" then return false end
    if tostring(clientShop.label or "") ~= tostring(serverShop.label or "") then return false end

    local cItems = clientShop.items
    local sItems = serverShop.items
    if type(cItems) ~= "table" or type(sItems) ~= "table" then return false end

    -- compare by slot
    for slot, s in pairs(sItems) do
        local c = cItems[slot]
        if type(c) ~= "table" then return false end
        if tostring(c.name or "") ~= tostring(s.name or "") then return false end
        if tonumber(c.price or -1) ~= tonumber(s.price or -2) then return false end
        if tonumber(c.amount or -1) ~= tonumber(s.amount or -2) then return false end
    end

    -- ensure client didn't add extra slots/items
    for slot, _ in pairs(cItems) do
        if sItems[slot] == nil then return false end
    end

    return true
end

local function FindNearestSuppliesStation(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    local pcoords = GetEntityCoords(ped)

    -- You can optimize this to a WHERE job=? if you pass business from client.
    local rows = MySQL.query.await('SELECT job, supplies FROM pug_businesses', {})
    if not rows or not rows[1] then return nil end

    local best = nil
    local bestDist = 999999.0

    for _, r in pairs(rows) do
        if r.supplies and r.supplies ~= "" then
            local ok, decoded = pcall(json.decode, r.supplies)
            if ok and type(decoded) == "table" then
                for _, station in pairs(decoded) do
                    if type(station) == "table" and station.Target then
                        local t = station.Target
                        if t.x and t.y and t.z then
                            local dist = #(pcoords - vector3(t.x, t.y, t.z))
                            if dist < bestDist then
                                bestDist = dist
                                best = {
                                    job = r.job,
                                    station = station,
                                    dist = dist
                                }
                            end
                        end
                    end
                end
            end
        end
    end

    if best and best.dist <= BUSINESS_SUPPLIES_OPEN_DIST then
        return best
    end

    return nil
end


---------- [OX_INVENTORY SHOP SUPPORT] ----------
local ShopsCreated = {}
RegisterNetEvent("Pug:server:BusinessOxShopOpen", function(Shop, SentToken)
    local src = source

    if tokens[src] ~= SentToken then
        print("^1[CHEATER DETECTED] ^2 PLAYER WITH ID: "..src.." IS USING A LUA INJECTION MENU, THEY WERE KICKED FROM THE SERVER WITH A TROLL MESSAGE")
        DropPlayer(src, "Oops that was not meant to happen...")
        return
    end

    -- Find nearest supplies station and rebuild shop from DB (server-trust)
    local nearest = FindNearestSuppliesStation(src)
    if not nearest then
        BanBusinessPlayer(src)
        return
    end

    local expectedLabel = tostring((Shop and Shop.label) or nearest.job)
    local expectedShop = BuildShopFromSuppliesData(expectedLabel, nearest.station.SuppliesData)

    -- If client sent something, it MUST match exactly
    if Shop ~= nil and not ShopsEqual(Shop, expectedShop) then
        BanBusinessPlayer(src)
        return
    end

    if Config.InventoryType == "codem-inventory" then
        TriggerEvent("codem-inventory:openshop", expectedShop.label)

    elseif Config.InventoryType == "ox_inventory" then
        ShopsCreated[expectedShop.label] = true
        exports.ox_inventory:RegisterShop(expectedShop.label, {
            name = expectedShop.label,
            inventory = expectedShop.items
        })
    end

    local newToken = GenerateNewToken(src)
    tokens[src] = newToken
    TriggerClientEvent("Pug:client:UpdateBusinessToken", src, newToken)
end)
RegisterNetEvent('Pug:Server:OpenShop', function(TargetName, FinalItemsShopOpening, SentToken)
    local src = source

    if tokens[src] ~= SentToken then
        print("^1[CHEATER DETECTED] ^2 PLAYER WITH ID: "..src.." IS USING A LUA INJECTION MENU, THEY WERE KICKED FROM THE SERVER WITH A TROLL MESSAGE")
        DropPlayer(src, "Oops that was not meant to happen...")
        return
    end

    -- Find nearest supplies station and rebuild shop from DB (server-trust)
    local nearest = FindNearestSuppliesStation(src)
    if not nearest then
        BanBusinessPlayer(src)
        return
    end

    local expectedLabel = tostring(TargetName or nearest.job)
    local expectedShop = BuildShopFromSuppliesData(expectedLabel, nearest.station.SuppliesData)

    -- If client sent something, it MUST match exactly
    if FinalItemsShopOpening ~= nil and not ShopsEqual({
        label = expectedLabel,
        items = FinalItemsShopOpening.items or FinalItemsShopOpening
    }, expectedShop) then
        BanBusinessPlayer(src)
        return
    end

    local playerPed = GetPlayerPed(src)
    local playerCoords = GetEntityCoords(playerPed)

    -- Create/open shop using ONLY server-built items/prices
    exports[Config.InventoryType]:CreateShop({
        name = expectedLabel,
        label = expectedLabel,
        slots = expectedShop.slots,
        coords = playerCoords,
        items = expectedShop.items,
    })
    exports[Config.InventoryType]:OpenShop(src, expectedLabel)
    local newToken = GenerateNewToken(src)
    tokens[src] = newToken
    TriggerClientEvent("Pug:client:UpdateBusinessToken", src, newToken)
end)

------------------------------

------------------------------

---------- [OX_INVENTORY STASH SUPPORT] ----------
local StashCreated = {}
RegisterNetEvent("Pug:server:BusinessOxStashOpen", function(StashName, Slots, Space)
    if not StashCreated[StashName] then
        StashCreated[StashName] = true
        exports.ox_inventory:RegisterStash(
            StashName, 
            StashName, 
            Slots, 
            Space
        )
    end
end)
------------------------------

---------- [OX_INVENTORY TRASH CAN SUPPORT] ----------
RegisterNetEvent("Pug:server:BusinessOxTrashCanOpen", function(StashName, Slots, Space)
    local src = source
    local mystash = exports.ox_inventory:CreateTemporaryStash({
        label = StashName,
        slots = tonumber(Slots),
        maxWeight = tonumber(Space),
    })
    TriggerClientEvent('ox_inventory:openInventory', src, 'stash', mystash)
end)
------------------------------

-- QBCORE 2024 UPDATE INVENTORY COMPATIBILITY
RegisterNetEvent('Pug:Server:OpenStash', function(TargetName, MaxWeight, Slots)
    local src = source
    local success = pcall(function()
        if Config.InventoryType == "tgiann-inventory" then
            exports["tgiann-inventory"]:OpenInventory(src, "stash", TargetName, {
                maxWeight = MaxWeight,
                slots = Slots,
            })
        else
            exports[Config.InventoryType]:OpenInventory(src, TargetName, {
                maxweight = MaxWeight,
                slots = Slots,
            })
        end
    end)

    if not success then
        -- print("^1[Pug:Server:OpenStashChopping] ^2FAILED TO CALL EXPORT: exports[" .. tostring(Config.InventoryType).."]:OpenInventory(), MAKE SURE TO CHANGE Config.UsingNewQBCore TO FALSE AND THEN IT WILL FIX THIS ERROR")
    end
end)

Config.FrameworkFunctions.CreateCallback('Pug:server:RetrieveTokenBusiness', function(source, cb)
    if tokens[source] then
        cb(tokens[source])
        return
    end

    local function GenerateToken()
        local token = ''
        for i = 1, 32 do
            local char = math.random(1, 36)
            if char <= 26 then
                token = token .. string.char(64 + char)
            else
                token = token .. string.char(48 + (char - 27))
            end
        end
        return token
    end

    tokens[source] = GenerateToken()

    cb(tokens[source])
end)

-- AUTO SQL
local PUG_BUSINESSCREATOR_DB_INIT = {
    running = false,
    done = false,
}

function CreateDataBaseIfDoesNotExist()
    if PUG_BUSINESSCREATOR_DB_INIT.done then
        return
    end

    if PUG_BUSINESSCREATOR_DB_INIT.running then
        while PUG_BUSINESSCREATOR_DB_INIT.running do
            Wait(50)
        end

        if PUG_BUSINESSCREATOR_DB_INIT.done then
            return
        end
    end

    PUG_BUSINESSCREATOR_DB_INIT.running = true

    local ok, err = pcall(function()
        while GetResourceState("es_extended") ~= 'started'
            and GetResourceState("qb-core") ~= 'started'
            and GetResourceState("qbx_core") ~= 'started' do
            Wait(1000)
        end

        local businessTable = 'pug_businesses'
        local tableExists = pcall(MySQL.scalar.await, ('SELECT 1 FROM `%s` LIMIT 1'):format(businessTable))

        if not tableExists then
            MySQL.query.await([[
                CREATE TABLE IF NOT EXISTS `pug_businesses` (
                    `id` int(11) NOT NULL AUTO_INCREMENT,
                    `job` varchar(50) DEFAULT NULL,
                    `registers` text DEFAULT NULL,
                    `cookstations` MEDIUMTEXT DEFAULT NULL,
                    `trays` text DEFAULT NULL,
                    `storage` text DEFAULT NULL,
                    `supplies` text DEFAULT NULL,
                    `seats` MEDIUMTEXT DEFAULT NULL,
                    `trashcans` text DEFAULT NULL,
                    `blip` text DEFAULT NULL,
                    `duty` text DEFAULT NULL,
                    `bossmenu` text DEFAULT NULL,
                    `locker` text DEFAULT NULL,
                    `animations` text DEFAULT NULL,
                    `props` MEDIUMTEXT DEFAULT NULL,
                    `peds` text DEFAULT NULL,
                    `zone` text DEFAULT NULL,
                    `whiteboard` text DEFAULT NULL,
                    `garage` text DEFAULT NULL,
                    `items` text DEFAULT NULL,
                    `createditems` text DEFAULT NULL,
                    `creator` text DEFAULT NULL,
                    `clothing` text DEFAULT '[]',
                    `stocking` MEDIUMTEXT DEFAULT '[]',
                    `orders` MEDIUMTEXT DEFAULT '[]',
                    `npcorders` MEDIUMTEXT DEFAULT '[]',
                    `customerorders` MEDIUMTEXT DEFAULT '[]',
                    `elevator` text DEFAULT '[]',
                    `application` text DEFAULT '[]',
                    `buybusiness` text DEFAULT '[]',
                    `menuimage` text DEFAULT '[]',
                    `advertiseboard` text DEFAULT '[]',
                    PRIMARY KEY (`id`)
                ) ENGINE=InnoDB AUTO_INCREMENT=1 DEFAULT CHARSET=utf8mb4;
            ]])
            return
        end

        local result = MySQL.query.await(('SHOW COLUMNS FROM `%s`'):format(businessTable))
        if not result then
            return
        end

        local columnsToAdd = {
            clothing = "TEXT DEFAULT '[]'",
            stocking = "MEDIUMTEXT DEFAULT '[]'",
            orders = "MEDIUMTEXT DEFAULT '[]'",
            npcorders = "MEDIUMTEXT DEFAULT '[]'",
            customerorders = "MEDIUMTEXT DEFAULT '[]'",
            elevator = "TEXT DEFAULT '[]'",
            application = "TEXT DEFAULT '[]'",
            buybusiness = "TEXT DEFAULT '[]'",
            menuimage = "TEXT DEFAULT '[]'",
            advertiseboard = "TEXT DEFAULT '[]'"
        }

        local columnsToCheckType = {
            cookstations = true,
            seats = true,
            props = true,
            stocking = true,
            orders = true,
            npcorders = true,
            customerorders = true
        }

        local existingColumns = {}
        for i = 1, #result do
            local col = result[i]
            existingColumns[tostring(col.Field):lower()] = tostring(col.Type):upper()
        end

        for column, definition in pairs(columnsToAdd) do
            if not existingColumns[tostring(column):lower()] then
                MySQL.query.await(('ALTER TABLE `%s` ADD COLUMN `%s` %s'):format(businessTable, column, definition))
            end
        end

        for column in pairs(columnsToCheckType) do
            local colType = existingColumns[tostring(column):lower()]
            if colType and colType ~= "MEDIUMTEXT" then
                MySQL.query.await(('ALTER TABLE `%s` MODIFY COLUMN `%s` MEDIUMTEXT'):format(businessTable, column))
            end
        end
    end)

    if not ok then
        print(('[pug-businesscreator] Database init failed: %s'):format(tostring(err)))
    else
        PUG_BUSINESSCREATOR_DB_INIT.done = true
    end

    PUG_BUSINESSCREATOR_DB_INIT.running = false
end
