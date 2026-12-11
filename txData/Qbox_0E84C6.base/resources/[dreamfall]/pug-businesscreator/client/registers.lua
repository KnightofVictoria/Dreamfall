local CustomerRegisterTargets = {}
local BusinessRegisterUiOpen = false
local BusinessRegisterUiOpening = false

local function PugBusinessRegisterUiTranslationConfig()
    return Config.BusinessCreatorUiTranslation or { Enabled = true, DefaultLanguage = "en" }
end

function PugBusinessRegister_IsUiOpen()
    return BusinessRegisterUiOpen == true
end

function PugBusinessRegister_IsUiActive()
    return BusinessRegisterUiOpen == true or BusinessRegisterUiOpening == true
end

local function CloseBusinessRegisterUi()
    BusinessRegisterUiOpening = false
    BusinessRegisterUiOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({
        type = "businessRegister",
        action = "close",
    })
end

RegisterNetEvent('Pug:client:UseBusinessRegisters', function()
    BusinessRegisterUiOpening = true
    Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:BusinessRegisters:GetPayload", function(payload)
        if type(payload) ~= "table" or not payload.ok then
            BusinessRegisterUiOpening = false
            BusinessRegisterUiOpen = false
            BusinessNotify(tostring(payload and payload.message or Config.LangT["MissingInput"] or "Unable to open register."), "error")
            return
        end

        BusinessRegisterUiOpening = false
        BusinessRegisterUiOpen = true
        SetNuiFocus(true, true)
        payload.uiTranslation = payload.uiTranslation or PugBusinessRegisterUiTranslationConfig()
        SendNUIMessage({
            type = "businessRegister",
            action = "open",
            payload = payload,
            uiTranslation = PugBusinessRegisterUiTranslationConfig(),
        })
    end, GetEntityCoords(PlayerPedId()))
end)

RegisterNUICallback("BusinessRegisterClose", function(_, cb)
    CloseBusinessRegisterUi()
    if cb then cb({ ok = true }) end
end)

RegisterNUICallback("BusinessRegisterSubmit", function(data, cb)
    data = type(data) == "table" and data or {}

    local currency = tostring(data.currency or "")
    if currency ~= "cash" and currency ~= "card" then
        if cb then cb({ ok = false, message = Config.LangT["MissingCurrency"] or "Select a payment type." }) end
        return
    end

    local amount = tonumber(data.total or data.price or data.amount)
    if not amount or amount <= 0 then
        if cb then cb({ ok = false, message = Config.LangT["MissingPrice"] or "Enter a valid total." }) end
        return
    end

    amount = math.floor(amount)
    TriggerServerEvent('Pug:server:RegistersChargeCustomer', nil, currency, amount, {
        items = data.items or {},
        discounts = data.discounts or {},
        autoTotal = data.autoTotal,
        manualTotal = data.manualTotal,
    })
    CloseBusinessRegisterUi()

    if cb then cb({ ok = true }) end
end)

--========================
-- Customer "Pay" targets
--========================

local function PugDecodeJsonTable(value)
    if type(value) == "table" then return value end
    if type(value) ~= "string" or value == "" then return nil end

    local ok, decoded = pcall(json.decode, value)
    if ok and type(decoded) == "table" then
        return decoded
    end
    return nil
end

local function PugGetBusinessJob(business, fallback)
    if type(business) ~= "table" then return fallback end
    return business.job or business["job"] or fallback
end

local function PugRemoveCustomerRegisterZone(zoneName)
    if not zoneName then return end

    local entry = CustomerRegisterTargets[zoneName]
    if Config.Target == "ox_target" then
        local id = entry
        if type(entry) == "table" then
            id = entry.id
        end

        if id ~= nil then
            pcall(function()
                exports.ox_target:removeZone(id)
            end)
        end
    else
        pcall(function()
            exports[Config.Target]:RemoveZone(zoneName)
        end)
    end

    CustomerRegisterTargets[zoneName] = nil
end


local function PugClearCustomerRegisterZones(jobName)
    local toRemove = {}
    local prefixStr = jobName and tostring(jobName) or nil

    for zoneName, entry in pairs(CustomerRegisterTargets) do
        if not prefixStr then
            toRemove[#toRemove + 1] = zoneName
        else
            if type(entry) == "table" then
                if tostring(entry.job or "") == prefixStr then
                    toRemove[#toRemove + 1] = zoneName
                end
            else
                if tostring(zoneName):find("^" .. prefixStr) then
                    toRemove[#toRemove + 1] = zoneName
                end
            end
        end
    end

    for _, zoneName in ipairs(toRemove) do
        PugRemoveCustomerRegisterZone(zoneName)
    end
end

RegisterNetEvent("Pug:Client:CreateCustomerRegisters", function(Job, Amount, src, Currency, Business, InvoiceId)
    local jobName = PugGetBusinessJob(Business, Job)
    if not jobName or tostring(jobName) ~= tostring(Job) then return end

    local registers = PugDecodeJsonTable(Business and (Business.registers or Business["registers"]))
    if not registers then
        if Config.Debug then
            print("^1[Pug Business Creator]^0 Missing/invalid registers for customer payment targets (" .. tostring(jobName) .. ")")
        end
        return
    end

    PugClearCustomerRegisterZones(jobName)
    Wait(50)

    for idx, reg in pairs(registers) do
        local info = reg
        if info and info.Target then
            local zoneName = tostring(jobName) .. tostring(idx) .. "registers2"
            PugRemoveCustomerRegisterZone(zoneName)

            local args = {
                Info = Business,
                Amount = tonumber(Amount) or 0,
                Source = src,
                Currency = Currency,
                InvoiceId = InvoiceId,
            }

            if Config.Target == "ox_target" then
                local zoneId = exports.ox_target:addSphereZone({
                    name = zoneName,
                    coords = vector3(info.Target.x, info.Target.y, info.Target.z),
                    radius = 0.45,
                    debug = Config.Debug,
                    options = {
                        {
                            name = zoneName,
                            type = "client",
                            event = "Pug:Client:DoBusinessCustomerRegisteranLogic",
                            args = args,
                            icon = "fa-solid fa-print",
                            label = (type(BusinessTranslate) == "function" and BusinessTranslate("PayAmount", tostring(Amount)) or ("Pay $" .. tostring(Amount))),
                            distance = 2.0
                        }
                    }
                })

                CustomerRegisterTargets[zoneName] = { id = zoneId, job = jobName }
            else
                exports[Config.Target]:AddBoxZone(zoneName, vector3(info.Target.x, info.Target.y, info.Target.z), 0.4, 0.4, {
                    name = zoneName,
                    heading = 35,
                    debugPoly = Config.Debug,
                    minZ = info.Target.z - 0.3,
                    maxZ = info.Target.z + 0.3,
                }, {
                    options = {
                        {
                            icon = "fa-solid fa-print",
                            label = (type(BusinessTranslate) == "function" and BusinessTranslate("PayAmount", tostring(Amount)) or ("Pay $" .. tostring(Amount))),
                            event = " ",
                            action = function()
                                TriggerEvent("Pug:Client:DoBusinessCustomerRegisteranLogic", { args = args })
                            end,
                        },
                    },
                    distance = 2.0
                })

                CustomerRegisterTargets[zoneName] = { id = zoneName, job = jobName }
            end
        end
    end
end)

RegisterNetEvent("Pug:Client:DoBusinessCustomerRegisteranLogic", function(Logic)
    local args = Logic and (Logic.args or Logic)
    if not args or not args.Currency or not args.Amount or not args.Source then
        return
    end

    Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:GetBalanceBusinessCreator", function(result)
        if result then
            TriggerServerEvent("Pug:server:RemoveAllBuinessRegistersForEveryone", { args = args })
        end
    end, args.Currency, args.Amount, args.Source, args.InvoiceId)
end)

RegisterNetEvent("Pug:Client:RemoveAllBuinessRegistersForEveryone", function(Logic)
    local args = Logic and (Logic.args or Logic)
    local business = args and args.Info or nil
    local fallbackJob = args and (args.Job or args.job) or nil
    local jobName = PugGetBusinessJob(business, fallbackJob)

    if business and jobName then
        local registers = PugDecodeJsonTable(business.registers or business["registers"])
        if registers then
            for idx, _ in pairs(registers) do
                local zoneName = tostring(jobName) .. tostring(idx) .. "registers2"
                PugRemoveCustomerRegisterZone(zoneName)
            end
        end

        -- Safety: some target libs can lose overlapping zones after a pay-zone add/remove cycle.
        CreateThread(function()
            Wait(250)
            TriggerEvent("Pug:client:CreateAllTargetsregisters", business, true)
        end)
    end

    if jobName then
        PugClearCustomerRegisterZones(jobName)
    end
end)
