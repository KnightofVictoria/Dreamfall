---------- [Events] ----------
local PugBusinessPendingRegisterSales = {}

local function PugRegisterTrim(value)
    if type(value) ~= "string" then return "" end
    return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function PugRegisterNormalize(value)
    return PugRegisterTrim(tostring(value or "")):lower()
end

local function PugRegisterSafeTableName(value, fallback)
    local cleaned = tostring(value or fallback or ""):gsub("[^%w_]", "")
    if cleaned == "" then cleaned = fallback end
    return cleaned
end

local function PugRegisterUseOxItemMetadata()
    local tablet = Config.BusinessTablet or {}
    return GetResourceState("ox_inventory") == "started"
        and (Config.InventoryType == "ox_inventory" or Config.PullItemsFromOXInventory == true or tablet.PullItemsFromOXInventory == true)
end

local PugRegisterOxDataItemsFile = nil

local function PugRegisterLuaPatternEscape(value)
    return tostring(value or ""):gsub("([^%w])", "%%%1")
end

local function PugRegisterOxDataItemInfo(itemName, fallback)
    itemName = PugRegisterNormalize(itemName)
    if itemName == "" then return nil end

    if PugRegisterOxDataItemsFile == nil then
        PugRegisterOxDataItemsFile = LoadResourceFile("ox_inventory", "data/items.lua") or false
    end
    if not PugRegisterOxDataItemsFile then return nil end

    local escapedName = PugRegisterLuaPatternEscape(itemName)
    local block = PugRegisterOxDataItemsFile:match("%[%s*[\"']" .. escapedName .. "[\"']%s*%]%s*=%s*(%b{})")
    if not block and type(fallback) == "table" then
        local fallbackName = PugRegisterNormalize(fallback.name or fallback.item or fallback.Name or fallback.Item)
        if fallbackName ~= "" and fallbackName ~= itemName then
            escapedName = PugRegisterLuaPatternEscape(fallbackName)
            block = PugRegisterOxDataItemsFile:match("%[%s*[\"']" .. escapedName .. "[\"']%s*%]%s*=%s*(%b{})")
            if block then itemName = fallbackName end
        end
    end
    if not block then return nil end

    local label = block:match("label%s*=%s*[\"']([^\"']+)[\"']") or ""
    local clientBlock = block:match("client%s*=%s*(%b{})")
    local image = clientBlock and clientBlock:match("image%s*=%s*[\"']([^\"']+)[\"']") or ""
    if label == "" and image == "" then return nil end

    return {
        item = itemName,
        label = PugRegisterTrim(label),
        image = PugRegisterTrim(image),
    }
end

local function PugRegisterImageSrc(itemName, image)
    itemName = PugRegisterNormalize(itemName)
    image = PugRegisterTrim(tostring(image or ""))
    if image == "" then
        image = itemName ~= "" and (itemName .. ".png") or ""
    end
    if image == "" then return "" end

    local embeddedUrl = image:match("^https://cfx%-nui%-[^/]+/.+/(https?://.+)$")
        or image:match("^nui://[^/]+/.+/(https?://.+)$")
    if embeddedUrl then return embeddedUrl end

    if image:find("^https?://") then
        return image
    end

    if image:find("^nui://") then
        local res, rest = image:match("^nui://([^/]+)/(.+)$")
        if res and rest then
            return ("https://cfx-nui-%s/%s"):format(res, rest)
        end
        return image
    end

    if not image:match("%.%w+$") then
        image = image .. ".png"
    end

    if Config.InventoryType == "ox_inventory" then
        return "https://cfx-nui-ox_inventory/web/images/" .. image
    elseif Config.InventoryType == "codem-inventory" then
        return "https://cfx-nui-codem-inventory/html/itemimages/" .. image
    elseif Config.InventoryType == "ak47_qb_inventory" then
        return "https://cfx-nui-ak47_qb_inventory/web/build/images/" .. image
    end

    local inventory = tostring(Config.InventoryType or "qb-inventory")
    if inventory == "" then inventory = "qb-inventory" end
    return ("https://cfx-nui-%s/html/images/%s"):format(inventory, image)
end

local function PugRegisterAddImageCandidate(candidates, seen, itemName, image)
    local src = PugRegisterImageSrc(itemName, image)
    if src == "" or seen[src] then return end
    seen[src] = true
    candidates[#candidates + 1] = src
end

local function PugRegisterFindSharedItem(items, itemName, fallback)
    if type(items) ~= "table" then return nil, nil end
    fallback = type(fallback) == "table" and fallback or {}

    local directNames = {
        itemName,
        PugRegisterNormalize(fallback.name or fallback.item or fallback.Name or fallback.Item),
    }

    for _, name in ipairs(directNames) do
        if name ~= "" and type(items[name]) == "table" then
            return items[name], name
        end
    end

    local fallbackLabel = PugRegisterNormalize(fallback.label or fallback.Label)
    if fallbackLabel ~= "" then
        for name, item in pairs(items) do
            if type(item) == "table" and PugRegisterNormalize(item.label or item.Label or item.name or item.Name) == fallbackLabel then
                return item, PugRegisterNormalize(name)
            end
        end
    end

    return nil, nil
end

local function PugRegisterSharedItemInfo(itemName, fallback)
    itemName = PugRegisterNormalize(itemName)
    fallback = type(fallback) == "table" and fallback or {}

    local label = PugRegisterTrim(tostring(fallback.label or fallback.Label or fallback.name or fallback.Name or ""))
    local image = PugRegisterTrim(tostring(fallback.image or fallback.Image or ""))
    local hasInventoryImage = false
    local resolvedItemName = itemName

    if PugRegisterUseOxItemMetadata() then
        local ok, items = pcall(function()
            return exports.ox_inventory:Items()
        end)
        local item, resolvedName
        if ok then
            item, resolvedName = PugRegisterFindSharedItem(items, itemName, fallback)
        end
        if type(item) == "table" then
            if resolvedName and resolvedName ~= "" then resolvedItemName = resolvedName end
            label = PugRegisterTrim(tostring(item.label or item.name or label))
            if type(item.client) == "table" and item.client.image then
                image = PugRegisterTrim(tostring(item.client.image))
                hasInventoryImage = image ~= ""
            elseif item.image then
                image = PugRegisterTrim(tostring(item.image))
                hasInventoryImage = image ~= ""
            end
        end

        if not hasInventoryImage then
            local fileItem = PugRegisterOxDataItemInfo(resolvedItemName ~= "" and resolvedItemName or itemName, fallback)
            if type(fileItem) == "table" then
                if fileItem.item and fileItem.item ~= "" then resolvedItemName = fileItem.item end
                if fileItem.label and fileItem.label ~= "" then label = fileItem.label end
                if fileItem.image and fileItem.image ~= "" then
                    image = fileItem.image
                    hasInventoryImage = true
                end
            end
        end
    end

    if not hasInventoryImage and Config.InventoryType == "qs-inventory" and GetResourceState("qs-inventory") == "started" then
        local ok, items = pcall(function()
            return exports["qs-inventory"]:GetItemList()
        end)
        local item, resolvedName
        if ok then
            item, resolvedName = PugRegisterFindSharedItem(items, itemName, fallback)
        end
        if type(item) == "table" then
            if resolvedName and resolvedName ~= "" then resolvedItemName = resolvedName end
            label = PugRegisterTrim(tostring(item.label or item.name or label))
            image = PugRegisterTrim(tostring(item.image or image))
            hasInventoryImage = PugRegisterTrim(tostring(item.image or "")) ~= ""
        end
    elseif not hasInventoryImage and Framework == "QBCore" then
        local items = FWork and FWork.Shared and FWork.Shared.Items or nil
        local item, resolvedName = PugRegisterFindSharedItem(items, itemName, fallback)
        if type(item) == "table" then
            if resolvedName and resolvedName ~= "" then resolvedItemName = resolvedName end
            label = PugRegisterTrim(tostring(item.label or item.name or label))
            image = PugRegisterTrim(tostring(item.image or image))
            hasInventoryImage = PugRegisterTrim(tostring(item.image or "")) ~= ""
        end
    end

    if label == "" then label = itemName end

    return {
        item = resolvedItemName,
        label = label,
        image = PugRegisterImageSrc(resolvedItemName, image),
        rawImage = image,
        hasInventoryImage = hasInventoryImage,
    }
end

local function PugRegisterPriceListTable()
    local tablet = Config.BusinessTablet or {}
    return PugRegisterSafeTableName(tablet.PriceListTable, "pug_businesstablet_price_list")
end

local function PugRegisterGetBusinessItems(job)
    local rows = MySQL.query.await((([[
        SELECT item, label, image, price, sort_order
        FROM `%s`
        WHERE LOWER(job) = ?
        ORDER BY sort_order ASC, label ASC, item ASC
    ]]):format(PugRegisterPriceListTable())), { PugRegisterNormalize(job) }) or {}

    local items = {}
    for index, row in ipairs(rows) do
        local itemName = PugRegisterNormalize(row.item)
        if itemName ~= "" then
            local info = PugRegisterSharedItemInfo(itemName, row)
            local resolvedItemName = PugRegisterNormalize(info.item or itemName)
            if resolvedItemName == "" then resolvedItemName = itemName end
            local rowImage = PugRegisterTrim(tostring(row.image or ""))
            local imageCandidates = {}
            local seenImages = {}
            if info.hasInventoryImage then
                PugRegisterAddImageCandidate(imageCandidates, seenImages, resolvedItemName, info.rawImage)
            end
            if rowImage ~= "" then
                PugRegisterAddImageCandidate(imageCandidates, seenImages, resolvedItemName, rowImage)
            end
            PugRegisterAddImageCandidate(imageCandidates, seenImages, resolvedItemName, info.rawImage)
            PugRegisterAddImageCandidate(imageCandidates, seenImages, resolvedItemName, info.image)
            PugRegisterAddImageCandidate(imageCandidates, seenImages, resolvedItemName, resolvedItemName)
            if resolvedItemName ~= itemName then
                PugRegisterAddImageCandidate(imageCandidates, seenImages, itemName, itemName)
            end

            items[#items + 1] = {
                item = resolvedItemName,
                price_list_item = itemName,
                label = PugRegisterTrim(tostring(row.label or "")) ~= "" and tostring(row.label) or info.label,
                image = imageCandidates[1] or info.image,
                imageCandidates = imageCandidates,
                price = math.max(0, math.floor(tonumber(row.price) or 0)),
                sort_order = tonumber(row.sort_order) or index,
            }
        end
    end

    return items
end

local function PugRegisterAddInventoryCount(counts, rawItem)
    if type(rawItem) ~= "table" then return end
    local itemName = PugRegisterNormalize(rawItem.name or rawItem.item or rawItem.Item or rawItem.Name)
    if itemName == "" then return end

    local rawAmount = rawItem.amount or rawItem.count or rawItem.quantity or rawItem.qty or rawItem.Amount or rawItem.Count
    local amount = rawAmount == nil and 1 or tonumber(rawAmount) or 0
    amount = math.floor(amount)
    if amount <= 0 then return end

    counts[itemName] = (counts[itemName] or 0) + amount

    local itemLabel = PugRegisterNormalize(rawItem.label or rawItem.Label)
    if itemLabel ~= "" and itemLabel ~= itemName then
        counts[itemLabel] = (counts[itemLabel] or 0) + amount
    end
end

local function PugRegisterInventoryCountForItem(src, counts, item)
    local count = tonumber(counts[PugRegisterNormalize(item.item)]) or 0
    count = math.max(count, tonumber(counts[PugRegisterNormalize(item.price_list_item)]) or 0)
    count = math.max(count, tonumber(counts[PugRegisterNormalize(item.label)]) or 0)

    if Framework == "QBCore" and type(PugBusinessGetQbInventoryItemCount) == "function" then
        count = math.max(count, tonumber(PugBusinessGetQbInventoryItemCount(src, item.item)) or 0)
        count = math.max(count, tonumber(PugBusinessGetQbInventoryItemCount(src, item.price_list_item)) or 0)
    end

    return count
end

local function PugRegisterInventoryCounts(src)
    local counts = {}

    if Config.InventoryType == "ox_inventory" and GetResourceState("ox_inventory") == "started" then
        local ok, items = pcall(function()
            return exports.ox_inventory:GetInventoryItems(src)
        end)
        if ok and type(items) == "table" then
            for _, item in pairs(items) do
                PugRegisterAddInventoryCount(counts, item)
            end
        end
    end

    if Framework == "QBCore" and next(counts) == nil then
        local player = FWork and FWork.Functions and FWork.Functions.GetPlayer(src) or nil
        local items = player and player.PlayerData and (player.PlayerData.items or player.PlayerData.Items) or nil
        if type(items) == "table" then
            for _, item in pairs(items) do
                PugRegisterAddInventoryCount(counts, item)
            end
        end
    elseif next(counts) == nil then
        local player = FWork and FWork.GetPlayerFromId and FWork.GetPlayerFromId(src) or nil
        local items = nil
        if player and player.getInventory then
            items = player.getInventory()
        elseif player then
            items = player.inventory
        end
        if type(items) == "table" then
            for _, item in pairs(items) do
                PugRegisterAddInventoryCount(counts, item)
            end
        end
    end

    return counts
end

local function PugRegisterDiscountOptions()
    local configured = Config.RegisterDiscounts
    if type(configured) ~= "table" then
        configured = {
            { key = "police", label = "Police", percent = 50, icon = "fa-solid fa-shield-halved" },
            { key = "ems", label = "EMS", percent = 50, icon = "fa-solid fa-truck-medical" },
            { key = "employee", label = "Employee", percent = 50, icon = "fa-solid fa-user-tag" },
            { key = "twentyfive", label = "25%", percent = 25, icon = "fa-solid fa-percent" },
        }
    end

    local discounts = {}
    local function addDiscountOption(key, option)
        if type(option) == "table" then
            local optionKey = tostring(option.key or key or "")
            if optionKey ~= "" then
                discounts[#discounts + 1] = {
                    key = optionKey,
                    label = tostring(option.label or option.Label or optionKey),
                    percent = math.max(0, math.min(100, tonumber(option.percent or option.Percent) or 0)),
                    icon = tostring(option.icon or option.Icon or "fa-solid fa-percent"),
                }
            end
        end
    end

    if #configured > 0 then
        for index, option in ipairs(configured) do
            addDiscountOption(index, option)
        end
    else
        for key, option in pairs(configured) do
            addDiscountOption(key, option)
        end
        table.sort(discounts, function(a, b) return tostring(a.label):lower() < tostring(b.label):lower() end)
    end

    return discounts
end

RegisterServerEvent("Pug:server:RegistersChargeCustomer", function(_, Currency, Price)
    local src = source
    local Biller = Config.FrameworkFunctions.GetPlayer(src)
    if not Biller then return end

    local Job = Biller.PlayerData.job.name
    local Amount = math.floor(tonumber(Price) or 0)
    if Amount <= 0 then
        TriggerClientEvent('Pug:client:ShowBusinessNotify', src, Config.LangT["CantChargeNothing"], 'error')
        return
    end

    Currency = tostring(Currency or "cash")
    if Currency ~= "cash" and Currency ~= "card" then
        Currency = "cash"
    end

    local InvoiceId = tostring(src) .. '-' .. tostring(os.time()) .. '-' .. tostring(math.random(1000, 9999))
    local result = MySQL.query.await('SELECT * FROM pug_businesses', {})
    local foundBusiness = false
    if result[1] ~= nil then
        for key, v in pairs(result) do
            if tostring(result[key]["job"]) == tostring(Job) then
                foundBusiness = true
                for k, _ in pairs(v) do
                    if k == "registers" then
                        TriggerClientEvent('Pug:Client:CreateCustomerRegisters', -1, Job, Amount, src, Currency, v, InvoiceId)
                    end
                end
            end
        end
    end

    if foundBusiness then
        PugBusinessPendingRegisterSales[PugRegisterNormalize(Job)] = {
            invoiceId = InvoiceId,
            seller = src,
            amount = Amount,
            currency = Currency,
            created = os.time(),
        }
        TriggerClientEvent('Pug:client:ShowBusinessNotify', src, Config.LangT["CustomerCanPay"], 'success')
    else
        TriggerClientEvent('Pug:client:ShowBusinessNotify', src, "No business register was found for this job.", 'error')
    end
end)
RegisterNetEvent("Pug:server:RemoveAllBuinessRegistersForEveryone", function(Logic)
    TriggerClientEvent("Pug:Client:RemoveAllBuinessRegistersForEveryone", -1, Logic)
end)
------------------------------

---------- [Callbacks] ----------
Config.FrameworkFunctions.CreateCallback('Pug:serverCB:BusinessRegisters:GetPayload', function(source, cb, coords)
    local src = source
    local Biller = Config.FrameworkFunctions.GetPlayer(src)
    if not Biller or not Biller.PlayerData or not Biller.PlayerData.job then
        cb({ ok = false, message = "Employee not found." })
        return
    end

    local job = tostring(Biller.PlayerData.job.name or "")
    if job == "" then
        cb({ ok = false, message = "Business job not found." })
        return
    end

    local counts = PugRegisterInventoryCounts(src)
    local items = PugRegisterGetBusinessItems(job)
    for _, item in ipairs(items) do
        item.amount = PugRegisterInventoryCountForItem(src, counts, item)
        item.available = item.amount > 0
    end

    table.sort(items, function(a, b)
        if (a.available == true) ~= (b.available == true) then
            return a.available == true
        end
        local sortA = tonumber(a.sort_order) or 0
        local sortB = tonumber(b.sort_order) or 0
        if sortA ~= sortB then return sortA < sortB end
        return tostring(a.label or a.item or ""):lower() < tostring(b.label or b.item or ""):lower()
    end)

    cb({
        ok = true,
        job = job,
        label = job,
        items = items,
        discounts = PugRegisterDiscountOptions(),
    })
end)

Config.FrameworkFunctions.CreateCallback('Pug:serverCB:GetBalanceBusinessCreator', function(source, cb, Type, Amount, Seller, InvoiceId)
    local src = source
    local PayedForOrder
    local PyamentType
    Amount = math.floor(tonumber(Amount) or 0)
    Seller = tonumber(Seller)
    local Player = Config.FrameworkFunctions.GetPlayer(src)
    if Player then
        local Biller = Seller and Config.FrameworkFunctions.GetPlayer(Seller) or nil
        if not Biller or not Biller.PlayerData or not Biller.PlayerData.job then
            cb(false)
            return
        end

        local BillerJob = tostring(Biller.PlayerData.job.name)
        local pendingKey = PugRegisterNormalize(BillerJob)
        local pendingSale = PugBusinessPendingRegisterSales[pendingKey]
        if type(pendingSale) ~= "table"
            or tostring(pendingSale.invoiceId or "") ~= tostring(InvoiceId or "")
            or tonumber(pendingSale.seller) ~= Seller
            or tonumber(pendingSale.amount) ~= Amount
            or tostring(pendingSale.currency or "") ~= tostring(Type or "")
        then
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, "This register sale was replaced.", "error")
            cb(false)
            return
        end

        local BankBalance
        if Type == "card" then
            PyamentType = "bank"
            BankBalance = Player.PlayerData.money.bank
        else
            if Framework == "QBCore" then
                PyamentType = "cash"
            else
                PyamentType = "money"
            end
            BankBalance = Player.PlayerData.money.cash
        end
        if BankBalance >= Amount then
            local PlayersTable = {}
            local AmountOfWorkers = 0
            -- Getting the on duty workers
            local PlayerCoords = GetEntityCoords(GetPlayerPed(src))
            for _, v in pairs(Config.FrameworkFunctions.GetPlayers()) do
                local Player = Config.FrameworkFunctions.GetPlayer(v)
                if Player then
                    if Player.PlayerData.job.name == BillerJob then
                        local TCoords = GetEntityCoords(GetPlayerPed(v))
                        local Dist = #(PlayerCoords - TCoords)
                        if Dist <= 150.0 then
                            AmountOfWorkers = AmountOfWorkers + 1
                            table.insert(PlayersTable, v)
                        end
                    end
                end
            end
            Wait(100)
            -- On duty workers pay
            if AmountOfWorkers > 0 then
                WorkersCommission = Config.WorkersCommission / AmountOfWorkers
            end
            local OnDutyWorkersPay = math.ceil(Amount * WorkersCommission)
            for _, v in pairs(PlayersTable) do
                local Player = Config.FrameworkFunctions.GetPlayer(v)
                if Player then
                    local Currency = "cash"
                    if Framework == "ESX" then
                        Currency = "money"
                    end
                    Player.AddMoney(Currency, OnDutyWorkersPay)
                    TriggerClientEvent("Pug:client:ShowBusinessNotify", v, "You have earned +"..OnDutyWorkersPay.." as commission for sale.", "success")
                end
            end
            -- Business Pay
            local BusinessCommission = math.ceil(Amount * Config.BusinessCommission)
            local ManagementScript
            if type(PugBusinessCreator_GetActiveManagementScript) == "function" then
                ManagementScript = PugBusinessCreator_GetActiveManagementScript()
            else
                ManagementScript = Config.ManagementScript
            end

            if (ManagementScript == "okokBanking" or ManagementScript == "okokBankingV2") and type(PugBossMenu_AddSocietyMoney) ~= "function" then
                local SenderNameFirst = tostring(Player.PlayerData.charinfo and Player.PlayerData.charinfo.firstname or "Customer")
                local TransactionResource = GetResourceState("okokBankingV2") == "started" and "okokBankingV2" or ManagementScript
                if TransactionResource and GetResourceState(TransactionResource) == "started" then
                    pcall(function()
                        exports[TransactionResource]:AddTransaction(BillerJob, {
                            sender_identifier = tostring(src),
                            sender_name = SenderNameFirst,
                            receiver_identifier = BillerJob,
                            receiver_name = BillerJob,
                            value = BusinessCommission,
                            type = "deposit",
                            reason = "Cash register transaction"
                        }, src)
                    end)
                end
            end
            
            if type(PugBossMenu_AddSocietyMoney) == "function" then
                PugBossMenu_AddSocietyMoney(BillerJob, BusinessCommission, false, "Cash register transaction")
            
            elseif ManagementScript then
                if Framework == "ESX" then
                    TriggerEvent('esx_addonaccount:getSharedAccount', "society_"..BillerJob, function(account)
                        account.addMoney(BusinessCommission)
                    end)
                else
                    if GetResourceState("nfs-billing") == 'started' then
                        exports['nfs-billing']:depositSociety(BillerJob, BusinessCommission)
                    elseif GetResourceState("snipe-banking") == 'started' then
                        exports["snipe-banking"]:AddMoneyToAccount(BillerJob, BusinessCommission)
                    elseif ManagementScript == "Renewed-Banking" then
                        exports[ManagementScript]:addAccountMoney(BillerJob, BusinessCommission)
                    else
                        exports[ManagementScript]:AddMoney(BillerJob, BusinessCommission)
                    end
                end
            end
            -- Biller Pay
            local BillerCommission = Config.BillerCommission
            local BillerMoneyMake = math.ceil(Amount * BillerCommission)
            local Currency = "cash"
            if Framework == "ESX" then
                Currency = "money"
            end
            Biller.AddMoney(Currency, BillerMoneyMake)
            TriggerClientEvent("Pug:client:ShowBusinessNotify", Seller, "You have earned +"..BillerMoneyMake.." for making the sale.", "success")
            -- Customer Purchase
            Player.RemoveMoney(PyamentType, math.ceil(Amount))
            ----------------------
            if type(PugBusinessTablet_RecordRegisterSale) == "function" then
                PugBusinessTablet_RecordRegisterSale(BillerJob, Seller, src, Amount, BusinessCommission, Type)
            end
            PugBusinessPendingRegisterSales[pendingKey] = nil
            PayedForOrder = true
        else
            TriggerClientEvent("Pug:client:ShowBusinessNotify", src, Config.LangT["MissingMoney"].. Amount - BankBalance, "error")
        end
    end
    cb(PayedForOrder)
end)
------------------------------

---------- [ESX SOCIETY SUPPORT] ----------
CreateThread(function()
    if Framework == "ESX" then
        if GetResourceState("esx_society") ~= 'missing' then
            if GetResourceState("esx_addonaccount") ~= 'missing' then
                local result3 = MySQL.query.await('SELECT * FROM pug_businesses', {})
                if result3[1] ~= nil then
                    for k, _ in pairs(result3) do
                        local ThisJob = result3[k]["job"]
                        local DoesSocietyExist = MySQL.query.await('SELECT * FROM addon_account WHERE name = ?', {"society_"..ThisJob})
                        if DoesSocietyExist[1] then
                            TriggerEvent('esx_society:registerSociety', tostring(ThisJob), tostring(ThisJob), 'society_'..tostring(ThisJob), 'society_'..tostring(ThisJob), 'society_'..tostring(ThisJob), { type = 'public' })
                        else
                            MySQL.insert('INSERT INTO addon_account (name, label, shared) VALUES (?, ?, ?)', {"society_"..ThisJob, ThisJob, 1})
                            TriggerEvent('esx_society:registerSociety', tostring(ThisJob), tostring(ThisJob), 'society_'..tostring(ThisJob), 'society_'..tostring(ThisJob), 'society_'..tostring(ThisJob), { type = 'public' })
                        end
                    end
                end
            end
        end
    end
end)
------------------------------
