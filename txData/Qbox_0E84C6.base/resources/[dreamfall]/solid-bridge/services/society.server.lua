Parts = Parts or {}

local function simple(id, resources, balance, deposit, withdraw, keepsReason)
    return {
        id = id,
        resources = resources,
        balance = function(bank, account)
            return bank[balance](bank, account)
        end,
        deposit = function(bank, account, amount, reason)
            if keepsReason then return bank[deposit](bank, account, amount, reason) end
            return bank[deposit](bank, account, amount)
        end,
        withdraw = function(bank, account, amount, reason)
            if keepsReason then return bank[withdraw](bank, account, amount, reason) end
            return bank[withdraw](bank, account, amount)
        end,
    }
end

local function sharedAccount(account)
    local found
    TriggerEvent('esx_addonaccount:getSharedAccount', 'society_' .. account, function(result)
        found = result
    end)
    return found
end

local CATALOG = {
    simple('qb-banking', { 'qb-banking' }, 'GetAccountBalance', 'AddMoney', 'RemoveMoney', true),
    simple('Renewed-Banking', { 'Renewed-Banking', 'renewed-banking' }, 'GetAccountBalance', 'AddMoney', 'RemoveMoney', true),
    simple('okokBanking', { 'okokBanking' }, 'GetAccount', 'AddMoney', 'RemoveMoney', false),
    simple('fd_banking', { 'fd_banking' }, 'GetAccount', 'AddMoney', 'RemoveMoney', true),
    simple('qs-banking', { 'qs-banking' }, 'GetAccountBalance', 'AddMoney', 'RemoveMoney', true),
    simple('p_banking', { 'p_banking' }, 'getAccountMoney', 'addAccountMoney', 'removeAccountMoney', false),
    simple('tgg-banking', { 'tgg-banking' }, 'GetSocietyAccountMoney', 'AddSocietyMoney', 'RemoveSocietyMoney', false),
    simple('kartik-banking', { 'kartik-banking' }, 'GetAccountMoney', 'AddAccountMoney', 'RemoveAccountMoney', true),
    simple('tgiann-bank', { 'tgiann-bank' }, 'GetJobAccountBalance', 'AddJobMoney', 'RemoveJobMoney', false),
    {
        id = 'wasabi_banking',
        resources = { 'wasabi_banking' },
        balance = function(bank, account)
            return bank:GetAccountBalance(account, 'society')
        end,
        deposit = function(bank, account, amount)
            return bank:AddMoney('society', account, amount)
        end,
        withdraw = function(bank, account, amount)
            return bank:RemoveMoney('society', account, amount)
        end,
    },
    simple('qb-management', { 'qb-management' }, 'GetAccount', 'AddMoney', 'RemoveMoney', false),
    {
        id = 'esx_addonaccount',
        resources = { 'esx_addonaccount' },
        balance = function(_, account)
            local shared = sharedAccount(account)
            return shared and shared.money or 0
        end,
        deposit = function(_, account, amount)
            local shared = sharedAccount(account)
            if not shared then return false end
            shared.addMoney(amount)
            return true
        end,
        withdraw = function(_, account, amount)
            local shared = sharedAccount(account)
            if not shared then return false end
            shared.removeMoney(amount)
            return true
        end,
    },
    { id = 'none', fallback = true },
}

function Parts.society()
    local service = Pick.service('society accounts', BridgeConfig.Systems.Society, CATALOG)

    local function run(op, ...)
        local entry = service.entry
        if not entry or entry.fallback or type(entry[op]) ~= 'function' or not service.resource then
            return false
        end

        local result = table.pack(pcall(entry[op], exports[service.resource], ...))
        if not result[1] then
            Log.trace(('%s %s failed: %s'):format(service.id, op, tostring(result[2])))
            return false
        end
        return true, result[2]
    end

    local api = {}

    function api.system()
        return service.id
    end

    function api.balance(account)
        if type(account) ~= 'string' or account == '' then return 0 end
        local ok, value = run('balance', account)
        if not ok then return 0 end
        return tonumber(value) or 0
    end

    function api.deposit(account, amount, reason)
        amount = Kit.amount(amount)
        if type(account) ~= 'string' or account == '' or not amount then return false end
        local ok, result = run('deposit', account, amount, reason or 'solid-bridge')
        return ok and result ~= false
    end

    function api.withdraw(account, amount, reason)
        amount = Kit.amount(amount)
        if type(account) ~= 'string' or account == '' or not amount then return false end
        if api.balance(account) < amount then return false end
        local ok, result = run('withdraw', account, amount, reason or 'solid-bridge')
        return ok and result ~= false
    end

    return api
end
