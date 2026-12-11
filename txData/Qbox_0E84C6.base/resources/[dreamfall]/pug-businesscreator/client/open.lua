local resource = GetCurrentResourceName()
local version = GetResourceMetadata(resource, 'version', 0)
print("Pug Business Creator "..tostring(version))


---------- [Functions] ----------
-- Change this to your notification script if needed
function BusinessNotify(msg, type, length)
	if _G.type(BusinessTranslateMessage) == "function" then
		msg = BusinessTranslateMessage(msg)
	end
	if Framework == "ESX" then
		FWork.ShowNotification(tostring(msg))
	elseif Framework == "QBCore" then
    	FWork.Functions.Notify(tostring(msg), type, length)
	end
end
local TempFwork
local LastTempFworkCheck = 0

RegisterNetEvent("Pug:client:RefreshTempFworkCache", function()
	TempFwork = nil
	LastTempFworkCheck = 0
end)

local function GetTempFworkForCreatedItems()
	if TempFwork and (GetGameTimer() - LastTempFworkCheck) < 10000 then
		return TempFwork
	end

	local CallbackFinished = false
	Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:GetTempFwork", function(FWork2)
		TempFwork = FWork2
		LastTempFworkCheck = GetGameTimer()
		CallbackFinished = true
	end)

	while not CallbackFinished do Wait(1) end
	return TempFwork
end

local OXItems, OXCache = nil, {}
local OXCacheMissTTL = 15000 -- re-check missing items after 15s

local function _pug_norm_item_key(key)
	if key == nil then return "" end
	if type(key) ~= "string" then key = tostring(key) end
	key = tostring(key):lower()
	return key
end

local function PugRefreshOxItems(clearCache)
	if Config.InventoryType ~= "ox_inventory" then return end
	if GetResourceState("ox_inventory") ~= "started" then return end

	local ok, items = pcall(function()
		return exports.ox_inventory:Items()
	end)

	if ok and type(items) == "table" then
		OXItems = items
		if clearCache then
			OXCache = {}
		end
	end
end

RegisterNetEvent("Pug:client:RefreshOxItemsCache", function(itemName)
	if Config.InventoryType ~= "ox_inventory" then return end
	PugRefreshOxItems(false)

	if type(itemName) == "string" and itemName ~= "" then
		OXCache[_pug_norm_item_key(itemName)] = nil
	else
		OXCache = {}
	end
end)

local function GetOxItemAndLable(key)
	key = _pug_norm_item_key(key)
	if key == "" then
		return "", ""
	end

	local cached = OXCache[key]
	if cached then
		if not cached.missing then
			return cached.image, cached.label
		end

		if cached.t and (GetGameTimer() - cached.t) < OXCacheMissTTL then
			return cached.image, cached.label
		end

		OXCache[key] = nil
	end

	if not OXItems then
		PugRefreshOxItems(false)
	end

	local data = OXItems and OXItems[key]
	if not data then
		-- One more refresh in case ox_inventory items were updated after our first cache load.
		PugRefreshOxItems(false)
		data = OXItems and OXItems[key]
	end

	if not data then
		local img, lbl = (key .. ".png"), key
		OXCache[key] = { image = img, label = lbl, missing = true, t = GetGameTimer() }
		return img, lbl
	end

	local img = (data.client and data.client.image) and tostring(data.client.image):gsub("^nui://ox_inventory/web/images/", "") or (key .. ".png")
	local lbl = data.label or key
	OXCache[key] = { image = img, label = lbl, missing = false }
	return img, lbl
end
function GetItemsInformation(I, Bool)
	I = tostring(I or "")
	if Config.InventoryType == "ox_inventory" then
		local image, label = GetOxItemAndLable(I)
		if Bool then return image, label end
		return label or I
	elseif Config.InventoryType == "tgiann-inventory" then
		local data = exports["tgiann-inventory"]:Items(I)
		data = type(data) == "table" and data or {}
		local image = data.image or (I .. ".png")
		local label = data.label or I
		if Bool then return image, label end
		return label
	elseif Framework == "QBCore" then
		TempFwork = GetTempFworkForCreatedItems()
		local sharedItems = TempFwork and TempFwork.Shared and TempFwork.Shared.Items or {}
		if sharedItems[I] then
			local image = sharedItems[I].image or I
			local label = sharedItems[I].label or I
			if Bool then return image, label end
			return label
		end
		if Bool then return I, I end
		return I
	elseif Config.InventoryType == "qs-inventory" then
		for item, data in pairs(exports['qs-inventory']:GetItemList()) do
			if tostring(item) == tostring(I) then
				local image = (data.image and tostring(data.image)) or (tostring(I) .. ".png")
				local label = (data.label and tostring(data.label)) or tostring(I)
				if Bool then return image, label end
				return label
			end
		end
		if Bool then return I, I end
		return I
	else
		if Bool then return I, I end
		return I
	end
end


-- Returns a usable image src for menus (supports full URLs + inventory file images).
function PugResolveItemImageSrc(image)
	image = tostring(image or "")
	if image == "" or image == " " then
		return nil
	end

	if string.match(image, "^https?://") then
		return image
	end

	if string.match(image, "^nui://") then
		local res, rest = string.match(image, "^nui://([^/]+)/(.+)$")
		if res and rest then
			return ("https://cfx-nui-%s/%s"):format(res, rest)
		end
		return image
	end

	local img = image
	if not string.match(img, "%.[%w]+$") then
		img = img .. ".png"
	end

	if Config.InventoryType == "ox_inventory" then
		return "https://cfx-nui-ox_inventory/web/images/" .. img
	elseif Config.InventoryType == "codem-inventory" then
		return "https://cfx-nui-codem-inventory/html/itemimages/" .. img
	elseif Config.InventoryType == "jaksam_inventory" then
		return "https://cfx-nui-" .. Config.InventoryType .. "/_images/" .. img
	elseif Config.InventoryType == "ak47_qb_inventory" or Config.InventoryType == "ak47_inventory" then
		return "https://cfx-nui-" .. Config.InventoryType .. "/web/build/images/" .. img
	else
		return "https://cfx-nui-" .. Config.InventoryType .. "/html/images/" .. img
	end
end

function PugGetItemImageSrc(itemName)
	local image = GetItemsInformation(itemName, true)
	return PugResolveItemImageSrc(image)
end

function PugAddTargetZone(name, data)
    if not name then return end
    data = data or {}

    local shape = data.shape or (Config.Target == "ox_target" and "sphere" or "box")
    local coords = data.coords
    local explicitSize = data.size or (data.length and data.width and vec3(data.length, data.width, (data.height or 2.0))) or nil
    local size = explicitSize or vec3(2.0, 2.0, 2.0)
    local rotation = data.rotation or data.heading or 0.0
    local distance = data.distance or 2.0
    local defaultRadius = tonumber(Config and Config.DefaultTargetRadius) or 0.55
    local options = data.options or data
    local radius = tonumber(data.radius) or tonumber(data.sphereRadius)
    if not radius and explicitSize then
        radius = math.max(0.25, math.min(tonumber(explicitSize.x) or defaultRadius, tonumber(explicitSize.y) or defaultRadius) * 0.5)
    end
    radius = radius or defaultRadius

    if Config.Target == "ox_target" then
        for _, option in ipairs(options) do
            option.args = option.args or {}
            option.args.zone = name
        end

        local zoneId = exports.ox_target:addSphereZone({
            name = name,
            coords = coords,
            radius = radius,
            debug = data.debug or false,
            options = options
        })
        return zoneId
    else
        if shape == "sphere" then
            size = data.size or vec3(radius * 2.0, radius * 2.0, data.height or 1.0)
        end

        for _, option in ipairs(options) do
            option.action = function()
                local args = option.args or {}
                args.zone = name
                TriggerEvent(option.event, args)
            end
        end

        exports[Config.Target]:AddBoxZone(
            name,
            coords,
            size.x,
            size.y,
            {
                name = name,
                heading = rotation,
                minZ = data.minZ,
                maxZ = data.maxZ,
                debugPoly = data.debug or false
            },
            {
                options = options,
                distance = distance
            }
        )
        return name
    end
end

function PugRemoveTargetZone(name)
    if not name then return end

    if Config.Target == "ox_target" then
        exports.ox_target:removeZone(name)
    else
        exports[Config.Target]:RemoveZone(name)
    end
end



function HasItem(items, amount)
	local Player = nil
	if Framework == "QBCore" then
		local DoesHasItem = "nothing"
		Config.FrameworkFunctions.TriggerCallback("Pug:serverESX:GetItemQBCoreBusinessCreator", function(HasItem)
			if HasItem then
				DoesHasItem = true
			else
				DoesHasItem = false
			end
		end, items, amount)
		while DoesHasItem == "nothing" do Wait(1) end
		return DoesHasItem
	else
		local DoesHasItem = "nothing"
		Config.FrameworkFunctions.TriggerCallback("Pug:serverESX:GetItemESXBusinessCreator", function(HasItem)
			if HasItem then
				DoesHasItem = true
			else
				DoesHasItem = false
			end
		end, items, amount)
		while DoesHasItem == "nothing" do Wait(1) end
		return DoesHasItem
	end
end

function PugProgressBar(id, label, duration, data, onFinish, onCancel)
    local progressLabel = label or "Progress"
    local progressDuration = duration or 5000

    -- Set default fallbacks if `data` is nil or missing fields
    local disables = data and data.disables or {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }

    local anim = data and data.anim or {}
    local prop = data and data.prop or {}
    local propTwo = data and data.propTwo or {}
    local canCancel = data and data.disables.canCancel or false
    local useWhileDead = data and data.disables.useWhileDead or false

    if GetResourceState("17mov_Hud") == 'started' then
        local action = {
            duration = progressDuration,
            label = progressLabel,
            useWhileDead = false,
            canCancel = canCancel,
            controlDisables = disables,
            animation = anim,
            prop = prop,
            propTwo = propTwo,
        }

        exports["17mov_Hud"]:StartProgress(action, function()
            -- onStart
        end, function()
            -- onTick
        end, function(wasCanceled)
            ClearPedTasksImmediately(PlayerPedId())
            if wasCanceled then
                if onCancel then onCancel() end
            else
                if onFinish then onFinish() end
            end
        end)

    elseif GetResourceState("ox_lib") == 'started' then
        if lib.progressBar({
            duration = progressDuration,
            label = progressLabel,
            useWhileDead = false,
            canCancel = canCancel,
            disable = disables,
            anim = anim,
            prop = prop,
        }) then
            -- ClearPedTasksImmediately(PlayerPedId())
            if onFinish then onFinish() end
        else
            -- ClearPedTasksImmediately(PlayerPedId())
            if onCancel then onCancel() end
        end

    elseif Framework == "QBCore" then
        FWork.Functions.Progressbar(id, progressLabel, progressDuration, false, true, disables, anim, prop, propTwo, function()
            -- ClearPedTasksImmediately(PlayerPedId())
            if onFinish then onFinish() end
        end, function()
            -- ClearPedTasksImmediately(PlayerPedId())
            if onCancel then onCancel() end
        end)
    end
end

local PugStartMysteryBoxFloorAnimation

local function PugPlayItemConsumerAnimation(ItemInfo)
	ItemInfo = type(ItemInfo) == "table" and ItemInfo or {}
	local animationKey = tostring(ItemInfo.Animation or "")
	if (animationKey == "" or animationKey == "none") and tostring(ItemInfo.Type or ""):lower() == "mysterybox" then
		animationKey = "mystery_box_open"
	end

	local selected = Config.ItemconsumerAnimation and Config.ItemconsumerAnimation[animationKey]
	if not selected then
		return nil, nil, 0, false
	end

	if selected.AnimationOptions and selected.AnimationOptions.Sequence == "mystery_box_floor" and PugStartMysteryBoxFloorAnimation then
		local AnimDict, AnimAction, duration = PugStartMysteryBoxFloorAnimation(ItemInfo, nil, animationKey)
		return AnimDict, AnimAction, duration, true
	end

	local AnimDict = selected.AnimDict
	local AnimAction = selected.AnimAction
	loadAnimDict(AnimDict)
	PlayAnimation(AnimDict, AnimAction, nil, animationKey)

	local duration = selected.AnimationOptions and tonumber(selected.AnimationOptions.EmoteDuration) or 0
	return AnimDict, AnimAction, math.floor(duration or 0), false
end

local MysteryBoxOpenProps = {}
local MysteryBoxOpenToken = 0

local function PugDeleteMysteryBoxProp(ent)
	if ent and DoesEntityExist(ent) then
		SetEntityAsMissionEntity(ent, true, true)
		DeleteObject(ent)
		DeleteEntity(ent)
	end
end

local function PugClearMysteryBoxOpenProps()
	MysteryBoxOpenToken = MysteryBoxOpenToken + 1
	for _, ent in ipairs(MysteryBoxOpenProps) do
		PugDeleteMysteryBoxProp(ent)
	end
	MysteryBoxOpenProps = {}
end

local function PugSpawnMysteryBoxFloorProp(modelName, coords, heading)
	local modelHash = GetHashKey(tostring(modelName or ""))
	if modelHash == 0 then return nil end

	LoadModel(modelHash)
	if not HasModelLoaded(modelHash) then return nil end

	local ent = CreateObject(modelHash, coords.x, coords.y, coords.z, true, true, false)
	if not ent or ent == 0 then return nil end

	SetEntityHeading(ent, heading)
	PlaceObjectOnGroundProperly(ent)
	FreezeEntityPosition(ent, true)
	SetEntityCollision(ent, true, true)
	SetModelAsNoLongerNeeded(modelHash)
	MysteryBoxOpenProps[#MysteryBoxOpenProps + 1] = ent

	return ent
end

PugStartMysteryBoxFloorAnimation = function(ItemInfo, duration, animationKey)
	animationKey = tostring(animationKey or "mystery_box_open")
	local animation = Config.ItemconsumerAnimation and Config.ItemconsumerAnimation[animationKey] or {}
	local options = animation.AnimationOptions or {}
	local animDict = animation.AnimDict or "amb@medic@standing@tendtodead@idle_a"
	local animAction = animation.AnimAction or "idle_a"
	local closedProp = options.ClosedProp or options.Prop or "prop_food_cb_bag_01"
	local openProp = options.OpenProp or "prop_food_bs_bag_03"
	local floorDistance = tonumber(options.FloorDistance) or 0.58
	local putDownDuration = math.max(250, math.floor(tonumber(options.PutDownDuration) or 900))
	local medicDuration = math.max(250, math.floor(tonumber(options.MedicDuration) or 1000))
	local openHoldDuration = math.max(0, math.floor(tonumber(options.OpenHoldDuration) or 1000))
	local totalDuration = math.max(putDownDuration + medicDuration + openHoldDuration, math.floor(tonumber(duration) or tonumber(options.EmoteDuration) or 2650))

	PugClearMysteryBoxOpenProps()
	local token = MysteryBoxOpenToken

	CreateThread(function()
		local ped = PlayerPedId()
		local heading = GetEntityHeading(ped)
		local floorCoords = GetOffsetFromEntityInWorldCoords(ped, 0.0, floorDistance, 0.0)
		local closedEnt = nil

		ClearPedTasksImmediately(ped)
		DestroyAllProps()

		loadAnimDict("pickup_object")
		TaskPlayAnim(ped, "pickup_object", "pickup_low", 8.0, -8.0, putDownDuration, 0, 0.0, false, false, false)
		Wait(math.floor(putDownDuration * 0.45))
		if token ~= MysteryBoxOpenToken then return end

		closedEnt = PugSpawnMysteryBoxFloorProp(closedProp, floorCoords, heading)
		Wait(math.floor(putDownDuration * 0.55))
		if token ~= MysteryBoxOpenToken then return end

		loadAnimDict(animDict)
		TaskPlayAnim(ped, animDict, animAction, 8.0, -8.0, medicDuration, 1, 0.0, false, false, false)
		Wait(medicDuration)
		if token ~= MysteryBoxOpenToken then return end

		PugDeleteMysteryBoxProp(closedEnt)
		for i = #MysteryBoxOpenProps, 1, -1 do
			if MysteryBoxOpenProps[i] == closedEnt then
				table.remove(MysteryBoxOpenProps, i)
				break
			end
		end
		PugSpawnMysteryBoxFloorProp(openProp, floorCoords, heading)
		ClearPedTasks(ped)

		if openHoldDuration > 0 then
			Wait(openHoldDuration)
			if token ~= MysteryBoxOpenToken then return end
		end
		PugClearMysteryBoxOpenProps()
	end)

	return animDict, animAction, totalDuration
end

RegisterNetEvent('Pug:client:PlayMysteryBoxOpenAnimation', function(ItemInfo, duration)
	ItemInfo = type(ItemInfo) == "table" and ItemInfo or {}
	ItemInfo.Type = ItemInfo.Type or "mysterybox"
	PugStartMysteryBoxFloorAnimation(ItemInfo, duration, "mystery_box_open")
end)

local function PugGetQBCoreMetadataValue(meta)
	if Framework ~= "QBCore" or not FWork or not FWork.Functions or not FWork.Functions.GetPlayerData then
		return 0
	end

	local PlayerData = FWork.Functions.GetPlayerData()
	local metadata = PlayerData and PlayerData.metadata or {}
	return tonumber(metadata[meta]) or 0
end

local function PugClampConsumableNeed(value)
	value = tonumber(value) or 0
	if value > 100 then return 100 end
	if value < 0 then return 0 end
	return value
end

local function PugAddConsumableNeed(meta, increase)
	increase = tonumber(increase) or 0
	if increase <= 0 then return end

	if Framework == "QBCore" then
		local current = PugGetQBCoreMetadataValue(meta)
		TriggerServerEvent("Pug:Server:SetUpdateMetaDataBusiness", meta, PugClampConsumableNeed(current + increase))
	elseif Framework == "ESX" then
		local statusName = meta == "hunger" and "hunger" or "thirst"
		local statusIncrease = math.floor(increase * 10000)
		if statusIncrease > 0 then
			TriggerEvent("esx_status:add", statusName, statusIncrease)
		end
	end
end

local function PugFinishItemConsume(ItemInfo, AnimDict, AnimAction)
	if AnimDict and AnimAction then
		StopAnimTask(PlayerPedId(), AnimDict, AnimAction, 1.0)
	end

	-- Update player metadata for each type based on the item properties
	if ItemInfo.Increase then
		PugAddConsumableNeed("hunger", ItemInfo.Increase)
	end
	if ItemInfo.IncreaseWater then
		PugAddConsumableNeed("thirst", ItemInfo.IncreaseWater)
	end
	if ItemInfo.IncreaseStress then
		TriggerServerEvent('hud:server:RelieveStress', ItemInfo.IncreaseStress)
	end
	if ItemInfo.IncreaseHealth then
		SetEntityHealth(GetEntityHealth(PlayerPedId()) + tonumber(ItemInfo.IncreaseHealth))
	end
	if ItemInfo.IncreaseArmor then
		if GetResourceState("pug-ambulancejob") == "started" then
			exports["pug-ambulancejob"]:GivePlayerArmorPlate(tonumber(ItemInfo.IncreaseArmor))
		else
			SetPedArmour(PlayerPedId(), GetPedArmour(PlayerPedId()) + tonumber(ItemInfo.IncreaseArmor))
			if Framework == "QBCore" then
				TriggerServerEvent("Pug:Server:SetUpdateMetaDataBusiness", "armor", PugGetQBCoreMetadataValue("armor") + tonumber(ItemInfo.IncreaseArmor))
			end
		end
	end

	ReloadSkin()
end

RegisterNetEvent('Pug:client:ConsumeItem', function(ItemInfo)
	local BarText = "Using "
	local AnimDict, AnimAction, sequenceDuration, sequenceHandled = PugPlayItemConsumerAnimation(ItemInfo)

	BusinessToggleItem(false, ItemInfo.Item, 1)

	if sequenceHandled then
		CreateThread(function()
			Wait(math.max(0, math.floor(tonumber(sequenceDuration) or 0)))
			PugFinishItemConsume(ItemInfo, AnimDict, AnimAction)
		end)
		return
	end

	PugProgressBar("consume_item", BarText..ItemInfo.Label.."..", 5000, {
		disables = {},
		anim = {}
	}, function()
		PugFinishItemConsume(ItemInfo, AnimDict, AnimAction)
	end)
end)




---------- [ESX SOCIETY COMPATIBILITY] ----------
RegisterNetEvent("Pug:esx_society:depositMoney", function(BillerJob, BusinessCommission)
	TriggerServerEvent('esx_society:depositMoney', BillerJob, BusinessCommission)
end)
--------------------------------------------------
