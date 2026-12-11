Config = Config or {}
------------------------------
---------- [FRAMEWORK] ----------
-- (DONT TOUCH THIS UNLESS YOU HAVE A CUSTOM FRAMEWORK)
if GetResourceState('es_extended') == 'started' then
    Framework = "ESX" -- (ESX) or (QBCore)
elseif GetResourceState('qb-core') == 'started' then
    Framework = "QBCore" -- (ESX) or (QBCore)
end
if Framework == "QBCore" then
    Config.CoreName = "qb-core" -- your core name
    FWork = exports[Config.CoreName]:GetCoreObject()
elseif Framework == "ESX" then
    Config.CoreName = "es_extended" -- your core name
    FWork = exports[Config.CoreName]:getSharedObject()
end
-- [THESE ARE NOT NOT MEANT TO BE TOUCHED UNLESS YOU KNOW WHAT YOU ARE DOING]
Config.CompatibleTargetScripts = { -- Put whatever target script you use in this table if it is not here.
    "ox_target",
    "qb-target",
    "qtarget",
}
Config.CompatibleInputScripts = { -- If you have multiple input scripts in your server, Put only the one you want to use in this table or else dont touch this.
    "ox_lib",
    "qb-input",
    "ps-ui",
}
Config.CompatibleMenuScripts = { -- If you have multiple Menu scripts in your server, Put only the one you want to use in this table or else dont touch this.
    "ox_lib",
    "qb-menu",
    "ps-ui",
}
Config.CompatibleManagmentScripts = { -- Having a compatible managment script is required
    "nfs-billing",
    "wasabi_banking",
    "tgg-banking",
    "Renewed-Banking",
    "okokBanking",
    "okokBankingV2",
    "fd_banking",
    "fd-banking",
    "qb-banking", -- QBCore has updated their framework. qb-managment used to be where the account money managment was but now it is handled by qb-banking. If you are still using the old frameworks ways then you can delete qb-banking from here.
    "qb-management",
    "prime-management",
    "kartik-banking",
    "esx_society"
}
Config.CompatibleInventoryScripts = { -- Add your inventory here if it's not listed - only explicitly supported FiveM inventories are guaranteed to be compatible.
    "jaksam_inventory",
    "ak47_qb_inventory",
    "ak47_inventory",
    "ox_inventory",
    "qs-inventory",
    "ps-inventory",
    "lj-inventory",
    "core_inventory",
    "tgiann-inventory",
    "codem-inventory",
    "qb-inventory",
}
------------------------------
------------------------------
-- (DONT TOUCH ANY OF THIS SECTION)
for _, v in pairs(Config.CompatibleTargetScripts) do
    if GetResourceState(v) == 'started' then
        Config.Target = tostring(v)
        break
    end
end
-- (DONT TOUCH ANY OF THIS SECTION)
for _, v in pairs(Config.CompatibleInputScripts) do
    if GetResourceState(v) == 'started' then
        Config.Input = tostring(v)
        break
    end
end
-- (DONT TOUCH ANY OF THIS SECTION)
for _, v in pairs(Config.CompatibleMenuScripts) do
    if GetResourceState(v) == 'started' then
        Config.Menu = tostring(v)
        break
    end
end
-- (DONT TOUCH ANY OF THIS SECTION)
for _, v in pairs(Config.CompatibleManagmentScripts) do
    if GetResourceState(v) == 'started' then
        Config.ManagementScript = tostring(v)
        break
    end
end
-- (DONT TOUCH ANY OF THIS SECTION)
for _, v in pairs(Config.CompatibleInventoryScripts) do
    if GetResourceState(v) == 'started' then
        Config.InventoryType = tostring(v)
        break
    end
end
-- (DONT TOUCH ANY OF THIS SECTION)
-- If your inventory starts after this resource, it is picked up as soon as it is running.
AddEventHandler(IsDuplicityVersion() and 'onResourceStart' or 'onClientResourceStart', function(resourceName)
    local detected = nil
    local isInventory = false
    for _, v in pairs(Config.CompatibleInventoryScripts) do
        if v == resourceName then isInventory = true end
        if not detected and (v == resourceName or GetResourceState(v) == 'started') then
            detected = tostring(v)
        end
    end
    if not isInventory or not detected or detected == Config.InventoryType then return end
    print(("^3[pug-businesscreator] %s started after pug-businesscreator and is now used as the inventory. Start your inventory before pug-businesscreator in server.cfg.^7"):format(detected))
    Config.InventoryType = detected
end)

------------------------------
---------- [FRAMEWORK FUNCTIONS] ----------

Config.FrameworkFunctions = {
    -- Client-side trigger callback
    TriggerCallback = function(...)
        if Framework == 'QBCore' then
            FWork.Functions.TriggerCallback(...)
        else
            FWork.TriggerServerCallback(...)
        end
    end,

    -- Server-side register callback
    CreateCallback = function(...)
        if Framework == 'QBCore' then
            FWork.Functions.CreateCallback(...)
        else
            FWork.RegisterServerCallback(...)
        end
    end,

    -- Server-side Get All Players
    GetPlayers = function()
        if Framework == 'QBCore' then
            return FWork.Functions.GetPlayers()
        else
            return FWork.GetPlayers()
        end
    end,

    -- Server-side get player data
    GetPlayer = function(source,cid,client)
        if Framework == 'QBCore' then
            local self = {}
            local player = nil
            if cid then
                player = FWork.Functions.GetPlayerByCitizenId(source)
            elseif client then
                player = FWork.Functions.GetPlayerData()
            else
                player = FWork.Functions.GetPlayer(source)
            end

            if(player ~= nil) then
                self.source = source
                if client then
                    self.PlayerData = { charinfo = { citizenid = player.citizenid, firstname = player.charinfo.firstname, lastname = player.charinfo.lastname }, job = { name = player.job.name, onduty = player.job.onduty} }
                else
                    self.PlayerData = { charinfo = { firstname = player.PlayerData.charinfo.firstname }, items = player.PlayerData.items, money = { cash = player.PlayerData.money.cash, bank = player.PlayerData.money.bank}, job = {name = player.PlayerData.job.name}}
                end

                self.GetMoney = function(currency)
                    currency = tostring(currency or 'cash'):lower()
                    if currency ~= 'cash' and currency ~= 'bank' then
                        currency = 'cash'
                    end
                    return tonumber(player.PlayerData.money and player.PlayerData.money[currency]) or 0
                end
                self.AddMoney = function(currency, amount) 
                    return player.Functions.AddMoney(currency, amount) ~= false
                end
                self.RemoveMoney = function(currency, amount) 
                    return player.Functions.RemoveMoney(currency, amount) ~= false
                end

                self.RemoveItem = function(item, amount) 
                    return player.Functions.RemoveItem(item, amount, false)
                end

                self.AddItem = function(item, amount, bool, info) 
                    return player.Functions.AddItem(item, amount, false, info)
                end


                return self
            end
        else
            local self = {}
            local player = nil
            -- FiveM may expose cross-resource function references as callable tables
            -- instead of values whose Lua type is "function". ESX 1.13.x uses these
            -- references on xPlayer methods, so a plain type(...) check rejects valid
            -- getMoney/addMoney/removeMoney methods.
            local function esxIsCallable(value)
                if type(value) == 'function' then return true end
                if type(value) ~= 'table' then return false end
                local metatable = getmetatable(value)
                return metatable ~= nil and type(metatable.__call) == 'function'
            end

            if cid then
                player = PugFindPlayersByItentifier(source)
                self.PlayerData = { charinfo = { firstname = player.get('firstName')}, job = { name = player.job.name } }
                return self
            elseif client then
                player = FWork.GetPlayerData()
            else
                -- Prefer the server's compatibility resolver when it is available. Some
                -- ESX forks return a reduced player object from the first shared-object
                -- lookup, which can expose balances but omit the money mutators.
                if type(PugGetESXPlayerFromSource) == 'function' then
                    local ok, resolved = pcall(PugGetESXPlayerFromSource, source)
                    if ok then
                        player = resolved
                    end
                end

                if player == nil and FWork and esxIsCallable(FWork.GetPlayerFromId) then
                    local ok, resolved = pcall(function()
                        return FWork.GetPlayerFromId(source)
                    end)
                    if not ok then
                        ok, resolved = pcall(function()
                            return FWork.GetPlayerFromId(FWork, source)
                        end)
                    end
                    if ok then
                        player = resolved
                    end
                end
            end

            if (player ~= nil) then
                self.source = source
                local function esxAccountMoneyValue(account)
                    if type(account) == 'number' then
                        return account
                    end
                    if type(account) ~= 'table' then
                        return nil
                    end
                    if type(account[1]) == 'table' then
                        return esxAccountMoneyValue(account[1])
                    end
                    return tonumber(account.money or account.balance or account.amount or account.value or account.account_balance or account.funds)
                end

                local function esxGetStoredAccountMoney(accountName)
                    local accounts = player.accounts or player.Accounts
                    if type(accounts) ~= 'table' then return nil end

                    local direct = accounts[accountName]
                    local directAmount = esxAccountMoneyValue(direct)
                    if directAmount ~= nil then
                        return directAmount
                    end

                    local target = tostring(accountName or ''):lower()
                    for _, account in pairs(accounts) do
                        if type(account) == 'table' then
                            local name = tostring(account.name or account.account or account.type or ''):lower()
                            if name == target then
                                local amount = esxAccountMoneyValue(account)
                                if amount ~= nil then
                                    return amount
                                end
                            end
                        end
                    end

                    return nil
                end

                local function esxGetAccountMoney(accountName)
                    local account = nil
                    if esxIsCallable(player.getAccount) then
                        local ok
                        ok, account = pcall(function()
                            return player.getAccount(accountName)
                        end)
                        if not ok then
                            ok, account = pcall(function()
                                return player.getAccount(player, accountName)
                            end)
                        end

                        local amount = ok and esxAccountMoneyValue(account) or nil
                        if amount ~= nil then
                            return amount
                        end
                    end

                    return esxGetStoredAccountMoney(accountName)
                end

                local function esxGetCash()
                    if esxIsCallable(player.getMoney) then
                        local ok, money = pcall(function()
                            return player.getMoney()
                        end)
                        if not ok then
                            ok, money = pcall(function()
                                return player.getMoney(player)
                            end)
                        end
                        if ok and tonumber(money) then
                            return tonumber(money) or 0
                        end
                    end

                    return esxGetAccountMoney('money') or esxGetAccountMoney('cash') or tonumber(player.money or player.cash) or 0
                end

                local function esxGetBank()
                    return esxGetAccountMoney('bank') or tonumber(player.bank) or 0
                end

                local function esxNormalizeCurrency(currency)
                    currency = tostring(currency or ''):lower()
                    if currency == 'cash' then
                        return 'money'
                    end
                    return currency
                end

                local function esxCallPlayerMethod(methodName, ...)
                    local method = player and player[methodName] or nil
                    if not esxIsCallable(method) then return false end

                    local args = { ... }
                    local ok, result = pcall(function()
                        return method(table.unpack(args))
                    end)
                    if ok and result ~= false then return true end

                    ok, result = pcall(function()
                        return method(player, table.unpack(args))
                    end)
                    return ok and result ~= false
                end

                local function esxCallFunctionsMethod(methodName, currency, amount)
                    local functions = player and player.Functions or nil
                    local method = functions and functions[methodName] or nil
                    if not esxIsCallable(method) then return false end

                    local qbCurrency = currency == 'money' and 'cash' or currency
                    local ok, result = pcall(function()
                        return method(qbCurrency, amount, 'pug-businesscreator')
                    end)
                    if ok and result ~= false then return true end

                    ok, result = pcall(function()
                        return method(functions, qbCurrency, amount, 'pug-businesscreator')
                    end)
                    return ok and result ~= false
                end

                local function esxAddMoney(currency, amount)
                    currency = esxNormalizeCurrency(currency)
                    amount = tonumber(amount) or 0
                    if amount <= 0 then return true end

                    if currency == 'money' then
                        if esxCallPlayerMethod('addMoney', amount, 'pug-businesscreator') then
                            return true
                        end

                        -- Standard ESX names cash "money", while a few compatible
                        -- forks expose it as the "cash" account instead.
                        if esxCallPlayerMethod('addAccountMoney', 'money', amount, 'pug-businesscreator') then
                            return true
                        end
                        if esxCallPlayerMethod('addAccountMoney', 'cash', amount, 'pug-businesscreator') then
                            return true
                        end
                    elseif esxCallPlayerMethod('addAccountMoney', currency, amount, 'pug-businesscreator') then
                        return true
                    end

                    return esxCallFunctionsMethod('AddMoney', currency, amount)
                end

                local function esxRemoveMoney(currency, amount)
                    currency = esxNormalizeCurrency(currency)
                    amount = tonumber(amount) or 0
                    if amount <= 0 then return true end

                    if currency == 'money' then
                        if esxCallPlayerMethod('removeMoney', amount, 'pug-businesscreator') then
                            return true
                        end

                        if esxCallPlayerMethod('removeAccountMoney', 'money', amount, 'pug-businesscreator') then
                            return true
                        end
                        if esxCallPlayerMethod('removeAccountMoney', 'cash', amount, 'pug-businesscreator') then
                            return true
                        end
                    elseif esxCallPlayerMethod('removeAccountMoney', currency, amount, 'pug-businesscreator') then
                        return true
                    end

                    return esxCallFunctionsMethod('RemoveMoney', currency, amount)
                end

                if client then
                    self.PlayerData = {  charinfo = { citizenid = player.identifier, firstname = player.firstName, lastname = player.lastName }, job = { name = player.job.name }}
                else
                    self.PlayerData = { charinfo = { citizenid = player.identifier, firstname = player.get('firstName'), lastname = player.get('lastName')}, money = {cash = esxGetCash(), bank = esxGetBank()}, job = { name = player.job.name } }
                end
                self.GetMoney = function(currency)
                    currency = tostring(currency or 'cash'):lower()
                    if currency == 'money' then
                        currency = 'cash'
                    end
                    if currency == 'bank' then
                        return esxGetBank()
                    end
                    return esxGetCash()
                end
                self.AddMoney = function(currency, amount) 
                    return esxAddMoney(currency, amount)
                end
                self.RemoveMoney = function(currency, amount) 
                    return esxRemoveMoney(currency, amount)
                end

                self.RemoveItem = function(item, amount) 
                    return player.removeInventoryItem(item, amount)
                end

                self.AddItem = function(item, amount, bool, info)
                    return player.addInventoryItem(item, amount, false, info)
                end

                return self
            end
        end

        return nil
    end,
}
