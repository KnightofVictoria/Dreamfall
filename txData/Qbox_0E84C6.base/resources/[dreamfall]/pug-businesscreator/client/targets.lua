local RegisterTargets = {}
local TrashCanTargets = {}
local TrayTargets = {}
local StorageTargets = {}
local SeatsTargets = {}
local DutyTargets = {}
local BossMenuTargets = {}
local LockerTargets = {}
local CookStationTargets = {}
local CookStationPresetProps = {}
local BlipIconDatas = {}
local BusinesBlips = {}
local AnimationTargets = {}
local PropPlacements = {}
local WhiteboardTexture = {}
local ZoneLocations = {}
local PedPlacements = {} 
local SupplyTargets = {}
local ItemsTargets = {}
local GarageTargets = {}
local ClothingTargets = {}
local StockingTargets = {}
local OrderTargets = {}
local CustomerOrderTargets = {}
local BusinessOrderPickups = {}
BusinessOrderPickupCollecting = BusinessOrderPickupCollecting or {}
NPCOrderTargets = NPCOrderTargets or {}
BusinessNPCOrderDeliveries = BusinessNPCOrderDeliveries or {}
BusinessNPCOrderDeliveryBusy = BusinessNPCOrderDeliveryBusy or {}
local ElevatorTargets = {}
local ElevatorCacheByJob = {} -- [job] = { entries = {}, groups = {} }

local ApplicationTargets = {}
local MenuimageTargets = {}
local BuyBusinessTargets = {}
local AdvertiseBoardTargets = {}
local AdvertiseBoardBoards = {}
local AdvertiseBoardDuis = {}
local AdvertiseBoardMouseActive = false

function PugLang(key, ...)
    if type(BusinessTranslate) == "function" then
        return BusinessTranslate(key, ...)
    end
    return tostring(key or "")
end

local ActiveBusinessApplicationQuiz = nil
local ActiveBusinessItemCreator = nil
local ActiveBusinessItemIngredients = nil
local ActiveBossMenuAnimationToken = 0
PugTargets_BusinessRegisterAnimationToken = PugTargets_BusinessRegisterAnimationToken or 0
local ActiveBusinessOrdersInfo = nil
local ActiveBurgerAssembly = nil
local PugBurgerAssemblyFinish

local function PugBusinessCreatorUiTranslationConfig()
    return Config.BusinessCreatorUiTranslation or { Enabled = true, DefaultLanguage = "en" }
end

local function PugTargets_StopFeatureAnimation(info)
    if type(info) ~= "table" or type(info.Animation) ~= "table" then
        DestroyAllProps()
        return
    end

    if info.Animation.IsScenario then
        ClearPedTasksImmediately(PlayerPedId())
    elseif info.Animation.AnimDict and info.Animation.AnimAction then
        StopAnimTask(PlayerPedId(), info.Animation.AnimDict, info.Animation.AnimAction, 1.0)
    end

    DestroyAllProps()
end

local function PugTargets_WatchBossMenuFocus(info)
    ActiveBossMenuAnimationToken = ActiveBossMenuAnimationToken + 1
    local token = ActiveBossMenuAnimationToken

    CreateThread(function()
        local sawFocus = false
        local checks = 0

        while token == ActiveBossMenuAnimationToken do
            Wait(700)
            checks = checks + 1

            local focused = false
            if IsNuiFocused then
                focused = IsNuiFocused()
            end

            if focused then
                sawFocus = true
            end

            if (sawFocus and not focused) or (not sawFocus and checks >= 2) then
                break
            end
        end

        if token == ActiveBossMenuAnimationToken then
            PugTargets_StopFeatureAnimation(info)
        end
    end)
end

function PugTargets_BusinessRegisterUiActive()
    local active = false
    if type(PugBusinessRegister_IsUiActive) == "function" then
        active = PugBusinessRegister_IsUiActive() == true
    elseif IsNuiFocused then
        active = IsNuiFocused() == true
    end

    if active and type(PugBusinessRegister_IsUiOpen) == "function" and PugBusinessRegister_IsUiOpen() == true and IsNuiFocused and not IsNuiFocused() then
        active = false
    end

    return active
end

function PugTargets_WatchBusinessRegisterFocus(info)
    PugTargets_BusinessRegisterAnimationToken = PugTargets_BusinessRegisterAnimationToken + 1
    local token = PugTargets_BusinessRegisterAnimationToken

    CreateThread(function()
        while token == PugTargets_BusinessRegisterAnimationToken and PugTargets_BusinessRegisterUiActive() do
            Wait(650)
            if not PugTargets_BusinessRegisterUiActive() then
                break
            end

            if type(info) == "table"
                and type(info.Animation) == "table"
                and not info.Animation.IsScenario
                and info.Animation.AnimDict
                and info.Animation.AnimAction
                and not IsEntityPlayingAnim(PlayerPedId(), info.Animation.AnimDict, info.Animation.AnimAction, 3)
            then
                loadAnimDict(info.Animation.AnimDict)
                PlayAnimation(info.Animation.AnimDict, info.Animation.AnimAction)
            end
        end

        if token == PugTargets_BusinessRegisterAnimationToken then
            PugTargets_StopFeatureAnimation(info)
        end
    end)
end

local function PugFinishBusinessApplicationQuiz(result)
    if ActiveBusinessApplicationQuiz then
        ActiveBusinessApplicationQuiz.result = result or {}
        ActiveBusinessApplicationQuiz.finished = true
    end
    SetNuiFocus(false, false)
end

RegisterNUICallback('BusinessApplicationQuizResult', function(data, cb)
    PugFinishBusinessApplicationQuiz(data)
    if cb then cb({ ok = true }) end
end)

local function PugFinishBusinessItemCreator(result)
    if ActiveBusinessItemCreator then
        ActiveBusinessItemCreator.result = result or {}
        ActiveBusinessItemCreator.finished = true
    end
    SetNuiFocus(false, false)
end

RegisterNUICallback('BusinessItemCreatorResult', function(data, cb)
    PugFinishBusinessItemCreator(data)
    if cb then cb({ ok = true }) end
end)

local function PugFinishBusinessItemIngredients(result)
    if ActiveBusinessItemIngredients then
        ActiveBusinessItemIngredients.result = result or {}
        ActiveBusinessItemIngredients.finished = true
    end
    SetNuiFocus(false, false)
end

RegisterNUICallback('BusinessItemIngredientsResult', function(data, cb)
    PugFinishBusinessItemIngredients(data)
    if cb then cb({ ok = true }) end
end)

local function PugOpenBusinessItemCreator(payload)
    ActiveBusinessItemCreator = {
        finished = false,
        result = nil,
    }

    payload = payload or {}
    payload.uiTranslation = payload.uiTranslation or PugBusinessCreatorUiTranslationConfig()

    SetNuiFocus(true, true)
    SendNUIMessage(payload)

    while ActiveBusinessItemCreator and not ActiveBusinessItemCreator.finished do
        Wait(100)
    end

    local result = ActiveBusinessItemCreator and ActiveBusinessItemCreator.result or { cancelled = true }
    ActiveBusinessItemCreator = nil

    SetNuiFocus(false, false)
    SendNUIMessage({
        type = "showItemCreator",
        action = "close",
    })

    if result and result.cancelled then
        return nil
    end

    return result
end

local function PugOpenBusinessItemIngredients(payload)
    ActiveBusinessItemIngredients = {
        finished = false,
        result = nil,
    }

    payload = payload or {}
    payload.uiTranslation = payload.uiTranslation or PugBusinessCreatorUiTranslationConfig()

    SetNuiFocus(true, true)
    SendNUIMessage(payload)

    while ActiveBusinessItemIngredients and not ActiveBusinessItemIngredients.finished do
        Wait(100)
    end

    local result = ActiveBusinessItemIngredients and ActiveBusinessItemIngredients.result or { cancelled = true }
    ActiveBusinessItemIngredients = nil

    SetNuiFocus(false, false)
    SendNUIMessage({
        type = "showItemIngredients",
        action = "close",
    })

    if result and result.cancelled then
        return nil
    end

    return result
end

local function PugGetApplicationQuestionType(question)
    local qType = tostring((question and (question.type or question.QuestionType or question.questionType)) or "choice"):lower()
    if qType == "text" or qType == "paragraph" or qType == "written" or qType == "response" then
        return "text"
    end
    return "choice"
end

local function PugApplicationQuestionTypeLabel(question)
    return PugGetApplicationQuestionType(question) == "text" and PugLang("WrittenResponse") or PugLang("MultipleChoice")
end

local function PugDefaultApplicationQuestion(qType, questionText)
    qType = qType == "text" and "text" or "choice"

    if qType == "text" then
        return {
            type = "text",
            question = questionText or PugLang("NewWrittenResponseQuestion"),
            answers = {},
        }
    end

    return {
        type = "choice",
        question = questionText or PugLang("NewMultipleChoiceQuestion"),
        answers = { a = PugLang("AnswerA"), b = PugLang("AnswerB"), c = PugLang("AnswerC"), d = PugLang("AnswerD"), correct = 'a' },
    }
end

local function PugEnsureApplicationChoiceAnswers(question)
    if type(question.answers) ~= "table" then
        question.answers = {}
    end
    question.answers.a = question.answers.a or "Answer A"
    question.answers.b = question.answers.b or "Answer B"
    question.answers.c = question.answers.c or "Answer C"
    question.answers.d = question.answers.d or "Answer D"
    question.answers.correct = question.answers.correct or "a"
end

local function PugBuildApplicationQuizQuestions(questions)
    local generatedQuestions = {}
    local answerOrder = { "a", "b", "c", "d" }

    for i, question in ipairs(questions or {}) do
        local questionType = PugGetApplicationQuestionType(question)
        local answers = {}
        local seenAnswers = {}
        local sourceAnswers = question.answers or {}

        if questionType == "choice" then
            for _, key in ipairs(answerOrder) do
                local value = sourceAnswers[key]
                if value ~= nil and tostring(value) ~= "" then
                    answers[#answers + 1] = {
                        id = key,
                        answer = tostring(value),
                    }
                    seenAnswers[key] = true
                end
            end

            for key, value in pairs(sourceAnswers) do
                if key ~= "correct" and not seenAnswers[key] and value ~= nil and tostring(value) ~= "" then
                    answers[#answers + 1] = {
                        id = tostring(key),
                        answer = tostring(value),
                    }
                end
            end
        end

        if questionType == "text" or #answers > 0 then
            generatedQuestions[#generatedQuestions + 1] = {
                id = i,
                type = questionType,
                question = tostring(question.question or ("Question " .. i)),
                answers = answers,
                correct = tostring(sourceAnswers.correct or ""),
            }
        end
    end

    return generatedQuestions
end

local function PugStartBusinessApplicationQuiz(home, questions)
    if ActiveBusinessApplicationQuiz then
        BusinessNotify("An application is already open.", "error")
        return nil
    end

    local nuiQuestions = {}
    for _, question in ipairs(questions or {}) do
        local answers = {}
        for _, answer in ipairs(question.answers or {}) do
            answers[#answers + 1] = {
                id = answer.id,
                answer = answer.answer,
            }
        end

        nuiQuestions[#nuiQuestions + 1] = {
            id = question.id,
            type = question.type,
            question = question.question,
            answers = answers,
        }
    end

    ActiveBusinessApplicationQuiz = {
        finished = false,
        result = nil,
    }

    SetNuiFocus(true, true)
    SendNUIMessage({
        type = "showApplicationQuiz",
        home = home,
        questions = nuiQuestions,
        uiTranslation = PugBusinessCreatorUiTranslationConfig(),
    })

    while ActiveBusinessApplicationQuiz and not ActiveBusinessApplicationQuiz.finished do
        Wait(100)
    end

    local result = ActiveBusinessApplicationQuiz and ActiveBusinessApplicationQuiz.result or nil
    ActiveBusinessApplicationQuiz = nil
    SetNuiFocus(false, false)
    return result
end

local function PugGetApplicationQuizScore(questions, answers)
    local correct = 0
    answers = answers or {}

    for _, question in ipairs(questions or {}) do
        local selected = answers[tostring(question.id)] or answers[question.id]
        if question.type == "choice" and tostring(selected or "") == tostring(question.correct or "") then
            correct = correct + 1
        end
    end

    return correct
end

local function PugCountApplicationQuestionTypes(questions)
    local choices, written = 0, 0
    for _, question in ipairs(questions or {}) do
        if question.type == "text" then
            written = written + 1
        else
            choices = choices + 1
        end
    end
    return choices, written
end

local function PugBuildApplicationResponses(questions, answers)
    local responses = {}
    answers = answers or {}

    for index, question in ipairs(questions or {}) do
        local rawAnswer = answers[tostring(question.id)] or answers[question.id]
        local response = {
            index = index,
            question = question.question,
            type = question.type,
            answer = tostring(rawAnswer or ""),
        }

        if question.type == "choice" then
            for _, option in ipairs(question.answers or {}) do
                if tostring(option.id) == tostring(rawAnswer or "") then
                    response.answerLabel = option.answer
                    break
                end
            end
            response.correctAnswer = question.correct
            response.isCorrect = tostring(rawAnswer or "") == tostring(question.correct or "")
        end

        responses[#responses + 1] = response
    end

    return responses
end

local function PugApplicationResultSummary(application)
    if not application then return "No application data" end
    local results = application.results or {}
    local summary = "Status: " .. tostring(application.status or "Pending Review")
    local scored = tonumber(results.questions) or 0
    local total = tonumber(results.totalQuestions) or scored
    local written = tonumber(results.written) or 0

    if scored > 0 then
        summary = summary .. " | Score: " .. tostring(results.correct or 0) .. "/" .. tostring(scored)
    end

    if written > 0 then
        summary = summary .. " | Written: " .. tostring(written)
    end

    if total > 0 and total ~= scored then
        summary = summary .. " | Total: " .. tostring(total)
    end

    return summary
end

local function PugApplicationResponseSummary(response)
    if not response then return "No response" end
    local answer = response.answerLabel or response.answer or "No answer"
    if tostring(answer) == "" then answer = "No answer" end

    if response.type == "choice" then
        local result = response.isCorrect and "Correct" or "Incorrect"
        return tostring(answer) .. " | " .. result
    end

    return tostring(answer)
end



--========================
-- Seat occupancy + return
--========================
local PugSeatState -- { seatId, returnCoords, returnHeading }
local PUG_SEAT_SCENARIO = "PROP_HUMAN_SEAT_CHAIR_MP_PLAYER"
local PUG_SEAT_SCENARIOS = {
    PUG_SEAT_SCENARIO,
    -- "PROP_HUMAN_SEAT_ARMCHAIR",
    -- "PROP_HUMAN_SEAT_BENCH",
}

local function PugSeat_ClearTasks(ped)
    if Config.InventoryType == "qs-inventory" then
        ClearPedTasksImmediately(ped)
    else
        ClearPedTasks(ped)
    end
end

local function PugSeat_CurrentScenario()
    if not PugSeatState then return PUG_SEAT_SCENARIO end
    local index = tonumber(PugSeatState.scenarioIndex) or 1
    return PUG_SEAT_SCENARIOS[index] or PUG_SEAT_SCENARIO
end

local function PugSeat_PlayScenario(index)
    if not PugSeatState then return end

    local count = #PUG_SEAT_SCENARIOS
    index = math.floor(tonumber(index) or tonumber(PugSeatState.scenarioIndex) or 1)
    if count > 0 then
        index = ((index - 1) % count) + 1
    else
        index = 1
    end

    local scenario = PUG_SEAT_SCENARIOS[index] or PUG_SEAT_SCENARIO
    local ped = PlayerPedId()
    if not DoesEntityExist(ped) or IsEntityDead(ped) then return end

    PugSeatState.scenarioIndex = index
    PugSeatState.scenario = scenario
    PugSeatState.switchingUntil = GetGameTimer() + 1500

    ClearPedTasksImmediately(ped)

    if PugSeatState.teleportToAnim ~= false and PugSeatState.seatCoords then
        local seatCoords = PugSeatState.seatCoords
        local heading = tonumber(PugSeatState.seatHeading) or 0.0
        SetEntityHeading(ped, heading)
        TaskStartScenarioAtPosition(ped, scenario, seatCoords.x, seatCoords.y, seatCoords.z - 0.03, heading, 0, 1, true)
    else
        TaskStartScenarioInPlace(ped, scenario, 0, true)
    end
end

local function PugSeat_Cycle(delta)
    if not PugSeatState then return end
    local now = GetGameTimer()
    if now < (PugSeatState.nextCycleAt or 0) then return end
    PugSeatState.nextCycleAt = now + 350
    PugSeat_PlayScenario((tonumber(PugSeatState.scenarioIndex) or 1) + (tonumber(delta) or 1))
end

local function PugSeat_Release(teleportBack)
    if not PugSeatState then return end

    local seatId = PugSeatState.seatId
    local returnCoords = PugSeatState.returnCoords
    local returnHeading = PugSeatState.returnHeading
    PugSeatState = nil

    if seatId then
        TriggerServerEvent("Pug:server:BusinessSeats:Release", seatId)
    end

    if not teleportBack or not returnCoords then return end

    local ped = PlayerPedId()
    if not DoesEntityExist(ped) or IsEntityDead(ped) then return end

    PugSeat_ClearTasks(ped)
    SetEntityCoords(ped, returnCoords.x, returnCoords.y, returnCoords.z-1, false, false, false, false)
    if returnHeading ~= nil then
        SetEntityHeading(ped, returnHeading + 0.0)
    end
end

local function PugSeat_StartMonitor(seatId)
    CreateThread(function()
        local ped = PlayerPedId()
        local startedAt = GetGameTimer()

        while PugSeatState and PugSeatState.seatId == seatId and not IsPedUsingScenario(ped, PugSeat_CurrentScenario()) do
            if GetGameTimer() - startedAt > 12000 then
                break
            end
            Wait(200)
            ped = PlayerPedId()
        end

        while PugSeatState and PugSeatState.seatId == seatId do
            Wait(0)
            ped = PlayerPedId()

            if not DoesEntityExist(ped) or IsEntityDead(ped) then
                PugSeat_Release(false)
                break
            end

            if IsControlJustPressed(0, 15) or IsControlJustPressed(0, 173) then
                PugSeat_Cycle(1)
			elseif IsControlJustPressed(0, 14) or IsControlJustPressed(0, 172) then
				PugSeat_Cycle(-1)
			end

			local seatState = PugSeatState
			if not seatState or seatState.seatId ~= seatId then
				break
			end

			if not IsPedUsingScenario(ped, PugSeat_CurrentScenario()) and GetGameTimer() > (seatState.switchingUntil or 0) then
				PugSeat_Release(true)
				break
			end
		end
	end)
end

AddEventHandler("onResourceStop", function(res)
    if res ~= GetCurrentResourceName() then return end
    PugSeat_Release(false)
end)

--========================
-- Target bridge + helpers
--========================

if not PugTargets_Decode then
    function PugTargets_Decode(v)
        if type(v) == "string" then
            local ok, decoded = pcall(json.decode, v)
            if ok and type(decoded) == "table" then return decoded end
            return nil
        end
        if type(v) == "table" then return v end
        return nil
    end
end

local PugTargetFrameOps = 0
local function PugTargets_Yield(every)
    every = tonumber(every) or 2
    if every <= 1 then
        Wait(0)
        return
    end

    PugTargetFrameOps = PugTargetFrameOps + 1
    if PugTargetFrameOps >= every then
        PugTargetFrameOps = 0
        Wait(0)
    end
end

local function PugTargets_RemoveBusinessZone(zoneName)
    if zoneName == nil then return end
    local zone = ZoneLocations[zoneName]
    if type(zone) == "table" then
        if type(zone.remove) == "function" then
            pcall(function() zone:remove() end)
        elseif type(zone.destroy) == "function" then
            pcall(function() zone:destroy() end)
        end
    end
    ZoneLocations[zoneName] = nil
    PugTargets_Yield(1)
end

local function PugTargets_PolyPoints(points, z)
    local out = {}
    if type(points) ~= "table" then return out end

    for _, point in ipairs(points) do
        if type(point) == "vector3" then
            out[#out + 1] = vec3(point.x, point.y, z or point.z)
        elseif type(point) == "table" and point.x and point.y then
            out[#out + 1] = vec3(tonumber(point.x) or 0.0, tonumber(point.y) or 0.0, z or tonumber(point.z) or 0.0)
        end
    end

    return out
end

local function PugTargets_NormalizeRadius(radius)
    radius = tonumber(radius)
    if not radius or radius <= 0 then return nil end

    -- Existing saves may contain the old 1.5 default. Treat that as unset so
    -- old placed targets shrink to the new default without manual edits.
    if radius >= 1.4 and radius <= 1.6 then return nil end

    return radius
end

local function PugTargets_SeatCoords(info)
    if type(info) ~= "table" then return nil end

    local target = info.Target
    local pedCoords = info.PedCoords
    if type(target) == "table" and target.x and target.y and target.z then
        return target
    end

    if type(pedCoords) == "table" and pedCoords.x and pedCoords.y and pedCoords.z then
        return pedCoords
    end

    return nil
end

if not PugTargets_NormalizeEventData then
    function PugTargets_NormalizeEventData(data)
        if type(data) ~= "table" then return { args = {} } end
        if data.args == nil and (data.Info ~= nil or data.Name ~= nil or data.EntryIndex ~= nil or data.zone ~= nil) then
            return { args = data }
        end
        data.args = data.args or {}
        return data
    end
end

if not PugTargets_ClearByJob then
    function PugTargets_ClearByJob(tbl, job)
        if type(tbl) ~= "table" then return end
        local jobKey = tostring(job or ""):lower()
        if jobKey == "" then return end
        for name, entry in pairs(tbl) do
            local entryJob = type(entry) == "table" and tostring(entry.job or entry.Business or ""):lower() or ""
            -- Only fall back to the name when the entry has no job saved on it.
            -- Otherwise clearing "cliff" also removed every target of "cliffbar".
            local nameHasJob = entryJob == "" and string.find(tostring(name):lower(), jobKey, 1, true) ~= nil

            if entryJob == jobKey or nameHasJob then
                PugRemoveTargetZone(type(entry) == "table" and (entry.id or name) or name)
                tbl[name] = nil
            end
        end
    end
end

if not PugAddTargetZone then
    function PugAddTargetZone(name, data)
        if not name then return nil end
        data = data or {}

        local shape = data.shape or (Config.Target == "ox_target" and "sphere" or "box")
        local coords = data.coords
        local distance = data.distance or 2.0
        local debug = data.debug or false
        local defaultRadius = tonumber(Config and Config.DefaultTargetRadius) or 0.55
        local explicitSize = data.size or (data.length and data.width and vec3(data.length, data.width, data.height or 2.0)) or nil
        local radius = tonumber(data.radius) or tonumber(data.sphereRadius)
        if not radius and explicitSize then
            radius = math.max(0.25, math.min(tonumber(explicitSize.x) or defaultRadius, tonumber(explicitSize.y) or defaultRadius) * 0.5)
        end
        radius = radius or defaultRadius

        local options = data.options or data
        if type(options) ~= "table" then options = {} end

        if Config.Target == "ox_target" then
            for _, option in ipairs(options) do
                option.args = option.args or {}
                option.args.zone = name
            end

            local zoneId = exports.ox_target:addSphereZone({
                name = name,
                coords = coords,
                radius = radius,
                debug = debug,
                options = options
            })

            PugTargets_Yield(1)
            return zoneId
        end

        for _, option in ipairs(options) do
            if not option.action then
                option.action = function()
                    local args = option.args or {}
                    args.zone = name
                    TriggerEvent(option.event, { args = args })
                end
            end
        end

        if shape == "sphere" then
            local r = radius
            data.size = data.size or vec3(r * 2.0, r * 2.0, (data.height or 0.8))
        end

        local size = data.size or vec3(2.0, 2.0, 2.0)
        exports[Config.Target]:AddBoxZone(
            name,
            coords,
            size.x,
            size.y,
            {
                name = name,
                heading = data.rotation or data.heading or 0.0,
                minZ = data.minZ,
                maxZ = data.maxZ,
                debugPoly = debug
            },
            {
                options = options,
                distance = distance
            }
        )

        PugTargets_Yield(1)
        return name
    end
end

if not PugRemoveTargetZone then
    function PugRemoveTargetZone(idOrName)
        if not idOrName then return end
        if Config.Target == "ox_target" then
            local ok, err = pcall(function()
                exports.ox_target:removeZone(idOrName)
            end)
            if not ok and Config.Debug then
                print(("[pug-businesscreator] Failed to remove ox_target zone %s: %s"):format(tostring(idOrName), tostring(err)))
            end
        else
            local ok, err = pcall(function()
                exports[Config.Target]:RemoveZone(idOrName)
            end)
            if not ok and Config.Debug then
                print(("[pug-businesscreator] Failed to remove target zone %s: %s"):format(tostring(idOrName), tostring(err)))
            end
        end
        PugTargets_Yield(1)
    end
end

if not PugAddTargetEntity then
    function PugAddTargetEntity(entity, options, distance)
        if not entity or entity == 0 or not DoesEntityExist(entity) then return nil end
        options = type(options) == "table" and options or {}

        if Config.Target == "ox_target" then
            exports.ox_target:addLocalEntity(entity, options)
        else
            for _, option in ipairs(options) do
                if not option.action and option.event then
                    option.action = function()
                        TriggerEvent(option.event, { args = option.args or {} })
                    end
                end
            end
            exports[Config.Target]:AddTargetEntity(entity, {
                options = options,
                distance = distance or 2.0
            })
        end

        PugTargets_Yield(1)
        return entity
    end
end

if not PugRemoveTargetEntity then
    function PugRemoveTargetEntity(entity, optionNames)
        if not entity or entity == 0 then return end

        if Config.Target == "ox_target" then
            pcall(function()
                exports.ox_target:removeLocalEntity(entity, optionNames)
            end)
        else
            pcall(function()
                exports[Config.Target]:RemoveTargetEntity(entity)
            end)
        end

        PugTargets_Yield(1)
    end
end

---------- [FUNCTIONS] ----------


local function PugTargets_ApplyHeading(info)
	if type(info) ~= "table" then return end

	local ped = PlayerPedId()
	local h = info.Heading
	if h ~= nil then
		h = tonumber(h) or 0.0
		TaskAchieveHeading(ped, h, 800)
		Wait(800)
		SetEntityHeading(ped, h)
		return
	end

	if info.Target and info.Target.x and info.Target.y and info.Target.z then
		TaskTurnPedToFaceCoord(ped, vector3(info.Target.x, info.Target.y, info.Target.z))
		Wait(800)
	end
end

local function PugTargets_MovePlayerToInfo(info)
	if type(info) ~= "table" or info.PedCoords == nil or info.TeleportToAnim == false then
		return
	end

	local ped = PlayerPedId()
	local pc = info.PedCoords
	if type(pc) ~= "table" or pc.x == nil or pc.y == nil or pc.z == nil then
		return
	end

	if Config.HavePlayersWalkToTarget then
		TaskGoStraightToCoord(ped, pc.x, pc.y, pc.z, 1.0, 20000, 40000.0, 0.5)
		local Count = 0
		while #(GetEntityCoords(ped) - vector3(pc.x, pc.y, pc.z)) >= 1.1 do
			Count = Count + 1
			Wait(500)
			if Count >= 4 then return end
		end
		PugTargets_ApplyHeading(info)
	else
		SetEntityCoords(ped, vector3(pc.x, pc.y, pc.z))
		if info.Heading ~= nil then
			SetEntityHeading(ped, tonumber(info.Heading) or 0.0)
		else
			PugTargets_ApplyHeading(info)
		end
	end
end

local function PugTargets_EntryIndex(info)
    if type(info) ~= "table" then return nil end
    return tonumber(info.EntryIndex or info.FeatureEntryIndex or info._EntryIndex or info.CookStationEntryIndex)
end

local function PugTargets_GetLatestCookStationData(info)
	local fallback = (type(info) == "table" and type(info.CookStationData) == "table") and info.CookStationData or {}
	if type(info) ~= "table" then
		return fallback
	end

	local job = info.Business or info.job or info.Job
	if type(job) ~= "string" or job == "" then
		return fallback
	end

	local entryIndex = PugTargets_EntryIndex(info)
	if entryIndex == nil and (type(info.Target) ~= "table" or info.Target.x == nil or info.Target.y == nil or info.Target.z == nil) then
		return fallback
	end

	local done, out = false, nil
	if Config.FrameworkFunctions and Config.FrameworkFunctions.TriggerCallback then
		Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:GetCookStationRecipes", function(data)
			out = data
			done = true
		end, job, info.Target, entryIndex)

		local timeout = GetGameTimer() + 2500
		while not done and GetGameTimer() < timeout do
			Wait(1)
		end
	end

	if type(out) == "table" then
		return out
	end

	return fallback
end

local function PugTargets_DeleteEntity(ent)
    if ent and ent ~= 0 and DoesEntityExist(ent) then
        if Config.Target == "ox_target" then
            pcall(function()
                exports.ox_target:removeLocalEntity(ent)
            end)
        end
        TriggerEvent("FullyDeleteBusinessEntity", ent, true)
        PugTargets_Yield(1)
    end
end

local function PugBurgerAssemblyVec3(raw)
    if type(raw) == "vector3" then
        return vector3(raw.x + 0.0, raw.y + 0.0, raw.z + 0.0)
    end

    if type(raw) == "table" and raw.x and raw.y and raw.z then
        return vector3((tonumber(raw.x) or 0.0) + 0.0, (tonumber(raw.y) or 0.0) + 0.0, (tonumber(raw.z) or 0.0) + 0.0)
    end

    return nil
end

local function PugBurgerAssemblyBaseCoords(data)
    if type(data) ~= "table" then return GetEntityCoords(PlayerPedId()) end
    return PugBurgerAssemblyVec3(data.CookStationPresetCoords)
        or PugBurgerAssemblyVec3(data.CookStationTarget)
        or PugBurgerAssemblyVec3(data.Target)
        or GetEntityCoords(PlayerPedId())
end

local function PugBurgerAssemblyLabel(itemName)
    local fallback = tostring(itemName or "Ingredient")
    if type(GetItemsInformation) ~= "function" then return fallback end

    local ok, imageOrLabel, itemLabel = pcall(GetItemsInformation, itemName, true)
    if ok then
        if type(itemLabel) == "string" and itemLabel ~= "" then return itemLabel end
        if type(imageOrLabel) == "string" and imageOrLabel ~= "" then return imageOrLabel end
    end

    return fallback
end

local function PugBurgerAssemblyIngredientKind(itemName, label)
    local text = (tostring(itemName or "") .. " " .. tostring(label or "")):lower()
    if text:find("bun", 1, true) or text:find("bread", 1, true) then return "bun" end
    if text:find("patty", 1, true) or text:find("meat", 1, true) or text:find("beef", 1, true) or text:find("burger", 1, true) then return "patty" end
    if text:find("cheese", 1, true) then return "cheese" end
    if text:find("lettuce", 1, true) or text:find("salad", 1, true) then return "lettuce" end
    if text:find("tomato", 1, true) then return "tomato" end
    if text:find("onion", 1, true) then return "onion" end
    if text:find("pickle", 1, true) then return "pickle" end
    return "ingredient"
end

local function PugBurgerAssemblyParseIngredients(data)
    local out = {}
    local raw = tostring((type(data) == "table" and data.ItemsToRemove) or "")

    for entry in raw:gmatch("[^,]+") do
        local quantity, itemName = entry:match("^%s*(%d+)x%s*(.-)%s*$")
        quantity = tonumber(quantity)
        if quantity and itemName and itemName ~= "" then
            local label = PugBurgerAssemblyLabel(itemName)
            out[#out + 1] = {
                id = "ingredient_" .. tostring(#out + 1),
                item = tostring(itemName),
                label = label,
                amount = quantity,
                kind = PugBurgerAssemblyIngredientKind(itemName, label),
            }
        end
    end

    return out
end

local function PugBurgerAssemblyShouldRun(data)
    if type(data) ~= "table" or data.BurgerAssemblyComplete then return false end
    local preset = tostring(data.CookStationPreset or ""):lower()
    return preset == "burger" or preset == "burger_assembly" or preset == "burgerassembly"
end

function PugFriesAssemblyLayoutHasFries(layout)
    if type(layout) ~= "table" then return false end

    local hasFries = false
    local hasContainer = false

    local function checkModel(modelName)
        if type(modelName) == "table" then
            for _, candidate in pairs(modelName) do
                checkModel(candidate)
            end
            return
        end

        local model = tostring(modelName or ""):lower()
        if model == "french_fries" or model == "french_fries_in_container" then
            hasFries = true
        elseif model == "french_fry_container" then
            hasContainer = true
        end
    end

    for _, entry in pairs(layout) do
        if type(entry) == "table" then
            checkModel(entry.model or entry.Model)
        end
    end

    return hasFries and hasContainer
end

function PugFriesAssemblyShouldRun(data)
    if type(data) ~= "table" or data.FriesAssemblyComplete or data.BurgerAssemblyComplete then return false end

    local preset = tostring(data.CookStationPreset or ""):lower()
    if preset == "fries" or preset == "fries_assembly" or preset == "fry_assembly" or preset == "french_fries" then
        return true
    end

    local isNuggetsFriesPreset = preset == "nuggets_fries" or preset == "nuggetsfries" or preset == "fries_nuggets"
    if not isNuggetsFriesPreset and not PugFriesAssemblyLayoutHasFries(data.CookStationPresetLayout) then
        return false
    end

    local text = (
        tostring(data.Item or "") .. " " ..
        tostring(data.Label or "") .. " " ..
        tostring(PugBurgerAssemblyLabel(data.Item) or "")
    ):lower()

    local hasFriesText = text:find("fries", 1, true) ~= nil
        or text:find("french_fry", 1, true) ~= nil
        or text:find("french fry", 1, true) ~= nil
        or text:find("fry", 1, true) ~= nil

    if not hasFriesText and (text:find("nugget", 1, true) or text:find("chicken_nugget", 1, true)) then
        return false
    end

    return hasFriesText or isNuggetsFriesPreset
end

function PugNuggetsAssemblyShouldRun(data)
    if type(data) ~= "table" or data.NuggetsAssemblyComplete or data.BurgerAssemblyComplete then return false end

    local preset = tostring(data.CookStationPreset or ""):lower()
    local presetWantsNuggets = preset == "nuggets"
        or preset == "chicken_nuggets"
        or preset == "nuggets_assembly"
        or preset == "chicken_nugget"
    local mixedNuggetsPreset = preset == "nuggets_fries" or preset == "nuggetsfries"

    local text = (
        tostring(data.Item or "") .. " " ..
        tostring(data.Label or "") .. " " ..
        tostring(PugBurgerAssemblyLabel(data.Item) or "")
    ):lower()

    local hasNuggetText = text:find("nugget", 1, true) ~= nil
        or text:find("chicken_nugget", 1, true) ~= nil

    return hasNuggetText or presetWantsNuggets or (mixedNuggetsPreset and hasNuggetText)
end

function PugPizzaAssemblyLayoutHasPizza(layout)
    if type(layout) ~= "table" then return false end

    local hasPizza = false
    local hasPepperoni = false

    local function checkModel(modelName)
        if type(modelName) == "table" then
            for _, candidate in pairs(modelName) do
                checkModel(candidate)
            end
            return
        end

        local model = tostring(modelName or ""):lower()
        if model == "pizza_dough" then
            hasPizza = true
        elseif model == "pepperoni_slice" then
            hasPepperoni = true
        end
    end

    for _, entry in pairs(layout) do
        if type(entry) == "table" then
            checkModel(entry.model or entry.Model)
        end
    end

    return hasPizza and hasPepperoni
end

function PugPizzaAssemblyShouldRun(data)
    if type(data) ~= "table" or data.PizzaAssemblyComplete then return false end

    local preset = tostring(data.CookStationPreset or ""):lower()
    if preset == "pizza" or preset == "pizza_assembly" or preset == "pizzaassembly" then
        return true
    end

    return PugPizzaAssemblyLayoutHasPizza(data.CookStationPresetLayout)
end

function PugDrinkAssemblyLayoutHasDrink(layout)
    if type(layout) ~= "table" then return false end

    local hasCup = false
    local hasPour = false

    local function checkModel(modelName)
        if type(modelName) == "table" then
            for _, candidate in pairs(modelName) do
                checkModel(candidate)
            end
            return
        end

        if PugBurgerAssemblyLayoutModelMatches(modelName, { PUG_DRINK_ASSEMBLY_CUP_MODEL }) then
            hasCup = true
        elseif PugBurgerAssemblyLayoutModelMatches(modelName, { PUG_DRINK_ASSEMBLY_POUR_ONE_MODEL, PUG_DRINK_ASSEMBLY_POUR_TWO_MODEL }) then
            hasPour = true
        end
    end

    for _, entry in pairs(layout) do
        if type(entry) == "table" then
            checkModel(entry.model or entry.Model)
        end
    end

    return hasCup and hasPour
end

function PugDrinkAssemblyShouldRun(data)
    if type(data) ~= "table" or data.DrinkAssemblyComplete then return false end

    if PugDrinkAssemblyVariantKey and PugDrinkAssemblyVariantKey(data) then
        return true
    end

    return PugDrinkAssemblyLayoutHasDrink(data.CookStationPresetLayout)
end

function PugBaggedFoodAssemblyLayoutHasBag(layout)
    if type(layout) ~= "table" then return false end

    local hasBag = false
    local hasMealProp = false

    local function checkModel(modelName)
        if type(modelName) == "table" then
            for _, candidate in pairs(modelName) do
                checkModel(candidate)
            end
            return
        end

        local model = tostring(modelName or ""):lower()
        if model == "prop_food_bs_bag_03" or model == "prop_food_cb_bag_01" then
            hasBag = true
        elseif model == "prop_cs_burger_01" or model == "french_fries_in_container" or model == "apa_prop_cs_plastic_cup_01" then
            hasMealProp = true
        end
    end

    for _, entry in pairs(layout) do
        if type(entry) == "table" then
            checkModel(entry.model or entry.Model)
        end
    end

    return hasBag and hasMealProp
end

function PugBaggedFoodAssemblyShouldRun(data)
    if type(data) ~= "table" or data.BaggedFoodAssemblyComplete then return false end

    local preset = tostring(data.CookStationPreset or ""):lower()
    if preset == "bagged_food"
        or preset == "baggedfood"
        or preset == "bagged_food_assembly"
        or preset == "baggedfoodassembly"
        or preset == "boxed_food"
    then
        return true
    end

    return PugBaggedFoodAssemblyLayoutHasBag(data.CookStationPresetLayout)
end

local function PugFoodAssemblyRunInfo(data)
    if type(data) ~= "table" then return 1, 0, 1 end

    local required = math.floor(tonumber(data.AssemblyRequired or data.CraftRuns or data.RequestedCraftAmount) or 1)
    if required < 1 then required = 1 end

    local completed = math.floor(tonumber(data.AssemblyCompleted) or 0)
    if completed < 0 then completed = 0 end
    if completed >= required then completed = required - 1 end

    return required, completed, completed + 1
end

local function PugFoodAssemblyTitle(baseTitle, data)
    local required, _, current = PugFoodAssemblyRunInfo(data)
    if required > 1 then
        return ("%s %d/%d"):format(baseTitle, current, required)
    end
    return baseTitle
end

PugFoodSortAssemblyCamera = PugFoodSortAssemblyCamera or nil

function PugFoodSortAssemblyRotationToDirection(rot)
    rot = rot or vector3(0.0, 0.0, 0.0)
    local pitch = math.rad(tonumber(rot.x) or 0.0)
    local yaw = math.rad(tonumber(rot.z) or 0.0)
    local cosPitch = math.abs(math.cos(pitch))
    return vector3(-math.sin(yaw) * cosPitch, math.cos(yaw) * cosPitch, math.sin(pitch))
end

function PugFoodSortAssemblyNormalizeDirection(direction, fallback)
    local vec = direction or fallback or vector3(0.0, 1.0, 0.0)
    local length = #(vec)
    if length <= 0.001 then
        vec = fallback or vector3(0.0, 1.0, 0.0)
        length = #(vec)
    end
    if length <= 0.001 then
        return vector3(0.0, 1.0, 0.0)
    end
    return vector3(vec.x / length, vec.y / length, vec.z / length)
end

function PugFoodSortAssemblyCameraConfig()
    local cfg = PugFoodAssemblyConfig("food_sort") or {}
    if type(cfg.camera) == "table" then return cfg.camera end
    return {}
end

function PugFoodSortAssemblyStartCamera(state)
    local cfg = PugFoodSortAssemblyCameraConfig()
    if cfg.enabled == false or cfg.Enabled == false then return end
    if not CreateCam or not SetCamCoord or not SetCamActive or not RenderScriptCams then return end

    local ped = PlayerPedId()
    if not DoesEntityExist(ped) then return end

    if PugFoodSortAssemblyCamera and DoesCamExist and DoesCamExist(PugFoodSortAssemblyCamera) then
        DestroyCam(PugFoodSortAssemblyCamera, false)
    end

    if state and GetFollowPedCamViewMode then
        state.previousFoodSortCamViewMode = GetFollowPedCamViewMode()
    end

    local thirdPersonMode = cfg.forceThirdPersonViewMode
    if thirdPersonMode == nil then thirdPersonMode = cfg.ForceThirdPersonViewMode end
    if thirdPersonMode ~= false and SetFollowPedCamViewMode then
        SetFollowPedCamViewMode(math.floor(tonumber(thirdPersonMode) or 1))
    end

    local head = GetPedBoneCoords(ped, 31086, 0.0, 0.0, 0.0)
    local useGameplayDirection = cfg.useGameplayCameraDirection == true or cfg.UseGameplayCameraDirection == true
    local direction
    if useGameplayDirection and GetGameplayCamRot then
        direction = PugFoodSortAssemblyRotationToDirection(GetGameplayCamRot(2))
    else
        direction = GetEntityForwardVector(ped)
    end
    direction = PugFoodSortAssemblyNormalizeDirection(direction, GetEntityForwardVector(ped))

    local forwardOffset = tonumber(cfg.forwardOffset or cfg.ForwardOffset) or 0.16
    local upOffset = tonumber(cfg.upOffset or cfg.UpOffset) or 0.03
    local lookDistance = tonumber(cfg.lookDistance or cfg.LookDistance) or 6.0
    local lookDownOffset = tonumber(cfg.lookDownOffset or cfg.LookDownOffset) or 0.0
    local blendTime = math.floor(tonumber(cfg.blendTime or cfg.BlendTime) or 250)
    local camPos = vector3(
        head.x + (direction.x * forwardOffset),
        head.y + (direction.y * forwardOffset),
        head.z + (direction.z * forwardOffset) + upOffset
    )
    local target = vector3(
        head.x + (direction.x * lookDistance),
        head.y + (direction.y * lookDistance),
        head.z + (direction.z * lookDistance) + upOffset - lookDownOffset
    )

    local cam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    SetCamCoord(cam, camPos.x, camPos.y, camPos.z)
    if PointCamAtCoord then
        PointCamAtCoord(cam, target.x, target.y, target.z)
    elseif GetGameplayCamRot and SetCamRot then
        local rot = GetGameplayCamRot(2)
        SetCamRot(cam, rot.x, rot.y, rot.z, 2)
    end
    SetCamFov(cam, tonumber(cfg.fov or cfg.Fov) or 58.0)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, blendTime, true, true)

    PugFoodSortAssemblyCamera = cam
    if state then
        state.foodSortCamera = cam
        state.foodSortCameraBlendTime = blendTime
    end
end

function PugFoodSortAssemblyStopCamera(state)
    local cam = (state and state.foodSortCamera) or PugFoodSortAssemblyCamera
    if cam and cam ~= 0 then
        if RenderScriptCams then
            RenderScriptCams(false, true, math.floor(tonumber(state and state.foodSortCameraBlendTime) or 250), true, true)
        end
        if DoesCamExist and DoesCamExist(cam) and DestroyCam then
            DestroyCam(cam, false)
        elseif DestroyCam then
            DestroyCam(cam, false)
        end
    end

    if state and state.previousFoodSortCamViewMode ~= nil and SetFollowPedCamViewMode then
        SetFollowPedCamViewMode(state.previousFoodSortCamViewMode)
    end

    PugFoodSortAssemblyCamera = nil
end

function PugFoodSortAssemblyShouldRun(data)
    if type(data) ~= "table" or data.FoodSortAssemblyComplete then return false end

    if data.FoodSortAssembly == true or data.UseFoodSortAssembly == true or data.UiFoodAssembly == true then
        return true
    end

    local preset = tostring(data.CookStationPreset or data.FoodAssemblyMode or ""):lower()
    return preset == "food_sort"
        or preset == "foodsort"
        or preset == "food_sort_minigame"
        or preset == "foodsortminigame"
        or preset == "ui_minigame"
end

function PugFoodSortAssemblyPayload(data)
    local cfg = PugFoodAssemblyConfig("food_sort") or {}
    local required = PugFoodAssemblyRunInfo(data)
    local bins = {}

    for _, bin in ipairs(cfg.bins or {}) do
        if type(bin) == "table" and bin.id then
            bins[#bins + 1] = {
                id = tostring(bin.id),
                label = tostring(bin.label or bin.id),
                icon = tostring(bin.icon or "fa-solid fa-utensils"),
                color = tostring(bin.color or "#9de04d"),
            }
        end
    end

    if #bins <= 0 then
        bins = {
            { id = "burger", label = "Burgers", icon = "fa-solid fa-burger", color = "#f97316" },
            { id = "coffee", label = "Coffee", icon = "fa-solid fa-mug-hot", color = "#f59e0b" },
            { id = "drink", label = "Drinks", icon = "fa-solid fa-glass-water", color = "#38bdf8" },
            { id = "pizza", label = "Pizza", icon = "fa-solid fa-pizza-slice", color = "#ef4444" },
            { id = "hotdog", label = "Hotdogs", icon = "fa-solid fa-hotdog", color = "#bef264" },
        }
    end

    return {
        type = "foodSortAssembly",
        action = "open",
        title = PugFoodAssemblyTitle(cfg.title or "Food Sort Rush", data),
        subtitle = cfg.subtitle or "Sort the falling food icons before they reach the counter.",
        item = data and data.Item,
        itemAmount = tonumber(data and data.ItemAmount) or 1,
        required = required,
        targetScore = math.max(3, math.floor(tonumber(cfg.targetScore) or 12)),
        lives = math.max(1, math.floor(tonumber(cfg.lives) or 1)),
        spawnInterval = math.max(320, math.floor(tonumber(cfg.spawnInterval) or 780)),
        fallSpeed = math.max(60, tonumber(cfg.fallSpeed) or 135),
        speedRamp = math.max(0, tonumber(cfg.speedRamp) or 10),
        bins = bins,
    }
end

function PugFoodSortAssemblyStop(sendClose)
    local state = ActiveFoodSortAssembly
    PugFoodSortAssemblyStopCamera(state)
    ActiveFoodSortAssembly = nil
    FreezeEntityPosition(PlayerPedId(), false)
    SetNuiFocus(false, false)
    if SetNuiFocusKeepInput then SetNuiFocusKeepInput(false) end

    if sendClose ~= false then
        SendNUIMessage({ type = "foodSortAssembly", action = "close" })
    end
end

function PugFoodSortAssemblyStart(data)
    if ActiveFoodSortAssembly then
        BusinessNotify("Food sort is already running.", "error")
        return true
    end

    local craftData = {}
    for k, v in pairs(data or {}) do craftData[k] = v end

    ActiveFoodSortAssembly = {
        data = craftData,
    }

    FreezeEntityPosition(PlayerPedId(), true)
    PugFoodSortAssemblyStartCamera(ActiveFoodSortAssembly)
    SetNuiFocus(true, true)
    if SetNuiFocusKeepInput then SetNuiFocusKeepInput(false) end
    SendNUIMessage(PugFoodSortAssemblyPayload(craftData))
    return true
end

function PugFoodSortAssemblyFinish(success)
    local state = ActiveFoodSortAssembly
    if not state then return end

    local data = state and state.data

    if success and type(data) == "table" then
        local required, completed = PugFoodAssemblyRunInfo(data)
        completed = completed + 1
        data.AssemblyRequired = required
        data.CraftRuns = required
        data.AssemblyCompleted = completed

        if completed < required then
            data.FoodSortAssemblyComplete = nil
            PugFoodSortAssemblyStop(true)
            BusinessNotify(("Food sort %d/%d complete."):format(completed, required), "success")
            TriggerEvent("Pug:client:CraftBusinessItem", data)
            return
        end

        data.FoodSortAssemblyComplete = true
        PugFoodSortAssemblyStop(true)
        TriggerEvent("Pug:client:CraftBusinessItem", data)
        return
    end

    PugFoodSortAssemblyStop(true)
    ClearPedTasksImmediately(PlayerPedId())
    DestroyAllProps()
    BusinessNotify(Config.LangT["Canceled"] or "Canceled", "error")
end

RegisterNUICallback("FoodSortAssemblyResult", function(data, cb)
    PugFoodSortAssemblyFinish(type(data) == "table" and data.success == true)
    if cb then cb({ ok = true }) end
end)

local function PugBurgerAssemblyRotateOffset(offset, heading)
    offset = offset or {}
    local x = tonumber(offset.x or offset[1]) or 0.0
    local y = tonumber(offset.y or offset[2]) or 0.0
    local z = tonumber(offset.z or offset[3]) or 0.0
    local rad = math.rad(tonumber(heading) or 0.0)
    local cosH = math.cos(rad)
    local sinH = math.sin(rad)
    return vector3((x * cosH) - (y * sinH), (x * sinH) + (y * cosH), z)
end

local function PugBurgerAssemblyWorld(base, heading, offset)
    local rotated = PugBurgerAssemblyRotateOffset(offset, heading)
    return vector3(base.x + rotated.x, base.y + rotated.y, base.z + rotated.z)
end

local function PugBurgerAssemblyLayoutEntry(layout, index)
    if type(layout) ~= "table" then return nil end
    if index == nil then return nil end
    local entry = layout[index] or layout[tostring(index)]
    if type(entry) == "table" then return entry end
    for _, candidate in pairs(layout) do
        if type(candidate) == "table" and tonumber(candidate.index or candidate.Index) == index then
            return candidate
        end
    end
    return nil
end

function PugBurgerAssemblyLayoutModelMatches(modelName, names)
    if type(names) ~= "table" then return false end

    if type(modelName) == "table" then
        for _, candidate in pairs(modelName) do
            if PugBurgerAssemblyLayoutModelMatches(candidate, names) then
                return true
            end
        end
        return false
    end

    local model = tostring(modelName or ""):lower()
    if model == "" then return false end

    local function matchesName(name)
        if type(name) == "table" then
            for _, candidate in pairs(name) do
                if matchesName(candidate) then
                    return true
                end
            end
            return false
        end

        return model == tostring(name or ""):lower()
    end

    for _, name in ipairs(names) do
        if matchesName(name) then
            return true
        end
    end

    return false
end

function PugBurgerAssemblyLayoutEntryByModel(layout, names, fallbackIndex)
    if type(layout) == "table" then
        for _, entry in pairs(layout) do
            if type(entry) == "table" and PugBurgerAssemblyLayoutModelMatches(entry.model or entry.Model, names) then
                return entry
            end
        end
    end

    local fallback = PugBurgerAssemblyLayoutEntry(layout, fallbackIndex)
    if type(fallback) ~= "table" then return nil end

    local fallbackModel = fallback.model or fallback.Model
    if fallbackModel ~= nil and not PugBurgerAssemblyLayoutModelMatches(fallbackModel, names) then
        return nil
    end

    return fallback
end

local function PugBurgerAssemblyLayoutCoords(entry)
    if type(entry) ~= "table" then return nil end
    return PugBurgerAssemblyVec3(entry.coords or entry.Coords or entry.position or entry.Position)
end

local function PugBurgerAssemblyLayoutRotation(entry)
    if type(entry) ~= "table" then return nil end
    local rot = entry.rotation or entry.Rotation
    local index = tonumber(entry.index or entry.Index)
    local heading = tonumber(entry.heading or entry.Heading)
    if type(rot) == "table" and heading == nil then
        heading = tonumber(rot.z or rot[3])
    end
    if heading == nil then return nil end

    local pitch = 0.0
    local isBurgerBottomBun = index == 4 and PugBurgerAssemblyLayoutModelMatches(entry.model or entry.Model, { "burger_bun_top" })
    if isBurgerBottomBun then
        pitch = 180.0
    elseif type(rot) == "table" then
        local savedPitch = tonumber(rot.x or rot[1]) or 0.0
        if math.abs(math.abs(savedPitch) - 180.0) < 1.0 then
            pitch = 180.0
        end
    end

    heading = heading % 360.0
    if heading < 0.0 then heading = heading + 360.0 end

    return {
        x = pitch,
        y = 0.0,
        z = heading,
    }
end

local function PugBurgerAssemblyNormalizeHeading(heading)
    local h = tonumber(heading) or 0.0
    h = h % 360.0
    if h < 0.0 then h = h + 360.0 end
    return h
end

local function PugBurgerAssemblyAxisValue(axis, key, index)
    return tonumber(axis and (axis[key] or axis[index])) or 0.0
end

local function PugBurgerAssemblyScaleValues(scale)
    if type(scale) == "table" then
        local uniform = tonumber(scale.scale or scale.Scale or scale[1])
        local sx = tonumber(scale.x or scale.X or scale.width or scale.Width or scale[1]) or uniform or 1.0
        local sy = tonumber(scale.y or scale.Y or scale.depth or scale.Depth or scale[2]) or uniform or sx
        local sz = tonumber(scale.z or scale.Z or scale.height or scale.Height or scale[3]) or uniform or sx
        return math.max(0.001, sx), math.max(0.001, sy), math.max(0.001, sz)
    end

    local uniform = tonumber(scale)
    if not uniform then return nil end
    uniform = math.max(0.001, uniform)
    return uniform, uniform, uniform
end

local function PugBurgerAssemblyApplyScale(ent, scale)
    local scaleX, scaleY, scaleZ = PugBurgerAssemblyScaleValues(scale)
    if not scaleX or (math.abs(scaleX - 1.0) < 0.001 and math.abs(scaleY - 1.0) < 0.001 and math.abs(scaleZ - 1.0) < 0.001) then return end
    if not ent or ent == 0 or not DoesEntityExist(ent) or not SetEntityMatrix then return end

    local fwd, right, up, at = GetEntityMatrix(ent)
    local function scaledAxis(axis, fallbackX, fallbackY, fallbackZ, axisScale)
        local x = PugBurgerAssemblyAxisValue(axis, "x", 1)
        local y = PugBurgerAssemblyAxisValue(axis, "y", 2)
        local z = PugBurgerAssemblyAxisValue(axis, "z", 3)
        local len = math.sqrt((x * x) + (y * y) + (z * z))

        if len <= 0.001 then
            x = fallbackX
            y = fallbackY
            z = fallbackZ
            len = 1.0
        end

        return (x / len) * axisScale, (y / len) * axisScale, (z / len) * axisScale
    end

    local fx, fy, fz = scaledAxis(fwd, 1.0, 0.0, 0.0, scaleX)
    local rx, ry, rz = scaledAxis(right, 0.0, 1.0, 0.0, scaleY)
    local ux, uy, uz = scaledAxis(up, 0.0, 0.0, 1.0, scaleZ)

    SetEntityMatrix(
        ent,
        fx,
        fy,
        fz,
        rx,
        ry,
        rz,
        ux,
        uy,
        uz,
        PugBurgerAssemblyAxisValue(at, "x", 1),
        PugBurgerAssemblyAxisValue(at, "y", 2),
        PugBurgerAssemblyAxisValue(at, "z", 3)
    )
end

function PugBurgerAssemblyApplyStepScale(step)
    if not step or not step.entity then return end
    PugBurgerAssemblyApplyScale(step.entity, step.scale or step.Scale)
end

local function PugBurgerAssemblyApplyEntityRotation(ent, pitch, roll, yaw)
    if not ent or ent == 0 or not DoesEntityExist(ent) then return end
    pitch = tonumber(pitch) or 0.0
    roll = tonumber(roll) or 0.0
    yaw = PugBurgerAssemblyNormalizeHeading(yaw)
    SetEntityRotation(ent, pitch, roll, yaw, 2, true)
    if math.abs(pitch) < 0.001 and math.abs(roll) < 0.001 then
        SetEntityHeading(ent, yaw)
    end
end

local function PugBurgerAssemblyModelNames(modelName, fallback)
    local names = {}

    local function addName(name)
        if type(name) == "table" then
            for _, candidate in pairs(name) do
                addName(candidate)
            end
            return
        end

        if type(name) ~= "string" or name == "" then return end
        for _, existing in ipairs(names) do
            if existing == name then return end
        end
        names[#names + 1] = name
    end

    addName(modelName)
    addName(fallback)
    return names
end

local function PugBurgerAssemblyModel(modelName, fallback)
    local names = (type(modelName) == "table" or fallback ~= nil) and PugBurgerAssemblyModelNames(modelName, fallback) or { modelName }
    for _, name in ipairs(names) do
        if type(name) == "string" and name ~= "" then
            local model = GetHashKey(name)
            if IsModelInCdimage(model) then
                RequestModel(model)
                local timeout = GetGameTimer() + 1200
                while not HasModelLoaded(model) and GetGameTimer() < timeout do Wait(0) end
                if HasModelLoaded(model) then
                    return model, name
                end
            end
        end
    end

    return nil
end

local function PugBurgerAssemblyApplyPresetLayout(state, layout)
    if not state or type(layout) ~= "table" then return end

    local griddleCoords = PugBurgerAssemblyLayoutCoords(PugBurgerAssemblyLayoutEntry(layout, 1))
    if griddleCoords then
        state.grillWorld = vector3(
            griddleCoords.x,
            griddleCoords.y,
            griddleCoords.z + (PUG_BURGER_ASSEMBLY_GRILL_OFFSET.z - PUG_BURGER_ASSEMBLY_GRIDDLE_OFFSET.z)
        )
    end

    local plateCoords = PugBurgerAssemblyLayoutCoords(PugBurgerAssemblyLayoutEntry(layout, 2))
    if plateCoords then
        state.stackWorld = vector3(
            plateCoords.x,
            plateCoords.y,
            plateCoords.z + (PUG_BURGER_ASSEMBLY_STACK_OFFSET.z - PUG_BURGER_ASSEMBLY_PLATE_OFFSET.z)
        )
    end

    for _, step in ipairs(state.steps or {}) do
        local entry = step.layoutIndex and PugBurgerAssemblyLayoutEntry(layout, step.layoutIndex)
        step.sourceWorld = nil
        local rotation = PugBurgerAssemblyLayoutRotation(entry)
        if rotation then
            step.worldRotation = rotation
        end
    end
end

function PugFriesAssemblyApplyPresetLayout(state, layout)
    if not state or type(layout) ~= "table" then return end

    local friesEntry = PugBurgerAssemblyLayoutEntryByModel(layout, { PUG_FRIES_ASSEMBLY_FRIES_MODEL }, 1)
    local friesCoords = PugBurgerAssemblyLayoutCoords(friesEntry)
    local friesRotation = PugBurgerAssemblyLayoutRotation(friesEntry)
    local friesStep = state.steps and state.steps[1]
    if friesStep then
        if friesCoords then friesStep.sourceWorld = friesCoords end
        if friesRotation then friesStep.worldRotation = friesRotation end
    end

    local containerEntry = PugBurgerAssemblyLayoutEntryByModel(layout, { "french_fry_container" }, 2)
    local containerCoords = PugBurgerAssemblyLayoutCoords(containerEntry)
    local containerRotation = PugBurgerAssemblyLayoutRotation(containerEntry)
    if containerCoords then state.stackWorld = containerCoords end
    if containerRotation then state.containerRotation = containerRotation end
    state.stackWorld = PugBurgerAssemblyWorld(state.base, state.heading, PUG_FRIES_ASSEMBLY_CONTAINER_OFFSET)

    local completeEntry = PugBurgerAssemblyLayoutEntryByModel(layout, { "french_fries_in_container" }, nil)
    local completeRotation = PugBurgerAssemblyLayoutRotation(completeEntry)
    if completeRotation then state.completeRotation = completeRotation end

    local saltEntry = PugBurgerAssemblyLayoutEntryByModel(layout, { PUG_FRIES_ASSEMBLY_SALT_MODEL }, 3)
    local saltCoords = PugBurgerAssemblyLayoutCoords(saltEntry)
    local saltRotation = PugBurgerAssemblyLayoutRotation(saltEntry)
    local saltStep = state.steps and state.steps[2]
    if saltStep then
        if saltCoords then saltStep.sourceWorld = saltCoords end
        if saltRotation then saltStep.worldRotation = saltRotation end
    end
end

function PugNuggetsAssemblyApplyPresetLayout(state, layout)
    if not state or type(layout) ~= "table" then return end

    local nuggetIndex = 1
    for _, entry in ipairs(layout) do
        if type(entry) == "table" and PugBurgerAssemblyLayoutModelMatches(entry.model or entry.Model, { PUG_NUGGETS_ASSEMBLY_NUGGET_MODEL }) then
            local step = state.steps and state.steps[nuggetIndex]
            if step and step.kind == "nugget" then
                local coords = PugBurgerAssemblyLayoutCoords(entry)
                if coords then step.sourceWorld = coords end
                local rawRot = entry.rotation or entry.Rotation
                local heading = tonumber(entry.heading or entry.Heading)
                if type(rawRot) == "table" then
                    heading = heading or tonumber(rawRot.z or rawRot[3])
                    step.worldRotation = {
                        x = 90.0,
                        y = tonumber(rawRot.y or rawRot[2]) or 0.0,
                        z = PugBurgerAssemblyNormalizeHeading(heading or state.heading or 0.0),
                    }
                elseif heading then
                    step.worldRotation = { x = 90.0, y = 0.0, z = PugBurgerAssemblyNormalizeHeading(heading) }
                end
                nuggetIndex = nuggetIndex + 1
            end
        end
    end

    for _, step in ipairs(state.steps or {}) do
        if step.kind == "nugget" and step.sourceOffset then
            step.sourceWorld = PugBurgerAssemblyWorld(state.base, state.heading, step.sourceOffset)
        end
    end

    local containerEntry = PugBurgerAssemblyLayoutEntryByModel(layout, { PUG_FRIES_ASSEMBLY_CONTAINER_MODEL }, nil)
    local containerCoords = PugBurgerAssemblyLayoutCoords(containerEntry)
    local containerRotation = PugBurgerAssemblyLayoutRotation(containerEntry)
    if containerCoords then state.stackWorld = containerCoords end
    if containerRotation then state.containerRotation = containerRotation end
    state.stackWorld = PugBurgerAssemblyWorld(state.base, state.heading, PUG_NUGGETS_ASSEMBLY_CONTAINER_OFFSET)

    local saltEntry = PugBurgerAssemblyLayoutEntryByModel(layout, { PUG_FRIES_ASSEMBLY_SALT_MODEL }, nil)
    local saltCoords = PugBurgerAssemblyLayoutCoords(saltEntry)
    local saltRotation = PugBurgerAssemblyLayoutRotation(saltEntry)
    local saltStep = state.steps and state.steps[#state.steps]
    if saltStep then
        if saltCoords then saltStep.sourceWorld = saltCoords end
        if saltRotation then saltStep.worldRotation = saltRotation end
        saltStep.sourceWorld = PugBurgerAssemblyWorld(state.base, state.heading, PUG_NUGGETS_ASSEMBLY_SALT_OFFSET)
    end
end

local function PugPizzaAssemblyStepByKind(state, kind, ordinal)
    ordinal = math.max(1, math.floor(tonumber(ordinal) or 1))
    local seen = 0
    for _, step in ipairs((state and state.steps) or {}) do
        if step.kind == kind then
            seen = seen + 1
            if seen == ordinal then return step end
        end
    end
    return nil
end

function PugPizzaAssemblyApplyPresetLayout(state, layout)
    if not state then return end

    local pizzaEntry = PugBurgerAssemblyLayoutEntryByModel(layout, { PUG_PIZZA_ASSEMBLY_BASE_MODEL }, 1)
    local pizzaCoords = PugBurgerAssemblyLayoutCoords(pizzaEntry)
    local pizzaRotation = PugBurgerAssemblyLayoutRotation(pizzaEntry)
    if pizzaCoords then
        state.stackWorld = pizzaCoords
    else
        state.stackWorld = PugBurgerAssemblyWorld(state.base, state.heading, PUG_PIZZA_ASSEMBLY_BASE_OFFSET)
    end
    if pizzaRotation then state.pizzaBaseRotation = pizzaRotation end

    local pepperoniIndex = 1
    local onionIndex = 1
    local basilIndex = 1
    if type(layout) == "table" then
        for _, entry in ipairs(layout) do
            if type(entry) == "table" then
                if PugBurgerAssemblyLayoutModelMatches(entry.model or entry.Model, { PUG_PIZZA_ASSEMBLY_PEPPERONI_MODEL }) then
                    local step = PugPizzaAssemblyStepByKind(state, "pepperoni", pepperoniIndex)
                    if step and step.kind == "pepperoni" then
                        local coords = PugBurgerAssemblyLayoutCoords(entry)
                        local rotation = PugBurgerAssemblyLayoutRotation(entry)
                        if coords then step.sourceWorld = coords end
                        if rotation then step.worldRotation = rotation end
                        pepperoniIndex = pepperoniIndex + 1
                    end
                elseif PugBurgerAssemblyLayoutModelMatches(entry.model or entry.Model, { PUG_PIZZA_ASSEMBLY_ONION_MODEL }) then
                    local step = PugPizzaAssemblyStepByKind(state, "onion", onionIndex)
                    if step and step.kind == "onion" then
                        local coords = PugBurgerAssemblyLayoutCoords(entry)
                        local rotation = PugBurgerAssemblyLayoutRotation(entry)
                        if coords then step.sourceWorld = coords end
                        if rotation then step.worldRotation = rotation end
                        onionIndex = onionIndex + 1
                    end
                elseif PugBurgerAssemblyLayoutModelMatches(entry.model or entry.Model, { PUG_PIZZA_ASSEMBLY_BASIL_MODEL }) then
                    local step = PugPizzaAssemblyStepByKind(state, "basil", basilIndex)
                    if step and step.kind == "basil" then
                        local coords = PugBurgerAssemblyLayoutCoords(entry)
                        local rotation = PugBurgerAssemblyLayoutRotation(entry)
                        if coords then step.sourceWorld = coords end
                        if rotation then
                            step.worldRotation = {
                                x = 90.0,
                                y = tonumber(rotation.y or rotation[2]) or 0.0,
                                z = tonumber(rotation.z or rotation[3]) or ((state and state.heading) or 0.0),
                            }
                        end
                        basilIndex = basilIndex + 1
                    end
                elseif PugBurgerAssemblyLayoutModelMatches(entry.model or entry.Model, { PUG_PIZZA_ASSEMBLY_CHEESE_MODEL }) then
                    local step = PugPizzaAssemblyStepByKind(state, "cheese", 1)
                    if step and step.kind == "cheese" then
                        local rotation = PugBurgerAssemblyLayoutRotation(entry)
                        if rotation then step.worldRotation = rotation end
                    end
                end
            end
        end
    end

    for _, step in ipairs(state.steps or {}) do
        if (step.kind == "pepperoni" or step.kind == "onion" or step.kind == "cheese" or step.kind == "basil") and step.sourceOffset then
            step.sourceWorld = PugBurgerAssemblyWorld(state.base, state.heading, step.sourceOffset)
        end
    end

    local saltEntry = PugBurgerAssemblyLayoutEntryByModel(layout, { PUG_FRIES_ASSEMBLY_SALT_MODEL }, nil)
    local saltRotation = PugBurgerAssemblyLayoutRotation(saltEntry)
    local saltStep = state.steps and state.steps[#state.steps]
    if saltStep and saltStep.action == "salt" then
        if saltRotation then saltStep.worldRotation = saltRotation end
        saltStep.sourceWorld = PugBurgerAssemblyWorld(state.base, state.heading, PUG_PIZZA_ASSEMBLY_SALT_OFFSET)
    end
end

function PugDrinkAssemblyApplyPresetLayout(state, layout)
    if not state then return end

    local function stepById(id)
        for _, step in ipairs(state.steps or {}) do
            if step.id == id then return step end
        end
        return nil
    end

    local function stepByKind(kind, ordinal)
        ordinal = math.max(1, math.floor(tonumber(ordinal) or 1))
        local seen = 0
        for _, step in ipairs(state.steps or {}) do
            if step.kind == kind then
                seen = seen + 1
                if seen == ordinal then return step end
            end
        end
        return nil
    end

    local cupEntry = PugBurgerAssemblyLayoutEntryByModel(layout, { PUG_DRINK_ASSEMBLY_CUP_MODEL }, 1)
    local cupCoords = PugBurgerAssemblyLayoutCoords(cupEntry)
    local cupRotation = PugBurgerAssemblyLayoutRotation(cupEntry)
    local cupStep = stepById("drink_cup")
    if cupStep then
        if cupCoords then cupStep.sourceWorld = cupCoords end
        if cupRotation then cupStep.worldRotation = cupRotation end
    end

    local iceIndex = 1
    for _, entry in ipairs(type(layout) == "table" and layout or {}) do
        if type(entry) == "table" and PugBurgerAssemblyLayoutModelMatches(entry.model or entry.Model, { PUG_DRINK_ASSEMBLY_ICE_MODEL }) then
            local iceStep = stepByKind("ice", iceIndex)
            if iceStep then
                local coords = PugBurgerAssemblyLayoutCoords(entry)
                local rotation = PugBurgerAssemblyLayoutRotation(entry)
                if coords and not PUG_DRINK_ASSEMBLY_ICE_FORCE_SOURCE_OFFSETS then iceStep.sourceWorld = coords end
                if rotation then iceStep.worldRotation = rotation end
                iceIndex = iceIndex + 1
            end
        end
    end

    local pourEntry = PugBurgerAssemblyLayoutEntry(layout, 2)
    if not PugBurgerAssemblyLayoutModelMatches(pourEntry and (pourEntry.model or pourEntry.Model), { PUG_DRINK_ASSEMBLY_POUR_ONE_MODEL }) then
        pourEntry = PugBurgerAssemblyLayoutEntryByModel(layout, { PUG_DRINK_ASSEMBLY_POUR_ONE_MODEL }, 2)
    end
    local pourCoords = PugBurgerAssemblyLayoutCoords(pourEntry)
    local pourRotation = PugBurgerAssemblyLayoutRotation(pourEntry)
    local pourStep = stepById("drink_pour_1")
    if pourStep then
        if pourCoords and not pourStep.forceSourceOffset then pourStep.sourceWorld = pourCoords end
        if pourRotation then pourStep.worldRotation = pourRotation end
    end

    local secondPourEntry = PugBurgerAssemblyLayoutEntry(layout, 3)
    if not PugBurgerAssemblyLayoutModelMatches(secondPourEntry and (secondPourEntry.model or secondPourEntry.Model), { PUG_DRINK_ASSEMBLY_POUR_TWO_MODEL, PUG_DRINK_ASSEMBLY_POUR_ONE_MODEL }) then
        secondPourEntry = PugBurgerAssemblyLayoutEntryByModel(layout, { PUG_DRINK_ASSEMBLY_POUR_TWO_MODEL, PUG_DRINK_ASSEMBLY_POUR_ONE_MODEL }, 3)
    end
    local secondPourCoords = PugBurgerAssemblyLayoutCoords(secondPourEntry)
    local secondPourRotation = PugBurgerAssemblyLayoutRotation(secondPourEntry)
    local secondPourStep = stepById("drink_pour_2")
    if secondPourStep then
        if secondPourCoords and not secondPourStep.forceSourceOffset then secondPourStep.sourceWorld = secondPourCoords end
        if secondPourRotation then secondPourStep.worldRotation = secondPourRotation end
    end

    state.stackWorld = PugBurgerAssemblyWorld(state.base, state.heading, PUG_DRINK_ASSEMBLY_CUP_PLACE_OFFSET)
end

function PugBaggedFoodAssemblyApplyPresetLayout(state, layout)
    if not state then return end

    local bagEntry = PugBurgerAssemblyLayoutEntryByModel(layout, { PUG_BAGGED_FOOD_ASSEMBLY_OPEN_BAG_MODEL, PUG_BAGGED_FOOD_ASSEMBLY_CLOSED_BAG_MODEL }, 1)
    local bagCoords = PugBurgerAssemblyLayoutCoords(bagEntry)
    local bagRotation = PugBurgerAssemblyLayoutRotation(bagEntry)
    if bagCoords then
        state.stackWorld = vector3(bagCoords.x, bagCoords.y, bagCoords.z + (tonumber(PUG_BAGGED_FOOD_ASSEMBLY_BAG_OFFSET and PUG_BAGGED_FOOD_ASSEMBLY_BAG_OFFSET.z) or 0.030))
    else
        state.stackWorld = PugBurgerAssemblyWorld(state.base, state.heading, PUG_BAGGED_FOOD_ASSEMBLY_BAG_OFFSET)
    end
    if bagRotation then
        state.bagRotation = bagRotation
    end

    for _, step in ipairs(state.steps or {}) do
        if step.action ~= "seal" then
            local entry = step.layoutIndex and PugBurgerAssemblyLayoutEntry(layout, step.layoutIndex) or nil
            if not entry and step.model then
                local names = {}
                local function addName(name)
                    if type(name) == "table" then
                        for _, candidate in pairs(name) do addName(candidate) end
                        return
                    end
                    if type(name) == "string" and name ~= "" then
                        names[#names + 1] = name
                    end
                end
                addName(step.model)
                entry = PugBurgerAssemblyLayoutEntryByModel(layout, names, nil)
            end

            local coords = PugBurgerAssemblyLayoutCoords(entry)
            local rotation = PugBurgerAssemblyLayoutRotation(entry)
            if coords then step.sourceWorld = coords end
            if rotation then step.worldRotation = rotation end
        end
    end
end

local function PugBurgerAssemblyRotationToDirection(rot)
    local pitch = math.rad(tonumber(rot and rot.x) or 0.0)
    local yaw = math.rad(tonumber(rot and rot.z) or 0.0)
    return vector3(
        -math.sin(yaw) * math.abs(math.cos(pitch)),
        math.cos(yaw) * math.abs(math.cos(pitch)),
        math.sin(pitch)
    )
end

local function PugBurgerAssemblyNormalizeVector(vec)
    if not vec then return nil end
    local length = math.sqrt((vec.x * vec.x) + (vec.y * vec.y) + (vec.z * vec.z))
    if length <= 0.000001 then return nil end
    return vector3(vec.x / length, vec.y / length, vec.z / length)
end

local function PugBurgerAssemblyCross(a, b)
    return vector3(
        (a.y * b.z) - (a.z * b.y),
        (a.z * b.x) - (a.x * b.z),
        (a.x * b.y) - (a.y * b.x)
    )
end

local function PugBurgerAssemblyScreenToWorld(x, y, planeZ)
    local state = ActiveBurgerAssembly
    if not state then return nil end

    x = tonumber(x) or 0.5
    y = tonumber(y) or 0.5
    planeZ = tonumber(planeZ) or state.planeZ

    local right = PugBurgerAssemblyRotateOffset({ x = 1.0, y = 0.0, z = 0.0 }, state.heading)
    local forward = PugBurgerAssemblyRotateOffset({ x = 0.0, y = 1.0, z = 0.0 }, state.heading)
    local camPos = state.camPos
    local camRot = state.camRot or vector3(-90.0, 0.0, state.heading)

    if state.cam and DoesCamExist(state.cam) then
        camPos = GetCamCoord(state.cam)
        camRot = GetCamRot(state.cam, 2)
    end

    if camPos then
        local cameraForward = PugBurgerAssemblyNormalizeVector(PugBurgerAssemblyRotationToDirection(camRot))
        local cameraRight = PugBurgerAssemblyNormalizeVector(PugBurgerAssemblyRotateOffset({ x = 1.0, y = 0.0, z = 0.0 }, tonumber(camRot and camRot.z) or state.heading))
        local cameraUp = cameraForward and cameraRight and PugBurgerAssemblyNormalizeVector(PugBurgerAssemblyCross(cameraRight, cameraForward))

        if cameraForward and cameraRight and cameraUp then
            local halfHeight = math.tan(math.rad(state.fov or 43.0) * 0.5)
            local halfWidth = halfHeight * GetAspectRatio(false)
            local screenRight = (x - 0.5) * 2.0 * halfWidth
            local screenUp = (0.5 - y) * 2.0 * halfHeight
            local ray = PugBurgerAssemblyNormalizeVector(vector3(
                cameraForward.x + (cameraRight.x * screenRight) + (cameraUp.x * screenUp),
                cameraForward.y + (cameraRight.y * screenRight) + (cameraUp.y * screenUp),
                cameraForward.z + (cameraRight.z * screenRight) + (cameraUp.z * screenUp)
            ))

            if ray and math.abs(ray.z) > 0.000001 then
                local distance = (planeZ - camPos.z) / ray.z
                if distance > 0.0 then
                    return vector3(
                        camPos.x + (ray.x * distance),
                        camPos.y + (ray.y * distance),
                        planeZ
                    )
                end
            end
        end
    end

    local origin = vector3(state.base.x, state.base.y, planeZ)
    local rightPoint = vector3(origin.x + right.x, origin.y + right.y, origin.z + right.z)
    local forwardPoint = vector3(origin.x + forward.x, origin.y + forward.y, origin.z + forward.z)

    local ok0, sx0, sy0 = GetScreenCoordFromWorldCoord(origin.x, origin.y, origin.z)
    local okR, sxR, syR = GetScreenCoordFromWorldCoord(rightPoint.x, rightPoint.y, rightPoint.z)
    local okF, sxF, syF = GetScreenCoordFromWorldCoord(forwardPoint.x, forwardPoint.y, forwardPoint.z)

    if ok0 and okR and okF then
        local ax = sxR - sx0
        local ay = syR - sy0
        local bx = sxF - sx0
        local by = syF - sy0
        local dx = x - sx0
        local dy = y - sy0
        local det = (ax * by) - (ay * bx)

        if math.abs(det) > 0.000001 then
            local rightScale = ((dx * by) - (dy * bx)) / det
            local forwardScale = ((ax * dy) - (ay * dx)) / det
            return vector3(
                origin.x + (right.x * rightScale) + (forward.x * forwardScale),
                origin.y + (right.y * rightScale) + (forward.y * forwardScale),
                origin.z
            )
        end
    end

    local dz = math.max(0.2, (state.camPos.z or (state.base.z + 2.4)) - planeZ)
    local halfH = math.tan(math.rad(state.fov or 43.0) * 0.5) * dz
    local halfW = halfH * GetAspectRatio(false)
    local manualRight = (x - 0.5) * 2.0 * halfW
    local manualForward = (0.5 - y) * 2.0 * halfH
    return vector3(
        state.base.x + (right.x * manualRight) + (forward.x * manualForward),
        state.base.y + (right.y * manualRight) + (forward.y * manualForward),
        planeZ
    )
end

local function PugBurgerAssemblyCursorToWorld(data)
    local x, y
    local fromControls = false

    if type(data) == "table" then
        x = tonumber(data.x)
        y = tonumber(data.y)
    end

    if (not x or not y) then
        x = GetDisabledControlNormal(0, 239)
        y = GetDisabledControlNormal(0, 240)
        fromControls = true
    end

    if (not x or not y or (x == 0.0 and y == 0.0)) then
        x = GetControlNormal(0, 239)
        y = GetControlNormal(0, 240)
        fromControls = true
    end

    if not x or not y then return nil end

    x = math.max(0.0, math.min(1.0, x))
    y = math.max(0.0, math.min(1.0, y))

    if fromControls then
        y = 1.0 - y
    end

    return PugBurgerAssemblyScreenToWorld(x, y), x, y
end

local function PugFriesAssemblyStopSaltFx(state)
    state = state or ActiveBurgerAssembly
    if not state then return end

    local handle = state.saltFxHandle
    if handle then
        local exists = DoesParticleFxLoopedExist and DoesParticleFxLoopedExist(handle)
        if exists and StopParticleFxLooped then
            pcall(StopParticleFxLooped, handle, false)
        elseif RemoveParticleFx then
            pcall(RemoveParticleFx, handle, false)
        end
    end

    state.saltFxHandle = nil
    state.saltFxUntil = nil
    state.saltFxOrigin = nil
end

local function PugBurgerAssemblyStopCookFx(state)
    state = state or ActiveBurgerAssembly
    if not state then return end

    local handle = state.cookFxHandle
    if handle then
        local exists = DoesParticleFxLoopedExist and DoesParticleFxLoopedExist(handle)
        if exists and StopParticleFxLooped then
            pcall(StopParticleFxLooped, handle, false)
        elseif RemoveParticleFx then
            pcall(RemoveParticleFx, handle, false)
        end
    end

    state.cookFxHandle = nil
    state.cookFxEntity = nil
end

local function PugBurgerAssemblyStartCookFx(state, ent)
    if not state or not ent or ent == 0 or not DoesEntityExist(ent) then return end

    PugBurgerAssemblyStopCookFx(state)
    state.cookFxEntity = ent

    CreateThread(function()
        if not RequestNamedPtfxAsset or not HasNamedPtfxAssetLoaded or not UseParticleFxAssetNextCall or not StartParticleFxLoopedOnEntity then return end

        if not HasNamedPtfxAssetLoaded(PUG_BURGER_ASSEMBLY_COOK_FX_ASSET) then
            RequestNamedPtfxAsset(PUG_BURGER_ASSEMBLY_COOK_FX_ASSET)
            local timeout = GetGameTimer() + 1200
            while ActiveBurgerAssembly == state and state.cookFxEntity == ent and not HasNamedPtfxAssetLoaded(PUG_BURGER_ASSEMBLY_COOK_FX_ASSET) and GetGameTimer() < timeout do
                Wait(0)
            end
        end

        if ActiveBurgerAssembly ~= state or state.cookFxEntity ~= ent or not DoesEntityExist(ent) then return end
        if not HasNamedPtfxAssetLoaded(PUG_BURGER_ASSEMBLY_COOK_FX_ASSET) then return end

        local offset = PUG_BURGER_ASSEMBLY_COOK_FX_OFFSET or { x = 0.0, y = 0.0, z = 0.0 }
        local rotation = PUG_BURGER_ASSEMBLY_COOK_FX_ROTATION or { x = 0.0, y = 0.0, z = 0.0 }
        UseParticleFxAssetNextCall(PUG_BURGER_ASSEMBLY_COOK_FX_ASSET)
        state.cookFxHandle = StartParticleFxLoopedOnEntity(
            PUG_BURGER_ASSEMBLY_COOK_FX_NAME,
            ent,
            tonumber(offset.x or offset[1]) or 0.0,
            tonumber(offset.y or offset[2]) or 0.0,
            tonumber(offset.z or offset[3]) or 0.0,
            tonumber(rotation.x or rotation[1]) or 0.0,
            tonumber(rotation.y or rotation[2]) or 0.0,
            tonumber(rotation.z or rotation[3]) or 0.0,
            PUG_BURGER_ASSEMBLY_COOK_FX_SCALE,
            false,
            false,
            false
        )

        if state.cookFxHandle and DoesParticleFxLoopedExist and DoesParticleFxLoopedExist(state.cookFxHandle) then
            if SetParticleFxLoopedScale then
                SetParticleFxLoopedScale(state.cookFxHandle, PUG_BURGER_ASSEMBLY_COOK_FX_SCALE)
            end
            if SetParticleFxLoopedEvolution then
                SetParticleFxLoopedEvolution(state.cookFxHandle, "ScaleX", PUG_BURGER_ASSEMBLY_COOK_FX_SCALE_X, false)
            end
        end
    end)
end

local function PugDrinkAssemblyPourFxWorldOrigin(state, step, ox, oy, oz, worldOffset)
    if not state or not step or not step.entity or not DoesEntityExist(step.entity) then return nil end

    local origin = GetOffsetFromEntityInWorldCoords(step.entity, ox, oy, oz)
    if type(worldOffset) == "table" then
        local shifted = PugBurgerAssemblyRotateOffset(worldOffset, state and state.heading or 0.0)
        origin = vector3(origin.x + shifted.x, origin.y + shifted.y, origin.z + shifted.z)
    end

    return origin
end

local function PugDrinkAssemblyApplyPourFxColor(state, step)
    if not state or not state.drinkPourFxHandle or not SetParticleFxLoopedColour then return end
    local fx = type(step and step.pourFx) == "table" and step.pourFx or nil
    if fx and (fx.disableColor == true or fx.DisableColor == true or fx.noColor == true or fx.NoColor == true) then return end
    local color = type(step and step.pourFxColor) == "table" and step.pourFxColor or nil
    if not color then return end

    SetParticleFxLoopedColour(
        state.drinkPourFxHandle,
        tonumber(color.r or color[1]) or 1.0,
        tonumber(color.g or color[2]) or 1.0,
        tonumber(color.b or color[3]) or 1.0,
        false
    )
    if SetParticleFxLoopedAlpha then
        SetParticleFxLoopedAlpha(state.drinkPourFxHandle, tonumber(color.a or color.alpha or color[4]) or 1.0)
    end
end

local function PugDrinkAssemblyApplyNonLoopedPourFxColor(step)
    if not SetParticleFxNonLoopedColour then return end
    local fx = type(step and step.pourFx) == "table" and step.pourFx or nil
    if fx and (fx.disableColor == true or fx.DisableColor == true or fx.noColor == true or fx.NoColor == true) then return end
    local color = type(step and step.pourFxColor) == "table" and step.pourFxColor or nil
    if not color then return end

    SetParticleFxNonLoopedColour(
        tonumber(color.r or color[1]) or 1.0,
        tonumber(color.g or color[2]) or 1.0,
        tonumber(color.b or color[3]) or 1.0
    )
    if SetParticleFxNonLoopedAlpha then
        SetParticleFxNonLoopedAlpha(tonumber(color.a or color.alpha or color[4]) or 1.0)
    end
end

local PugDrinkAssemblyPourFxWorldRotation

local function PugDrinkAssemblyEmitNonLoopedPourFx(state, step)
    local fxData = state and state.drinkPourFxNonLooped
    if not fxData or not UseParticleFxAssetNextCall or not StartParticleFxNonLoopedAtCoord then return end

    local now = GetGameTimer()
    if now < (fxData.nextAt or 0) then return end
    fxData.nextAt = now + (tonumber(fxData.interval) or 70)

    local origin = PugDrinkAssemblyPourFxWorldOrigin(state, step, fxData.ox, fxData.oy, fxData.oz, fxData.worldOffset)
    if not origin then return end

    local bursts = math.max(1, math.floor(tonumber(fxData.bursts) or 1))
    local spread = tonumber(fxData.spread) or 0.0
    for i = 1, bursts do
        local shifted = origin
        if spread > 0.0 and bursts > 1 then
            local side = ((i % 2) == 0) and 1.0 or -1.0
            local amount = spread * math.ceil((i - 1) / 2)
            local offset = PugBurgerAssemblyRotateOffset({ x = side * amount, y = 0.0, z = 0.0 }, state.heading or 0.0)
            shifted = vector3(origin.x + offset.x, origin.y + offset.y, origin.z + offset.z)
        end

        UseParticleFxAssetNextCall(fxData.asset)
        PugDrinkAssemblyApplyNonLoopedPourFxColor(step)
        local rx, ry, rz = PugDrinkAssemblyPourFxWorldRotation(state, step, fxData.rx, fxData.ry, fxData.rz, fxData.followEntityRotation)
        StartParticleFxNonLoopedAtCoord(
            fxData.name,
            shifted.x,
            shifted.y,
            shifted.z,
            rx,
            ry,
            rz,
            fxData.scale,
            fxData.xAxis,
            fxData.yAxis,
            fxData.zAxis
        )
    end
end

local function PugDrinkAssemblyDrawRibbonPourFx(state, step)
    local fxData = state and state.drinkPourFxRibbon
    if not fxData or not DrawPoly then return end

    local cup = PugDrinkAssemblyCupPosition and PugDrinkAssemblyCupPosition(state)
    if not cup then return end

    local targetOffset = PugBurgerAssemblyRotateOffset(fxData.targetOffset, state.heading or 0.0)
    local target = vector3(cup.x + targetOffset.x, cup.y + targetOffset.y, cup.z + targetOffset.z)

    local origin = PugDrinkAssemblyPourFxWorldOrigin(state, step, fxData.ox, fxData.oy, fxData.oz, fxData.worldOffset)
    if not origin then return end

    if fxData.anchorToTarget == true and step.entity and DoesEntityExist(step.entity) and GetEntityModel and GetModelDimensions then
        local minDim, maxDim = GetModelDimensions(GetEntityModel(step.entity))
        if minDim and maxDim then
            local midX = ((tonumber(minDim.x) or 0.0) + (tonumber(maxDim.x) or 0.0)) * 0.5
            local midY = ((tonumber(minDim.y) or 0.0) + (tonumber(maxDim.y) or 0.0)) * 0.5
            local midZ = ((tonumber(minDim.z) or 0.0) + (tonumber(maxDim.z) or 0.0)) * 0.5
            local candidates = {
                { midX, midY, minDim.z }, { midX, midY, maxDim.z },
                { midX, minDim.y, midZ }, { midX, maxDim.y, midZ },
                { minDim.x, midY, midZ }, { maxDim.x, midY, midZ },
                { minDim.x, minDim.y, minDim.z }, { minDim.x, minDim.y, maxDim.z },
                { minDim.x, maxDim.y, minDim.z }, { minDim.x, maxDim.y, maxDim.z },
                { maxDim.x, minDim.y, minDim.z }, { maxDim.x, minDim.y, maxDim.z },
                { maxDim.x, maxDim.y, minDim.z }, { maxDim.x, maxDim.y, maxDim.z },
            }
            local bestOrigin, bestDist
            for _, candidate in ipairs(candidates) do
                local point = GetOffsetFromEntityInWorldCoords(step.entity, candidate[1], candidate[2], candidate[3])
                local dx, dy, dz = target.x - point.x, target.y - point.y, target.z - point.z
                local dist = (dx * dx) + (dy * dy) + (dz * dz)
                if not bestDist or dist < bestDist then
                    bestOrigin = point
                    bestDist = dist
                end
            end
            origin = bestOrigin or origin
        end
    end

    local direction = PugBurgerAssemblyNormalizeVector(vector3(target.x - origin.x, target.y - origin.y, target.z - origin.z))
    if not direction then return end

    local anchorPush = tonumber(fxData.anchorPushToTarget) or 0.0
    if anchorPush ~= 0.0 then
        origin = vector3(
            origin.x + (direction.x * anchorPush),
            origin.y + (direction.y * anchorPush),
            origin.z + (direction.z * anchorPush)
        )
        direction = PugBurgerAssemblyNormalizeVector(vector3(target.x - origin.x, target.y - origin.y, target.z - origin.z))
        if not direction then return end
    end

    local side = PugBurgerAssemblyNormalizeVector(PugBurgerAssemblyCross(direction, vector3(0.0, 0.0, 1.0)))
        or PugBurgerAssemblyNormalizeVector(PugBurgerAssemblyRotateOffset({ x = 1.0, y = 0.0, z = 0.0 }, state.heading or 0.0))
    if not side then return end

    local sideTwo = PugBurgerAssemblyNormalizeVector(PugBurgerAssemblyCross(direction, side)) or side
    local color = type(step and step.pourFxColor) == "table" and step.pourFxColor or {}
    local r = math.floor(math.max(0.0, math.min(1.0, tonumber(color.r or color[1]) or 0.72)) * 255)
    local g = math.floor(math.max(0.0, math.min(1.0, tonumber(color.g or color[2]) or 0.0)) * 255)
    local b = math.floor(math.max(0.0, math.min(1.0, tonumber(color.b or color[3]) or 1.0)) * 255)
    local a = math.floor(math.max(0.0, math.min(1.0, tonumber(fxData.alpha) or tonumber(color.a or color.alpha or color[4]) or 0.72)) * 255)
    local secondaryAlpha = math.max(0.0, math.min(1.0, tonumber(fxData.secondaryAlpha) or 0.72))
    local sourceHalf = (tonumber(fxData.sourceWidth) or tonumber(fxData.width) or 0.010) * 0.5
    local targetHalf = (tonumber(fxData.targetWidth) or tonumber(fxData.width) or 0.010) * 0.5

    local function point(base, axis, amount)
        return vector3(base.x + (axis.x * amount), base.y + (axis.y * amount), base.z + (axis.z * amount))
    end

    local function drawQuad(axis, alpha, from, to, fromHalf, toHalf)
        local o1 = point(from, axis, fromHalf)
        local o2 = point(from, axis, -fromHalf)
        local t1 = point(to, axis, toHalf)
        local t2 = point(to, axis, -toHalf)
        DrawPoly(o1.x, o1.y, o1.z, o2.x, o2.y, o2.z, t2.x, t2.y, t2.z, r, g, b, alpha)
        DrawPoly(o1.x, o1.y, o1.z, t2.x, t2.y, t2.z, t1.x, t1.y, t1.z, r, g, b, alpha)
        DrawPoly(t2.x, t2.y, t2.z, o2.x, o2.y, o2.z, o1.x, o1.y, o1.z, r, g, b, alpha)
        DrawPoly(t1.x, t1.y, t1.z, t2.x, t2.y, t2.z, o1.x, o1.y, o1.z, r, g, b, alpha)
    end

    local function bezierPoint(from, control, to, t)
        local inv = 1.0 - t
        local a1 = inv * inv
        local a2 = 2.0 * inv * t
        local a3 = t * t
        return vector3(
            (from.x * a1) + (control.x * a2) + (to.x * a3),
            (from.y * a1) + (control.y * a2) + (to.y * a3),
            (from.z * a1) + (control.z * a2) + (to.z * a3)
        )
    end

    local function drawStream(axis, alpha)
        local sourceOutLength = math.max(0.0, tonumber(fxData.sourceOutLength) or 0.0)
        local streamOrigin = origin
        if sourceOutLength > 0.0 then
            streamOrigin = vector3(
                origin.x + (direction.x * sourceOutLength),
                origin.y + (direction.y * sourceOutLength),
                origin.z + (direction.z * sourceOutLength)
            )
            local mouthHalf = ((tonumber(fxData.sourceMouthWidth) or ((sourceHalf * 2.0) * 1.2)) * 0.5)
            drawQuad(axis, alpha, origin, streamOrigin, mouthHalf, sourceHalf)
        end

        local segments = math.floor(tonumber(fxData.segments) or 1)
        if segments < 1 then segments = 1 end
        if segments > 6 then segments = 6 end

        local curveOffset = type(fxData.curveOffset) == "table"
            and PugBurgerAssemblyRotateOffset(fxData.curveOffset, state.heading or 0.0)
            or nil

        if not curveOffset and segments <= 1 then
            drawQuad(axis, alpha, streamOrigin, target, sourceHalf, targetHalf)
            return
        end

        local control = vector3(
            (streamOrigin.x + target.x) * 0.5,
            (streamOrigin.y + target.y) * 0.5,
            (streamOrigin.z + target.z) * 0.5
        )
        if curveOffset then
            control = vector3(control.x + curveOffset.x, control.y + curveOffset.y, control.z + curveOffset.z)
        end

        local previousPoint = streamOrigin
        local previousHalf = sourceHalf
        for i = 1, segments do
            local t = i / segments
            local nextPoint = bezierPoint(streamOrigin, control, target, t)
            local nextHalf = sourceHalf + ((targetHalf - sourceHalf) * t)
            drawQuad(axis, alpha, previousPoint, nextPoint, previousHalf, nextHalf)
            previousPoint = nextPoint
            previousHalf = nextHalf
        end
    end

    drawStream(side, a)
    drawStream(sideTwo, math.floor(a * secondaryAlpha))
end

PugDrinkAssemblyPourFxWorldRotation = function(state, step, rx, ry, rz, followEntityRotation)
    rx = tonumber(rx) or 0.0
    ry = tonumber(ry) or 0.0
    rz = tonumber(rz) or 0.0

    if followEntityRotation == true and step and step.entity and DoesEntityExist(step.entity) then
        local rot = GetEntityRotation(step.entity, 2)
        return (tonumber(rot.x) or 0.0) + rx,
            (tonumber(rot.y) or 0.0) + ry,
            (tonumber(rot.z) or 0.0) + rz
    end

    return rx, ry, (tonumber(state and state.heading) or 0.0) + rz
end

local function PugDrinkAssemblyUpdatePourFx(state, step)
    if state and state.drinkPourFxRibbon then
        PugDrinkAssemblyDrawRibbonPourFx(state, step)
    end

    if state and state.drinkPourFxNonLooped then
        PugDrinkAssemblyEmitNonLoopedPourFx(state, step)
        return
    end

    if not state or not state.drinkPourFxHandle or not state.drinkPourFxWorldSpace then return end
    if not SetParticleFxLoopedOffsets then return end

    local fxData = state.drinkPourFxWorldSpace
    local origin = PugDrinkAssemblyPourFxWorldOrigin(state, step, fxData.ox, fxData.oy, fxData.oz, fxData.worldOffset)
    if not origin then return end

    local rx, ry, rz = PugDrinkAssemblyPourFxWorldRotation(state, step, fxData.rx, fxData.ry, fxData.rz, fxData.followEntityRotation)
    SetParticleFxLoopedOffsets(
        state.drinkPourFxHandle,
        origin.x,
        origin.y,
        origin.z,
        rx,
        ry,
        rz
    )
    PugDrinkAssemblyApplyPourFxColor(state, step)
end

local function PugDrinkAssemblyStopPourFx(state)
    state = state or ActiveBurgerAssembly
    if not state then return end

    local handle = state.drinkPourFxHandle
    if handle then
        local exists = DoesParticleFxLoopedExist and DoesParticleFxLoopedExist(handle)
        if exists and StopParticleFxLooped then
            pcall(StopParticleFxLooped, handle, false)
        elseif RemoveParticleFx then
            pcall(RemoveParticleFx, handle, false)
        end
    end

    state.drinkPourFxHandle = nil
    state.drinkPourFxWorldSpace = nil
    state.drinkPourFxNonLooped = nil
    state.drinkPourFxRibbon = nil
end

local function PugDrinkAssemblyStartPourFx(state, step)
    if not state or not step or not step.entity or not DoesEntityExist(step.entity) then return end

    local fx = type(step.pourFx) == "table" and step.pourFx or {}
    local useRibbonStream = fx.ribbonStream == true or fx.RibbonStream == true
    local useVisualStream = fx.visualStream == true or fx.VisualStream == true
    local function setRibbonPourFx()
        local offset = step.pourFxOffset or PUG_DRINK_ASSEMBLY_POUR_ONE_FX_OFFSET
        state.drinkPourFxRibbon = {
            ox = tonumber(offset.x or offset[1]) or 0.0,
            oy = tonumber(offset.y or offset[2]) or 0.0,
            oz = tonumber(offset.z or offset[3]) or 0.0,
            targetOffset = fx.targetOffset or fx.TargetOffset or { x = 0.0, y = -0.010, z = 0.135 },
            worldOffset = fx.worldOffset or fx.WorldOffset,
            width = fx.width or fx.Width,
            sourceWidth = fx.sourceWidth or fx.SourceWidth,
            targetWidth = fx.targetWidth or fx.TargetWidth,
            sourceMouthWidth = fx.sourceMouthWidth or fx.SourceMouthWidth,
            sourceOutLength = fx.sourceOutLength or fx.SourceOutLength,
            anchorToTarget = fx.anchorToTarget == true or fx.AnchorToTarget == true,
            anchorPushToTarget = fx.anchorPushToTarget or fx.AnchorPushToTarget,
            segments = fx.segments or fx.Segments,
            curveOffset = fx.curveOffset or fx.CurveOffset,
            alpha = fx.alpha or fx.Alpha,
            secondaryAlpha = fx.secondaryAlpha or fx.SecondaryAlpha,
        }
    end

    if useRibbonStream then
        PugDrinkAssemblyStopPourFx(state)
        setRibbonPourFx()
        return
    end

    if not RequestNamedPtfxAsset or not HasNamedPtfxAssetLoaded or not UseParticleFxAssetNextCall then
        if useVisualStream then
            PugDrinkAssemblyStopPourFx(state)
            setRibbonPourFx()
        end
        return
    end

    local useNonLooped = fx.nonLooped == true or fx.NonLooped == true
    if useNonLooped then
        if not StartParticleFxNonLoopedAtCoord then return end
    elseif not StartParticleFxLoopedOnEntity and not StartParticleFxLoopedAtCoord then
        return
    end

    local fxAsset = fx.asset or PUG_DRINK_ASSEMBLY_POUR_FX_ASSET
    local fxName = fx.name or PUG_DRINK_ASSEMBLY_POUR_FX_NAME
    local fxScale = tonumber(fx.scale) or PUG_DRINK_ASSEMBLY_POUR_FX_SCALE
    local fxScaleX = tonumber(fx.scaleX) or PUG_DRINK_ASSEMBLY_POUR_FX_SCALE_X
    local fxRotation = fx.rotation or fx.Rotation or PUG_DRINK_ASSEMBLY_POUR_FX_ROTATION or { x = 92.0, y = 0.0, z = 0.0 }

    if not HasNamedPtfxAssetLoaded(fxAsset) then
        RequestNamedPtfxAsset(fxAsset)
        local timeout = GetGameTimer() + 1000
        while ActiveBurgerAssembly == state and not HasNamedPtfxAssetLoaded(fxAsset) and GetGameTimer() < timeout do
            Wait(0)
        end
    end

    if ActiveBurgerAssembly ~= state or not HasNamedPtfxAssetLoaded(fxAsset) then
        if ActiveBurgerAssembly == state and useVisualStream then
            PugDrinkAssemblyStopPourFx(state)
            setRibbonPourFx()
        end
        return
    end

    PugDrinkAssemblyStopPourFx(state)
    if useVisualStream then
        setRibbonPourFx()
    end

    local offset = step.pourFxOffset or PUG_DRINK_ASSEMBLY_POUR_ONE_FX_OFFSET
    local ox = tonumber(offset.x or offset[1]) or 0.0
    local oy = tonumber(offset.y or offset[2]) or 0.0
    local oz = tonumber(offset.z or offset[3]) or 0.0
    local rx = tonumber(fxRotation.x or fxRotation[1]) or 92.0
    local ry = tonumber(fxRotation.y or fxRotation[2]) or 0.0
    local rz = tonumber(fxRotation.z or fxRotation[3]) or 0.0
    local useWorldSpace = fx.worldSpace == true or fx.WorldSpace == true

    if useNonLooped then
        state.drinkPourFxNonLooped = {
            asset = fxAsset,
            name = fxName,
            scale = fxScale,
            interval = tonumber(fx.interval or fx.Interval) or 65,
            ox = ox,
            oy = oy,
            oz = oz,
            rx = rx,
            ry = ry,
            rz = rz,
            xAxis = fx.xAxis == true or fx.XAxis == true,
            yAxis = fx.yAxis == true or fx.YAxis == true,
            zAxis = fx.zAxis == true or fx.ZAxis == true,
            bursts = fx.bursts or fx.Bursts,
            spread = fx.spread or fx.Spread,
            worldOffset = fx.worldOffset or fx.WorldOffset,
            followEntityRotation = fx.followEntityRotation == true or fx.FollowEntityRotation == true,
            nextAt = 0,
        }
        PugDrinkAssemblyEmitNonLoopedPourFx(state, step)
        return
    end

    if StartParticleFxLoopedOnEntity and not useWorldSpace then
        UseParticleFxAssetNextCall(fxAsset)
        state.drinkPourFxHandle = StartParticleFxLoopedOnEntity(
            fxName,
            step.entity,
            ox,
            oy,
            oz,
            rx,
            ry,
            rz,
            fxScale,
            false,
            false,
            false
        )
    else
        local worldOffset = fx.worldOffset or fx.WorldOffset
        local origin = PugDrinkAssemblyPourFxWorldOrigin(state, step, ox, oy, oz, worldOffset)
        if not origin then return end
        local followEntityRotation = fx.followEntityRotation == true or fx.FollowEntityRotation == true
        local worldRx, worldRy, worldRz = PugDrinkAssemblyPourFxWorldRotation(state, step, rx, ry, rz, followEntityRotation)
        UseParticleFxAssetNextCall(fxAsset)
        state.drinkPourFxHandle = StartParticleFxLoopedAtCoord(
            fxName,
            origin.x,
            origin.y,
            origin.z,
            worldRx,
            worldRy,
            worldRz,
            fxScale,
            false,
            false,
            false,
            false
        )
        state.drinkPourFxWorldSpace = {
            originX = origin.x,
            originY = origin.y,
            originZ = origin.z,
            followStartZ = origin.z,
            ox = ox,
            oy = oy,
            oz = oz,
            rx = rx,
            ry = ry,
            rz = rz,
            worldOffset = worldOffset,
            followEntityRotation = followEntityRotation,
        }
    end

    if state.drinkPourFxHandle and DoesParticleFxLoopedExist and DoesParticleFxLoopedExist(state.drinkPourFxHandle) then
        if SetParticleFxLoopedScale then
            SetParticleFxLoopedScale(state.drinkPourFxHandle, fxScale)
        end
        if SetParticleFxLoopedEvolution then
            SetParticleFxLoopedEvolution(state.drinkPourFxHandle, "ScaleX", fxScaleX, false)
        end
        PugDrinkAssemblyApplyPourFxColor(state, step)
    end
end

local function PugBurgerAssemblyDeleteProps(state)
    state = state or ActiveBurgerAssembly
    if not state then return end

    PugFriesAssemblyStopSaltFx(state)
    PugBurgerAssemblyStopCookFx(state)
    PugDrinkAssemblyStopPourFx(state)

    if type(state.steps) == "table" then
        for _, step in ipairs(state.steps) do
            if step.entity and DoesEntityExist(step.entity) then
                PugBurgerAssemblySetEntityOutline(step.entity, false)
                PugTargets_DeleteEntity(step.entity)
            end
            step.entity = nil
        end
    end

    if type(state.staticProps) == "table" then
        for _, ent in ipairs(state.staticProps) do
            if ent and ent ~= 0 and DoesEntityExist(ent) then
                PugBurgerAssemblySetEntityOutline(ent, false)
                PugTargets_DeleteEntity(ent)
            end
        end
        state.staticProps = {}
    end
    state.currentOutlineEntity = nil
    state.saltOutlineEntity = nil
    state.drinkOutlineEntity = nil
    state.placementGhostEntity = nil
    state.placementGhostStepId = nil
end

local function PugBurgerAssemblyBuildPayload(state)
    state = state or ActiveBurgerAssembly
    if not state then return nil end

    local steps = {}
    for index, step in ipairs(state.steps or {}) do
        local isCurrent = index == state.currentIndex
        local statusText = step.statusText or (isCurrent and "Now" or "")
        if isCurrent and not state.cooking and step.status == "ready" then
            if step.action == "grill" then
                statusText = "Grill"
            elseif step.action == "salt" then
                statusText = step.statusText or "Click"
            elseif step.action == "cheese" then
                statusText = step.statusText or "Sprinkle"
            elseif step.action == "pour" then
                statusText = step.statusText or "Pour"
            elseif step.action == "seal" then
                statusText = step.statusText or "Seal"
            else
                statusText = "Move"
            end
        end

        steps[#steps + 1] = {
            id = step.id,
            label = step.label,
            kind = step.kind,
            status = step.status or "waiting",
            statusText = statusText,
        }
    end

    local current = state.steps and state.steps[state.currentIndex]
    local progress = 0
    if state.totalSteps and state.totalSteps > 0 then
        progress = ((math.max(0, (state.currentIndex or 1) - 1)) / state.totalSteps) * 100.0
    end

    local hint = state.defaultHint or "Use the mouse to move the burger props."
    local statusText = "World props"
    local stage = "assemble"
    if current then
        if current.action == "grill" then
            stage = "grill"
            hint = "Drag the raw meat prop onto the grill and wait for it to cook."
            statusText = "Cook meat first"
        elseif current.action == "pour" then
            hint = current.hint or "Drag the drink pourer over the cup."
            statusText = state.pouring and (state.drinkPouringLabel or "Pouring drink") or (state.drinkRunLabel or "Pour drink")
        elseif current.action == "seal" then
            stage = "seal"
            hint = current.hint or "Hold and drag across the top of the open bag to seal it."
            statusText = current.statusText or "Seal Bag"
            if state.totalSteps and state.totalSteps > 0 then
                progress = (((math.max(0, (state.currentIndex or 1) - 1)) + (tonumber(state.sealProgress) or 0.0)) / state.totalSteps) * 100.0
            end
        else
            hint = current.hint or ("Drag %s onto the %s."):format(current.label or "the next burger prop", state.assemblyTargetLabel or "plate")
            statusText = current.statusHint or ("Next: %s"):format(current.label or "Burger Prop")
        end
    else
        progress = 100
        statusText = "Complete"
        hint = state.completeHint or "Burger complete."
    end

    return {
        type = "burgerAssembly",
        action = "update",
        title = state.title or "Burger Assembly",
        subtitle = state.subtitle or "Build the burger with the world props.",
        icon = state.icon or "fa-solid fa-burger",
        stage = stage,
        steps = steps,
        progress = progress,
        statusText = statusText,
        hint = hint,
        uiTranslation = PugBusinessCreatorUiTranslationConfig(),
    }
end

local function PugBurgerAssemblySendUpdate()
    local payload = PugBurgerAssemblyBuildPayload()
    if payload then SendNUIMessage(payload) end
end

local function PugBurgerAssemblySendDebug(state)
    if not state then return end

    local step = state.selected
    if not step and state.steps then
        step = state.steps[state.currentIndex]
    end

    if not step or not step.entity or not DoesEntityExist(step.entity) then
        if state.debugVisible then
            state.debugVisible = false
            SendNUIMessage({ type = "burgerAssembly", action = "debug", visible = false })
        end
        return
    end

    local coords = GetEntityCoords(step.entity)
    local onScreen, sx, sy = World3dToScreen2d(coords.x, coords.y, coords.z + 0.18)
    if onScreen then
        state.debugVisible = true
        SendNUIMessage({
            type = "burgerAssembly",
            action = "debug",
            visible = true,
            x = sx,
            y = sy,
            text = ("UI thinks: %s"):format(step.label or "Burger prop"),
        })
    elseif state.debugVisible then
        state.debugVisible = false
        SendNUIMessage({ type = "burgerAssembly", action = "debug", visible = false })
    end
end

local function PugBurgerAssemblyApplyRotation(state, step)
    if not state or not step or not step.entity or not DoesEntityExist(step.entity) then return end

    if type(step.worldRotation) == "table" then
        PugBurgerAssemblyApplyEntityRotation(
            step.entity,
            tonumber(step.worldRotation.x or step.worldRotation[1]) or 0.0,
            tonumber(step.worldRotation.y or step.worldRotation[2]) or 0.0,
            tonumber(step.worldRotation.z or step.worldRotation[3]) or 0.0
        )
        PugBurgerAssemblyApplyStepScale(step)
        return
    end

    local rotation = step.rotation or {}
    local pitch = tonumber(rotation.x or rotation[1]) or 0.0
    local roll = tonumber(rotation.y or rotation[2]) or 0.0
    local yaw = (tonumber(state.heading) or 0.0) + (tonumber(rotation.z or rotation[3]) or 0.0)
    PugBurgerAssemblyApplyEntityRotation(step.entity, pitch, roll, yaw)
    PugBurgerAssemblyApplyStepScale(step)
end

local function PugBurgerAssemblySpawnStaticPropAt(state, modelName, pos, rotation, scale)
    if not state then return nil end
    if type(modelName) ~= "string" and type(modelName) ~= "table" then return nil end
    if type(modelName) == "string" and modelName == "" then return nil end
    if not pos then return nil end

    local model = PugBurgerAssemblyModel(modelName)
    if not model then
        print(("Burger assembly failed to load static prop: %s"):format(type(modelName) == "table" and "model list" or tostring(modelName)))
        return nil
    end

    RequestCollisionAtCoord(pos.x, pos.y, pos.z)
    local ent = CreateObjectNoOffset and CreateObjectNoOffset(model, pos.x, pos.y, pos.z, false, false, false) or 0
    if not ent or ent == 0 then
        ent = CreateObject(model, pos.x, pos.y, pos.z, false, false, false)
    end

    if ent and ent ~= 0 and DoesEntityExist(ent) then
        local rot = rotation or {}
        SetEntityAsMissionEntity(ent, true, true)
        SetEntityVisible(ent, true, false)
        SetEntityAlpha(ent, 255, false)
        if SetEntityLodDist then SetEntityLodDist(ent, 1000) end
        PugBurgerAssemblyApplyEntityRotation(
            ent,
            tonumber(rot.x or rot[1]) or 0.0,
            tonumber(rot.y or rot[2]) or 0.0,
            tonumber(rot.z or rot[3]) or 0.0
        )
        PugBurgerAssemblyApplyScale(ent, scale)
        SetEntityCollision(ent, false, false)
        SetEntityInvincible(ent, true)
        FreezeEntityPosition(ent, true)
        state.staticProps = state.staticProps or {}
        state.staticProps[#state.staticProps + 1] = ent
    end

    SetModelAsNoLongerNeeded(model)
    return ent
end

local function PugBurgerAssemblySpawnStaticProp(state, modelName, offset, rotation, scale)
    if not state then return nil end
    local pos = PugBurgerAssemblyWorld(state.base, state.heading, offset)
    local rot = rotation or {}
    return PugBurgerAssemblySpawnStaticPropAt(state, modelName, pos, {
        x = tonumber(rot.x or rot[1]) or 0.0,
        y = tonumber(rot.y or rot[2]) or 0.0,
        z = (tonumber(state.heading) or 0.0) + (tonumber(rot.z or rot[3]) or 0.0),
    }, scale)
end

local function PugBurgerAssemblySpawnStepEntity(state, step, pos)
    if not state or not step or not pos then return nil end

    local modelNames = PugBurgerAssemblyModelNames(step.model)
    for _, modelName in ipairs(modelNames) do
        local model = PugBurgerAssemblyModel(modelName)
        if model then
            RequestCollisionAtCoord(pos.x, pos.y, pos.z)
            local ent = CreateObjectNoOffset and CreateObjectNoOffset(model, pos.x, pos.y, pos.z, false, false, false) or 0
            if not ent or ent == 0 then
                ent = CreateObject(model, pos.x, pos.y, pos.z, false, false, false)
            end

            if ent and ent ~= 0 and DoesEntityExist(ent) then
                step.entity = ent
                step.loadedModelName = modelName
                SetEntityAsMissionEntity(ent, true, true)
                SetEntityVisible(ent, true, false)
                SetEntityAlpha(ent, 255, false)
                if SetEntityLodDist then SetEntityLodDist(ent, 1000) end
                PugBurgerAssemblyApplyRotation(state, step)
                PugBurgerAssemblyApplyScale(ent, step.scale or step.Scale)
                SetEntityCollision(ent, false, false)
                SetEntityInvincible(ent, true)
                FreezeEntityPosition(ent, true)
                SetModelAsNoLongerNeeded(model)
                return ent
            end

            SetModelAsNoLongerNeeded(model)
        end
    end

    print(("Burger assembly failed to spawn prop for step: %s"):format(tostring(step.label or step.id or "unknown")))
    return nil
end

local function PugBurgerAssemblyCreateStepProp(state, step)
    if not state or not step or step.usesCooked or step.action == "seal" then return end

    if step.action == "cheese" then
        step.cheesePlaced = 0
        step.cheeseLayerCounts = { inner = 0, outer = 0 }
        step.cheeseSlots = { inner = {}, outer = {} }
        step.cheeseEntities = {}
        step.statusHint = ("Cheese 0/%d"):format(tonumber(step.cheeseRequired) or PUG_PIZZA_ASSEMBLY_CHEESE_REQUIRED)
    end

    local pos = step.sourceWorld or PugBurgerAssemblyWorld(state.base, state.heading, step.sourceOffset or { x = 0.0, y = 0.0, z = 0.08 })
    local ent = PugBurgerAssemblySpawnStepEntity(state, step, pos)
    if ent and ent ~= 0 then
        step.home = pos
        step.status = "ready"
        step.statusText = "Ready"
        if step.action == "cheese" then
            local required = tonumber(step.cheeseRequired) or PUG_PIZZA_ASSEMBLY_CHEESE_REQUIRED
            step.statusText = ("Cheese 0/%d"):format(required)
            step.statusHint = step.statusText
        end
    end
end

local function PugBurgerAssemblyFindStep(id)
    local state = ActiveBurgerAssembly
    if not state then return nil end
    for _, step in ipairs(state.steps or {}) do
        if step.id == id then return step end
    end
    return nil
end

local function PugBurgerAssemblyCanSelect(step)
    local state = ActiveBurgerAssembly
    if not state or not step or state.cooking then return false end
    local current = state.steps[state.currentIndex]
    return current and current.id == step.id and step.entity and DoesEntityExist(step.entity)
end

local function PugBurgerAssemblyMoveStep(step, coords)
    if not step or not step.entity or not DoesEntityExist(step.entity) or not coords then return end
    SetEntityCoords(step.entity, coords.x, coords.y, coords.z, false, false, false, false)
end

function PugBurgerAssemblyUpdateWeightedDrag(state)
    if not state or not state.selected then return end

    local step = state.selected
    if not step or not step.entity or not DoesEntityExist(step.entity) or not step.dragTarget then return end

    if (state.assemblyMode == "fries" or state.assemblyMode == "nuggets" or state.assemblyMode == "pizza") and step.action == "salt" and not state.saltRaised then
        PugBurgerAssemblyApplyEntityRotation(step.entity, 68.0, 0.0, state.heading or 0.0)
    elseif state.assemblyMode == "drink" and step.kind == "ice" then
        local _, rot = PugDrinkAssemblyIcePlacementTransform(state, step)
        PugBurgerAssemblyApplyEntityRotation(step.entity, rot and rot.x or 0.0, rot and rot.y or 0.0, rot and rot.z or state.heading or 0.0)
        PugBurgerAssemblyApplyStepScale(step)
    elseif state.assemblyMode == "drink" and step.action == "pour" then
        local rot = PugDrinkAssemblyPourRotation(state, step)
        PugBurgerAssemblyApplyEntityRotation(step.entity, rot.x, rot.y, rot.z)
    elseif state.assemblyMode == "nuggets" and step.kind == "nugget" then
        PugBurgerAssemblyApplyEntityRotation(step.entity, 90.0, 0.0, state.heading or 0.0)
        PugBurgerAssemblyApplyStepScale(step)
    end

    local target = step.dragTarget
    local current = GetEntityCoords(step.entity)
    local dx = target.x - current.x
    local dy = target.y - current.y
    local dz = target.z - current.z
    local snap = tonumber(state.dragSnapDistance) or PUG_BURGER_ASSEMBLY_DRAG_SNAP_DISTANCE

    if ((dx * dx) + (dy * dy) + (dz * dz)) <= (snap * snap) then
        PugBurgerAssemblyMoveStep(step, target)
        if state.assemblyMode == "pizza" and step.action == "cheese" then
            PugPizzaAssemblyUpdateCheeseTrail(state, step)
        end
        return
    end

    local follow = tonumber(state.dragFollow) or PUG_BURGER_ASSEMBLY_DRAG_FOLLOW
    follow = math.max(0.02, math.min(1.0, follow))
    PugBurgerAssemblyMoveStep(step, vector3(
        current.x + (dx * follow),
        current.y + (dy * follow),
        current.z + (dz * follow)
    ))
    if state.assemblyMode == "pizza" and step.action == "cheese" then
        PugPizzaAssemblyUpdateCheeseTrail(state, step)
    end
end

local function PugBurgerAssemblyStackPosition(state, stackIndex)
    if not state then return nil end
    stackIndex = tonumber(stackIndex) or tonumber(state.stackCount) or 0
    if state.stackWorld then
        return vector3(state.stackWorld.x, state.stackWorld.y, state.stackWorld.z + (stackIndex * 0.025))
    end
    return PugBurgerAssemblyWorld(state.base, state.heading, {
        x = PUG_BURGER_ASSEMBLY_STACK_OFFSET.x,
        y = PUG_BURGER_ASSEMBLY_STACK_OFFSET.y,
        z = PUG_BURGER_ASSEMBLY_STACK_OFFSET.z + (stackIndex * 0.025),
    })
end

local function PugBurgerAssemblyGrillPosition(state)
    if not state then return nil end
    if state.grillWorld then return state.grillWorld end
    return PugBurgerAssemblyWorld(state.base, state.heading, PUG_BURGER_ASSEMBLY_GRILL_OFFSET)
end

function PugDrinkAssemblyCupPosition(state)
    if not state then return nil end
    if state.stackWorld then return state.stackWorld end
    return PugBurgerAssemblyWorld(state.base, state.heading, PUG_DRINK_ASSEMBLY_CUP_PLACE_OFFSET)
end

local function PugDrinkAssemblyPourHoverOffset(step)
    if step and type(step.pourHoverOffset) == "table" then
        return step.pourHoverOffset
    end
    if step and (step.id == "drink_pour_2" or tonumber(step.layoutIndex) == 3) then
        return PUG_DRINK_ASSEMBLY_POUR_TWO_HOVER_OFFSET or PUG_DRINK_ASSEMBLY_POUR_HOVER_OFFSET
    end
    if step and (step.id == "drink_pour_1" or tonumber(step.layoutIndex) == 2) then
        return PUG_DRINK_ASSEMBLY_POUR_ONE_HOVER_OFFSET or PUG_DRINK_ASSEMBLY_POUR_HOVER_OFFSET
    end
    return PUG_DRINK_ASSEMBLY_POUR_HOVER_OFFSET or PUG_DRINK_ASSEMBLY_POUR_ONE_HOVER_OFFSET
end

function PugDrinkAssemblyPourPosition(state, step)
    local cup = PugDrinkAssemblyCupPosition(state)
    if not cup then return nil end
    local offset = PugBurgerAssemblyRotateOffset(PugDrinkAssemblyPourHoverOffset(step), state and state.heading or 0.0)
    return vector3(cup.x + offset.x, cup.y + offset.y, cup.z + offset.z)
end

function PugDrinkAssemblyPourRotation(state, step)
    local rot = (step and type(step.pourRotation) == "table" and step.pourRotation) or PUG_DRINK_ASSEMBLY_POUR_ROTATION or { x = 68.0, y = 0.0, z = 0.0 }
    return {
        x = tonumber(rot.x or rot[1]) or 68.0,
        y = tonumber(rot.y or rot[2]) or 0.0,
        z = (tonumber(state and state.heading) or 0.0) + (tonumber(rot.z or rot[3]) or 0.0),
    }
end

function PugDrinkAssemblyIcePlacementTransform(state, step, iceIndex)
    if not state then return nil, nil end

    local cup = PugDrinkAssemblyCupPosition(state)
    if not cup then return nil, nil end

    iceIndex = math.max(1, math.floor(tonumber(iceIndex) or tonumber(step and step.iceIndex) or ((tonumber(state.drinkIceCount) or 0) + 1)))
    local offsets = PUG_DRINK_ASSEMBLY_ICE_PLACEMENT_OFFSETS or {}
    local offset = (step and step.placementOffset) or offsets[math.min(iceIndex, #offsets)] or offsets[#offsets] or { x = 0.0, y = 0.0, z = 0.066, p = 0.0, r = 0.0 }
    local rotated = PugBurgerAssemblyRotateOffset(offset, state.heading or 0.0)
    local pos = vector3(
        cup.x + rotated.x,
        cup.y + rotated.y,
        cup.z + (tonumber(offset.z or offset[3]) or 0.066)
    )

    local pitch = tonumber(offset.p or offset.pitch or offset[4]) or 0.0
    local roll = tonumber(offset.roll or offset.yRot or offset[5]) or 0.0
    local yaw = tonumber(offset.r or offset.yaw or offset[6]) or 0.0

    return pos, {
        x = pitch,
        y = roll,
        z = (tonumber(state.heading) or 0.0) + yaw,
    }
end

function PugDrinkAssemblySetPourPose(state, step, progress)
    if not state or not step or not step.entity or not DoesEntityExist(step.entity) then return end

    progress = math.max(0.0, math.min(1.0, tonumber(progress) or 0.0))
    local pourPos = PugDrinkAssemblyPourPosition(state, step)
    if not pourPos then return end

    local startPos = step.pourStartCoords or pourPos
    local t = math.min(1.0, progress / 0.18)
    local ease = (t * t) * (3.0 - (2.0 * t))
    local bob = progress > 0.18 and (math.sin(progress * math.pi * 8.0) * 0.004) or 0.0
    local pos = vector3(
        startPos.x + ((pourPos.x - startPos.x) * ease),
        startPos.y + ((pourPos.y - startPos.y) * ease),
        startPos.z + ((pourPos.z - startPos.z) * ease) + bob
    )

    local startRot = step.pourStartRotation or PugBurgerAssemblyStepPlacementRotation(state, step)
    local pourRot = PugDrinkAssemblyPourRotation(state, step)
    local wobble = progress > 0.22 and math.sin(progress * math.pi * 9.0) or 0.0
    local rot = {
        x = (tonumber(startRot.x) or 0.0) + (((tonumber(pourRot.x) or 0.0) - (tonumber(startRot.x) or 0.0)) * ease) + (wobble * 3.5),
        y = (tonumber(startRot.y) or 0.0) + (((tonumber(pourRot.y) or 0.0) - (tonumber(startRot.y) or 0.0)) * ease),
        z = (tonumber(startRot.z) or 0.0) + (((tonumber(pourRot.z) or 0.0) - (tonumber(startRot.z) or 0.0)) * ease) + (wobble * 1.6),
    }

    PugBurgerAssemblyMoveStep(step, pos)
    PugBurgerAssemblyApplyEntityRotation(step.entity, rot.x, rot.y, rot.z)
end

local function PugBurgerAssemblyDragCoords(state, step, coords)
    if not state or not step or not coords then return coords end

    if step.action == "salt" and (state.assemblyMode == "fries" or state.assemblyMode == "nuggets" or state.assemblyMode == "pizza") and not state.saltRaised then
        local hover = PugFriesAssemblySaltShakePosition(state)
        if hover then
            if state.cursorScreenX and state.cursorScreenY then
                local raisedCoords = PugBurgerAssemblyScreenToWorld(state.cursorScreenX, state.cursorScreenY, hover.z)
                if raisedCoords then return raisedCoords end
            end
            return vector3(coords.x, coords.y, hover.z)
        end
    end

    if state.assemblyMode == "drink" then
        if step.action == "pour" then
            local pour = PugDrinkAssemblyPourPosition(state, step)
            if pour then
                if state.cursorScreenX and state.cursorScreenY then
                    local raisedCoords = PugBurgerAssemblyScreenToWorld(state.cursorScreenX, state.cursorScreenY, pour.z)
                    if raisedCoords then return raisedCoords end
                end
                return vector3(coords.x, coords.y, pour.z)
            end
        elseif step.action == "assemble" then
            local cup = PugDrinkAssemblyCupPosition(state)
            if cup then
                local hoverZ = cup.z + (tonumber(state.dragHoverZ) or PUG_DRINK_ASSEMBLY_DRAG_HOVER_Z)
                if step.kind == "ice" then
                    hoverZ = cup.z + (tonumber(step.dragHoverZ) or PUG_DRINK_ASSEMBLY_ICE_DRAG_HOVER_Z or 0.215)
                end
                if state.cursorScreenX and state.cursorScreenY then
                    local raisedCoords = PugBurgerAssemblyScreenToWorld(state.cursorScreenX, state.cursorScreenY, hoverZ)
                    if raisedCoords then return raisedCoords end
                end
                return vector3(coords.x, coords.y, hoverZ)
            end
        end
    end

    if state.assemblyMode == "bagged_food" and step.action == "assemble" then
        local bag = PugBaggedFoodAssemblyBagPosition(state)
        if bag then
            local guide = PugBaggedFoodAssemblyGuideTransform(state, step)
            local hoverZ = guide and guide.z or (bag.z + (tonumber(state.dragHoverZ) or PUG_BAGGED_FOOD_ASSEMBLY_DRAG_HOVER_Z))
            if state.cursorScreenX and state.cursorScreenY then
                local raisedCoords = PugBurgerAssemblyScreenToWorld(state.cursorScreenX, state.cursorScreenY, hoverZ)
                if raisedCoords then return raisedCoords end
            end
            return vector3(coords.x, coords.y, hoverZ)
        end
    end

    if step.action ~= "assemble" and step.action ~= "cheese" then return coords end

    if state.assemblyMode == "fries" or state.assemblyMode == "nuggets" then
        local container = PugFriesAssemblyContainerPosition(state)
        if container then
            local hoverZ = container.z + (tonumber(state.dragHoverZ) or PUG_FRIES_ASSEMBLY_DRAG_HOVER_Z)
            if state.cursorScreenX and state.cursorScreenY then
                local raisedCoords = PugBurgerAssemblyScreenToWorld(state.cursorScreenX, state.cursorScreenY, hoverZ)
                if raisedCoords then return raisedCoords end
            end
            return vector3(coords.x, coords.y, hoverZ)
        end
    end

    if state.assemblyMode == "pizza" then
        local pizza = PugPizzaAssemblyPizzaPosition(state)
        if pizza then
            local hoverZ = pizza.z + (tonumber(state.dragHoverZ) or PUG_PIZZA_ASSEMBLY_DRAG_HOVER_Z)
            if state.cursorScreenX and state.cursorScreenY then
                local raisedCoords = PugBurgerAssemblyScreenToWorld(state.cursorScreenX, state.cursorScreenY, hoverZ)
                if raisedCoords then return raisedCoords end
            end
            return vector3(coords.x, coords.y, hoverZ)
        end
    end

    local stackPos = PugBurgerAssemblyStackPosition(state, state.stackCount or 0)
    if not stackPos then return coords end
    return vector3(coords.x, coords.y, math.max(coords.z, stackPos.z))
end

function PugBurgerAssemblyStepPlacementRotation(state, step)
    state = state or ActiveBurgerAssembly
    if not step then return { x = 0.0, y = 0.0, z = state and state.heading or 0.0 } end

    if type(step.worldRotation) == "table" then
        return {
            x = tonumber(step.worldRotation.x or step.worldRotation[1]) or 0.0,
            y = tonumber(step.worldRotation.y or step.worldRotation[2]) or 0.0,
            z = tonumber(step.worldRotation.z or step.worldRotation[3]) or 0.0,
        }
    end

    local rotation = step.rotation or {}
    return {
        x = tonumber(rotation.x or rotation[1]) or 0.0,
        y = tonumber(rotation.y or rotation[2]) or 0.0,
        z = (tonumber(state and state.heading) or 0.0) + (tonumber(rotation.z or rotation[3]) or 0.0),
    }
end

function PugNuggetsAssemblyPlacementTransform(state, stackIndex)
    if not state then return nil, nil end

    local container = PugFriesAssemblyContainerPosition(state)
    if not container then return nil, nil end

    stackIndex = tonumber(stackIndex) or tonumber(state.stackCount) or 0
    local offsets = PUG_NUGGETS_ASSEMBLY_PLACEMENT_OFFSETS or {
        { x = -0.026, y = -0.018, z = 0.112, p = 90.0, r = -18.0 },
        { x = 0.0, y = -0.014, z = 0.122, p = 90.0, r = 10.0 },
        { x = 0.026, y = -0.004, z = 0.115, p = 90.0, r = 34.0 },
        { x = -0.014, y = 0.022, z = 0.132, p = 90.0, r = -36.0 },
        { x = 0.018, y = 0.024, z = 0.138, p = 90.0, r = 4.0 },
    }
    local offset = offsets[math.min(stackIndex + 1, #offsets)] or offsets[#offsets]
    local rotated = PugBurgerAssemblyRotateOffset(offset, state.heading or 0.0)
    local pos = vector3(container.x + rotated.x, container.y + rotated.y, container.z + offset.z)
    local rot = { x = offset.p or 0.0, y = 0.0, z = (state.heading or 0.0) + (offset.r or 0.0) }

    return pos, rot
end

function PugPizzaAssemblyPizzaPosition(state)
    if not state then return nil end
    if state.stackWorld then return state.stackWorld end
    return PugBurgerAssemblyWorld(state.base, state.heading, PUG_PIZZA_ASSEMBLY_BASE_OFFSET)
end

function PugPizzaAssemblyPlacementTransform(state, step, stackIndex)
    if not state or not step then return nil, nil end

    local pizza = PugPizzaAssemblyPizzaPosition(state)
    if not pizza then return nil, nil end

    local offset = step.placementOffset or { x = 0.0, y = 0.0, z = PUG_PIZZA_ASSEMBLY_TOPPING_Z }
    local rotated = PugBurgerAssemblyRotateOffset(offset, state.heading or 0.0)
    local pos = vector3(pizza.x + rotated.x, pizza.y + rotated.y, pizza.z + rotated.z)
    local rot = step.rotation or {}

    return pos, {
        x = tonumber(rot.x or rot[1]) or 0.0,
        y = tonumber(rot.y or rot[2]) or 0.0,
        z = (state.heading or 0.0) + (tonumber(rot.z or rot[3]) or 0.0),
    }
end

function PugPizzaAssemblyWorldToLocalOffset(state, world)
    if not state or not world then return nil end

    local pizza = PugPizzaAssemblyPizzaPosition(state)
    if not pizza then return nil end

    local dx = world.x - pizza.x
    local dy = world.y - pizza.y
    local rad = math.rad(tonumber(state.heading) or 0.0)
    local cosH = math.cos(rad)
    local sinH = math.sin(rad)

    return {
        x = (dx * cosH) + (dy * sinH),
        y = (-dx * sinH) + (dy * cosH),
        z = (world.z or pizza.z) - pizza.z,
    }
end

function PugPizzaAssemblyCheeseSlotTransform(state, layer, slot, layerRequired, index)
    if not state then return nil, nil end
    local pizza = PugPizzaAssemblyPizzaPosition(state)
    if not pizza then return nil, nil end

    local center = PUG_PIZZA_ASSEMBLY_CHEESE_CENTER_OFFSET or { x = 0.0, y = 0.0 }
    layerRequired = math.max(1, math.floor(tonumber(layerRequired) or PUG_PIZZA_ASSEMBLY_CHEESE_OUTER_REQUIRED))
    slot = math.max(1, math.min(layerRequired, math.floor(tonumber(slot) or 1)))
    index = math.max(1, math.floor(tonumber(index) or 1))
    layer = layer == "inner" and "inner" or "outer"

    local angleOffset = layer == "inner" and (math.pi / layerRequired) or 0.0
    local angle = (((slot - 1) / layerRequired) * math.pi * 2.0) + angleOffset
    local radiusX = layer == "inner" and PUG_PIZZA_ASSEMBLY_CHEESE_INNER_RADIUS_X or PUG_PIZZA_ASSEMBLY_CHEESE_OUTER_RADIUS_X
    local radiusY = layer == "inner" and PUG_PIZZA_ASSEMBLY_CHEESE_INNER_RADIUS_Y or PUG_PIZZA_ASSEMBLY_CHEESE_OUTER_RADIUS_Y

    if layer == "outer" then
        if slot % 3 == 0 then
            radiusX = radiusX - 0.014
            radiusY = radiusY - 0.010
        elseif slot % 2 == 0 then
            radiusX = radiusX + 0.010
            radiusY = radiusY + 0.007
        end
    else
        if slot % 2 == 0 then
            radiusX = radiusX + 0.006
            radiusY = radiusY + 0.004
        end
    end

    local offset = {
        x = (tonumber(center.x) or 0.0) + (math.cos(angle) * radiusX),
        y = (tonumber(center.y) or 0.0) + (math.sin(angle) * radiusY),
        z = PUG_PIZZA_ASSEMBLY_CHEESE_Z + ((index % 5) * 0.0006),
    }
    local rotated = PugBurgerAssemblyRotateOffset(offset, state.heading or 0.0)
    local pos = vector3(pizza.x + rotated.x, pizza.y + rotated.y, pizza.z + rotated.z)

    return pos, {
        x = 0.0,
        y = 0.0,
        z = (state.heading or 0.0) + math.deg(angle) + ((index % 2 == 0) and 22.0 or -18.0),
    }
end

function PugPizzaAssemblyClearCheeseTrail(state, step)
    state = state or ActiveBurgerAssembly
    if not state or not step then return end

    if type(step.cheeseEntities) == "table" then
        for _, ent in ipairs(step.cheeseEntities) do
            if type(state.staticProps) == "table" then
                for i = #state.staticProps, 1, -1 do
                    if state.staticProps[i] == ent then
                        table.remove(state.staticProps, i)
                    end
                end
            end
            if ent and ent ~= 0 and DoesEntityExist(ent) then
                PugTargets_DeleteEntity(ent)
            end
        end
    end

    local required = tonumber(step.cheeseRequired) or PUG_PIZZA_ASSEMBLY_CHEESE_REQUIRED
    step.cheeseEntities = {}
    step.cheeseSlots = { inner = {}, outer = {} }
    step.cheeseLayerCounts = { inner = 0, outer = 0 }
    step.cheesePlaced = 0
    step.statusText = "Ready"
    step.statusHint = ("Cheese 0/%d"):format(required)
    step.hint = step.cheeseLayer == "inner" and "Drag the cheese around the inner sauce circle." or "Drag the cheese around the outer sauce circle."
end

function PugPizzaAssemblyFindCheeseSlot(step, layer, preferredSlot, layerRequired)
    if not step or not layer or not preferredSlot then return nil end

    layerRequired = math.max(1, math.floor(tonumber(layerRequired) or 1))
    preferredSlot = math.max(1, math.min(layerRequired, math.floor(tonumber(preferredSlot) or 1)))
    step.cheeseSlots = step.cheeseSlots or { inner = {}, outer = {} }
    step.cheeseSlots[layer] = step.cheeseSlots[layer] or {}

    if not step.cheeseSlots[layer][preferredSlot] then
        return preferredSlot
    end

    return nil
end

function PugPizzaAssemblyUpdateCheeseTrail(state, step)
    if not state or not step or step.action ~= "cheese" then return end
    if not step.entity or not DoesEntityExist(step.entity) then return end

    local target = step.dragTarget or GetEntityCoords(step.entity)
    local pizza = PugPizzaAssemblyPizzaPosition(state)
    if pizza and state.cursorScreenX and state.cursorScreenY then
        local surfaceTarget = PugBurgerAssemblyScreenToWorld(state.cursorScreenX, state.cursorScreenY, pizza.z + PUG_PIZZA_ASSEMBLY_TOPPING_Z)
        if surfaceTarget then
            target = surfaceTarget
        end
    end
    if not target then return end

    local localOffset = PugPizzaAssemblyWorldToLocalOffset(state, target)
    if not localOffset then return end

    local layer = step.cheeseLayer == "inner" and "inner" or "outer"
    local center = PUG_PIZZA_ASSEMBLY_CHEESE_CENTER_OFFSET or { x = 0.0, y = 0.0 }
    local localX = localOffset.x - (tonumber(center.x) or 0.0)
    local localY = localOffset.y - (tonumber(center.y) or 0.0)
    local hitX = tonumber(layer == "outer" and PUG_PIZZA_ASSEMBLY_CHEESE_OUTER_HIT_RADIUS_X or PUG_PIZZA_ASSEMBLY_CHEESE_HIT_RADIUS_X) or 0.20
    local hitY = tonumber(layer == "outer" and PUG_PIZZA_ASSEMBLY_CHEESE_OUTER_HIT_RADIUS_Y or PUG_PIZZA_ASSEMBLY_CHEESE_HIT_RADIUS_Y) or hitX
    local radius = math.sqrt(((localX / hitX) * (localX / hitX)) + ((localY / hitY) * (localY / hitY)))
    local maxRadius = tonumber(layer == "outer" and PUG_PIZZA_ASSEMBLY_CHEESE_OUTER_MAX_RADIUS or nil) or 1.0
    if radius < 0.08 or radius > maxRadius then
        return
    end

    local required = math.max(1, math.floor(tonumber(step.cheeseRequired) or (layer == "inner" and PUG_PIZZA_ASSEMBLY_CHEESE_INNER_REQUIRED or PUG_PIZZA_ASSEMBLY_CHEESE_OUTER_REQUIRED)))
    if (tonumber(step.cheesePlaced) or 0) >= required then
        PugPizzaAssemblyFinishCheese(step)
        return
    end

    local innerRadius = tonumber(PUG_PIZZA_ASSEMBLY_CHEESE_INNER_RADIUS) or 0.55
    if layer == "outer" then
        local outerMinRadius = tonumber(PUG_PIZZA_ASSEMBLY_CHEESE_OUTER_MIN_RADIUS) or innerRadius
        if radius <= outerMinRadius then return end
    else
        if radius > innerRadius then return end
    end

    local layerRequired = required

    local angle = math.atan(localY / hitY, localX / hitX)
    if angle < 0.0 then angle = angle + (math.pi * 2.0) end
    if layer == "inner" then
        angle = angle - (math.pi / math.max(1, PUG_PIZZA_ASSEMBLY_CHEESE_INNER_REQUIRED))
        if angle < 0.0 then angle = angle + (math.pi * 2.0) end
    end

    local preferredSlot = math.floor((angle / (math.pi * 2.0)) * layerRequired) + 1
    preferredSlot = math.max(1, math.min(layerRequired, preferredSlot))
    local slot = PugPizzaAssemblyFindCheeseSlot(step, layer, preferredSlot, layerRequired)
    if not slot then return end

    local nextIndex = (tonumber(step.cheesePlaced) or 0) + 1
    local pos, rot = PugPizzaAssemblyCheeseSlotTransform(state, layer, slot, layerRequired, nextIndex)
    if not pos then return end

    local ent = PugBurgerAssemblySpawnStaticPropAt(state, PUG_PIZZA_ASSEMBLY_CHEESE_MODEL, pos, rot, step.placeScale or PUG_PIZZA_ASSEMBLY_CHEESE_SCALE)
    if not ent or ent == 0 then return end

    step.cheeseSlots = step.cheeseSlots or { inner = {}, outer = {} }
    step.cheeseSlots[layer] = step.cheeseSlots[layer] or {}
    step.cheeseSlots[layer][slot] = true
    step.cheeseEntities = step.cheeseEntities or {}
    step.cheeseEntities[#step.cheeseEntities + 1] = ent
    step.cheesePlaced = nextIndex
    step.cheeseLayerCounts[layer] = (tonumber(step.cheeseLayerCounts[layer]) or 0) + 1
    step.statusText = ("Cheese %d/%d"):format(math.min(step.cheesePlaced, required), required)
    step.statusHint = step.statusText
    if step.cheesePlaced >= required then
        step.hint = "Cheese finished."
        PugPizzaAssemblyFinishCheese(step)
        return
    elseif layer == "inner" then
        step.hint = "Drag the cheese around the inner sauce circle."
    else
        step.hint = "Drag the cheese around the outer sauce circle."
    end

    PugBurgerAssemblySendUpdate()
end

function PugPizzaAssemblyFinishCheese(step)
    local state = ActiveBurgerAssembly
    if not state or not step then return false end

    local required = math.max(1, math.floor(tonumber(step.cheeseRequired) or PUG_PIZZA_ASSEMBLY_CHEESE_REQUIRED))
    if (tonumber(step.cheesePlaced) or 0) < required then
        PugPizzaAssemblyClearCheeseTrail(state, step)
        if step.home then
            step.dragTarget = nil
            PugBurgerAssemblyMoveStep(step, step.home)
            PugBurgerAssemblyApplyRotation(state, step)
        end
        PugBurgerAssemblySendUpdate()
        return false
    end

    step.dragTarget = nil
    if state.selected == step then
        state.selected = nil
    end
    if step.entity and DoesEntityExist(step.entity) then
        PugTargets_DeleteEntity(step.entity)
    end
    step.entity = nil
    step.status = "placed"
    step.statusText = ("Cheese %d/%d"):format(required, required)
    step.statusHint = step.statusText

    state.stackCount = (tonumber(state.stackCount) or 0) + 1
    state.currentIndex = (tonumber(state.currentIndex) or 1) + 1

    local current = state.steps and state.steps[state.currentIndex]
    if current and current.action == "salt" then
        PugFriesAssemblySetSaltReady(state)
        PugBurgerAssemblySendUpdate()
    elseif state.currentIndex > #state.steps then
        PugBurgerAssemblySendUpdate()
        CreateThread(function()
            Wait(250)
            if ActiveBurgerAssembly == state then
                PugBurgerAssemblyFinish(true)
            end
        end)
    else
        PugBurgerAssemblySendUpdate()
    end

    return true
end

function PugPizzaAssemblySpawnBase(state)
    if not state then return nil end

    local pos = PugPizzaAssemblyPizzaPosition(state)
    if not pos then return nil end
    state.stackWorld = pos

    local rotation = state.pizzaBaseRotation or { x = 0.0, y = 0.0, z = state.heading or 0.0 }
    state.pizzaBaseEntity = PugBurgerAssemblySpawnStaticPropAt(state, PUG_PIZZA_ASSEMBLY_BASE_MODEL, pos, rotation, state.pizzaBaseScale)
    return state.pizzaBaseEntity
end

function PugBurgerAssemblyPlacementGhostTarget(state, step)
    if not state or not step then return nil, nil end

    if step.action == "salt" and (state.assemblyMode == "fries" or state.assemblyMode == "nuggets" or state.assemblyMode == "pizza") and not state.saltRaised then
        return PugFriesAssemblySaltShakePosition(state), { x = 68.0, y = 0.0, z = state.heading or 0.0 }
    end

    if step.action == "grill" then
        return PugBurgerAssemblyGrillPosition(state), PugBurgerAssemblyStepPlacementRotation(state, step)
    end

    if state.assemblyMode == "drink" and step.action == "pour" then
        return PugDrinkAssemblyPourPosition(state, step), PugDrinkAssemblyPourRotation(state, step)
    end

    if step.action ~= "assemble" then return nil, nil end

    if state.assemblyMode == "bagged_food" then
        return PugBaggedFoodAssemblyGuideTransform(state, step)
    end

    if state.assemblyMode == "drink" and step.kind == "cup" then
        return PugDrinkAssemblyCupPosition(state), PugBurgerAssemblyStepPlacementRotation(state, step)
    end

    if state.assemblyMode == "drink" and step.kind == "ice" then
        return PugDrinkAssemblyIcePlacementTransform(state, step)
    end

    if state.assemblyMode == "fries" then
        local container = PugFriesAssemblyContainerPosition(state)
        if not container then return nil, nil end
        return vector3(container.x, container.y, container.z + (tonumber(state.dragHoverZ) or PUG_FRIES_ASSEMBLY_DRAG_HOVER_Z)), PugBurgerAssemblyStepPlacementRotation(state, step)
    elseif state.assemblyMode == "nuggets" and step.kind == "nugget" then
        return PugNuggetsAssemblyPlacementTransform(state, state.stackCount)
    elseif state.assemblyMode == "pizza" and (step.kind == "pepperoni" or step.kind == "onion" or step.kind == "basil") then
        return PugPizzaAssemblyPlacementTransform(state, step, state.stackCount)
    end

    return PugBurgerAssemblyStackPosition(state, state.stackCount or 0), PugBurgerAssemblyStepPlacementRotation(state, step)
end

function PugBurgerAssemblyDeletePlacementGhost(state)
    state = state or ActiveBurgerAssembly
    if not state then return end

    local ghost = state.placementGhostEntity
    if type(state.staticProps) == "table" and ghost then
        for i = #state.staticProps, 1, -1 do
            if state.staticProps[i] == ghost then
                table.remove(state.staticProps, i)
            end
        end
    end

    if ghost and DoesEntityExist(ghost) then
        PugBurgerAssemblySetEntityOutline(ghost, false)
        PugTargets_DeleteEntity(ghost)
    end

    state.placementGhostEntity = nil
    state.placementGhostStepId = nil
end

function PugBurgerAssemblyEnsurePlacementGhost(state, step)
    state = state or ActiveBurgerAssembly
    if not state or not step then return nil end
    if step.action == "salt" then
        return PugFriesAssemblyEnsureSaltGhost(state)
    end
    local ghostAlpha = state.assemblyMode == "bagged_food" and (PUG_BAGGED_FOOD_ASSEMBLY_PLACE_GHOST_ALPHA or PUG_BURGER_ASSEMBLY_PLACE_GHOST_ALPHA) or PUG_BURGER_ASSEMBLY_PLACE_GHOST_ALPHA

    local pos, rot = PugBurgerAssemblyPlacementGhostTarget(state, step)
    if not pos then
        PugBurgerAssemblyDeletePlacementGhost(state)
        return nil
    end

    if state.placementGhostEntity and DoesEntityExist(state.placementGhostEntity) and state.placementGhostStepId == step.id then
        SetEntityCoords(state.placementGhostEntity, pos.x, pos.y, pos.z, false, false, false, false)
        PugBurgerAssemblyApplyEntityRotation(state.placementGhostEntity, rot and rot.x or 0.0, rot and rot.y or 0.0, rot and rot.z or state.heading or 0.0)
        PugBurgerAssemblyApplyScale(state.placementGhostEntity, step.scale or step.Scale)
        SetEntityAlpha(state.placementGhostEntity, ghostAlpha, false)
        return state.placementGhostEntity
    end

    PugBurgerAssemblyDeletePlacementGhost(state)

    local ghost = PugBurgerAssemblySpawnStaticPropAt(state, step.model, pos, rot or PugBurgerAssemblyStepPlacementRotation(state, step), step.scale or step.Scale)
    if ghost and DoesEntityExist(ghost) then
        SetEntityAlpha(ghost, ghostAlpha, false)
        SetEntityCollision(ghost, false, false)
        FreezeEntityPosition(ghost, true)
        state.placementGhostEntity = ghost
        state.placementGhostStepId = step.id
    end

    return state.placementGhostEntity
end

local function PugBurgerAssemblyResetStep(step)
    if step and step.action == "cheese" then
        PugPizzaAssemblyClearCheeseTrail(ActiveBurgerAssembly, step)
    end

    if step and step.home then
        step.dragTarget = nil
        PugBurgerAssemblyMoveStep(step, step.home)
        if ActiveBurgerAssembly then
            PugBurgerAssemblyApplyRotation(ActiveBurgerAssembly, step)
        end
    end
end

function PugBurgerAssemblySetEntityOutline(ent, enabled, color)
    if type(SetEntityDrawOutline) ~= "function" then return end
    if not ent or ent == 0 or not DoesEntityExist(ent) then return end

    if enabled then
        if type(SetEntityDrawOutlineColor) == "function" then
            color = type(color) == "table" and color or {}
            SetEntityDrawOutlineColor(
                tonumber(color.r or color[1]) or 255,
                tonumber(color.g or color[2]) or 255,
                tonumber(color.b or color[3]) or 255,
                tonumber(color.a or color[4]) or 220
            )
        end
        if type(SetEntityDrawOutlineShader) == "function" then
            color = type(color) == "table" and color or {}
            SetEntityDrawOutlineShader(tonumber(color.shader or color.Shader) or 0)
        end
    end

    SetEntityDrawOutline(ent, enabled == true)
end

function PugFriesAssemblyContainerPosition(state)
    if not state then return nil end
    if state.stackWorld then return state.stackWorld end
    if state.assemblyMode == "nuggets" then
        return PugBurgerAssemblyWorld(state.base, state.heading, PUG_NUGGETS_ASSEMBLY_CONTAINER_OFFSET)
    elseif state.assemblyMode == "pizza" then
        return PugPizzaAssemblyPizzaPosition(state)
    end
    return PugBurgerAssemblyWorld(state.base, state.heading, PUG_FRIES_ASSEMBLY_CONTAINER_OFFSET)
end

function PugFriesAssemblySpawnContainer(state)
    if not state then return nil end
    local pos = PugFriesAssemblyContainerPosition(state)
    if not pos then return nil end

    state.stackWorld = pos
    local rotation = state.containerRotation or { x = 0.0, y = 0.0, z = state.heading or 0.0 }
    state.containerEntity = PugBurgerAssemblySpawnStaticPropAt(state, PUG_FRIES_ASSEMBLY_CONTAINER_MODEL, pos, rotation, state.containerScale)
    return state.containerEntity
end

function PugFriesAssemblySaltShakePosition(state)
    local container = PugFriesAssemblyContainerPosition(state)
    if not container then return nil end
    local shakeOffset = PUG_FRIES_ASSEMBLY_SALT_SHAKE_OFFSET
    if state and state.assemblyMode == "nuggets" then
        shakeOffset = PUG_NUGGETS_ASSEMBLY_SALT_SHAKE_OFFSET
    elseif state and state.assemblyMode == "pizza" then
        shakeOffset = PUG_PIZZA_ASSEMBLY_SALT_SHAKE_OFFSET
    end
    local offset = PugBurgerAssemblyRotateOffset(shakeOffset, state and state.heading or 0.0)
    return vector3(container.x + offset.x, container.y + offset.y, container.z + offset.z)
end

function PugFriesAssemblySetSaltHoverPose(state, step)
    state = state or ActiveBurgerAssembly
    step = step or PugBurgerAssemblyFindStep("salt")
    if not state or not step or not step.entity or not DoesEntityExist(step.entity) then return false end

    local shakePos = PugFriesAssemblySaltShakePosition(state)
    if not shakePos then return false end

    step.dragTarget = nil
    PugBurgerAssemblyMoveStep(step, shakePos)
    PugBurgerAssemblyApplyEntityRotation(step.entity, 68.0, 0.0, state.heading or 0.0)
    FreezeEntityPosition(step.entity, true)
    return true
end

function PugFriesAssemblyDeleteSaltGhost(state)
    state = state or ActiveBurgerAssembly
    local ghost = state and state.saltGhostEntity
    if state and type(state.staticProps) == "table" and ghost then
        for i = #state.staticProps, 1, -1 do
            if state.staticProps[i] == ghost then
                table.remove(state.staticProps, i)
            end
        end
    end
    if ghost and DoesEntityExist(ghost) then
        PugTargets_DeleteEntity(ghost)
    end
    if state then state.saltGhostEntity = nil end
end

function PugFriesAssemblyEnsureSaltGhost(state)
    state = state or ActiveBurgerAssembly
    if not state or state.saltRaised then return nil end
    if state.saltGhostEntity and DoesEntityExist(state.saltGhostEntity) then return state.saltGhostEntity end

    local pos = PugFriesAssemblySaltShakePosition(state)
    if not pos then return nil end

    local ghost = PugBurgerAssemblySpawnStaticPropAt(state, PUG_FRIES_ASSEMBLY_SALT_MODEL, pos, { x = 68.0, y = 0.0, z = state.heading or 0.0 })
    if ghost and DoesEntityExist(ghost) then
        SetEntityAlpha(ghost, PUG_FRIES_ASSEMBLY_SALT_GHOST_ALPHA, false)
        SetEntityCollision(ghost, false, false)
        FreezeEntityPosition(ghost, true)
        state.saltGhostEntity = ghost
    end

    return state.saltGhostEntity
end

function PugFriesAssemblyPlaceSaltAtGuide(step)
    local state = ActiveBurgerAssembly
    if not state or not step or not step.entity or not DoesEntityExist(step.entity) then return false end

    if not PugFriesAssemblySetSaltHoverPose(state, step) then return false end

    state.saltRaised = true
    PugFriesAssemblyDeleteSaltGhost(state)
    PugFriesAssemblySetSaltReady(state)
    PugBurgerAssemblySendUpdate()
    return true
end

function PugBurgerAssemblyScreenHitsWorldPoint(world, cursorX, cursorY, radius)
    cursorX = tonumber(cursorX)
    cursorY = tonumber(cursorY)
    if not world or cursorX == nil or cursorY == nil then return false end

    radius = tonumber(radius) or 0.06
    local ok, sx, sy = GetScreenCoordFromWorldCoord(world.x, world.y, world.z)
    if not ok and World3dToScreen2d then
        ok, sx, sy = World3dToScreen2d(world.x, world.y, world.z)
    end
    if not ok or sx == nil or sy == nil then return false end

    local aspect = tonumber(GetAspectRatio(false)) or 1.777
    local dx = (cursorX - sx) * aspect
    local dy = cursorY - sy
    return ((dx * dx) + (dy * dy)) <= (radius * radius)
end

function PugBurgerAssemblyScreenHitsStep(state, step, cursorX, cursorY, radius)
    if not state or not step or not step.entity or not DoesEntityExist(step.entity) then return false end

    local coords = GetEntityCoords(step.entity)
    if PugBurgerAssemblyScreenHitsWorldPoint(vector3(coords.x, coords.y, coords.z), cursorX, cursorY, radius) then
        return true
    end

    local heading = state.heading or GetEntityHeading(step.entity)
    local offsets = {
        { x = 0.0, y = 0.055, z = 0.025 },
        { x = 0.0, y = -0.055, z = -0.025 },
        { x = 0.035, y = 0.0, z = 0.0 },
        { x = -0.035, y = 0.0, z = 0.0 },
    }

    for _, offset in ipairs(offsets) do
        local rotated = PugBurgerAssemblyRotateOffset(offset, heading)
        if PugBurgerAssemblyScreenHitsWorldPoint(vector3(coords.x + rotated.x, coords.y + rotated.y, coords.z + rotated.z), cursorX, cursorY, radius) then
            return true
        end
    end

    return false
end

function PugFriesAssemblyDrawSaltParticles(state)
    if not state or not state.saltFxUntil then return end

    if GetGameTimer() > state.saltFxUntil then
        PugFriesAssemblyStopSaltFx(state)
        return
    end

    local origin = state.saltFxOrigin or PugFriesAssemblySaltShakePosition(state)
    if not origin then return end

    if RequestNamedPtfxAsset and HasNamedPtfxAssetLoaded and UseParticleFxAssetNextCall and StartParticleFxLoopedAtCoord then
        if not HasNamedPtfxAssetLoaded(PUG_FRIES_ASSEMBLY_SALT_FX_ASSET) then
            RequestNamedPtfxAsset(PUG_FRIES_ASSEMBLY_SALT_FX_ASSET)
            return
        end

        if not state.saltFxHandle or (DoesParticleFxLoopedExist and not DoesParticleFxLoopedExist(state.saltFxHandle)) then
            UseParticleFxAssetNextCall(PUG_FRIES_ASSEMBLY_SALT_FX_ASSET)
            state.saltFxHandle = StartParticleFxLoopedAtCoord(
                PUG_FRIES_ASSEMBLY_SALT_FX_NAME,
                origin.x,
                origin.y,
                origin.z + PUG_FRIES_ASSEMBLY_SALT_FX_Z_OFFSET,
                PUG_FRIES_ASSEMBLY_SALT_FX_ROTATION.x or 0.0,
                PUG_FRIES_ASSEMBLY_SALT_FX_ROTATION.y or 0.0,
                (state.heading or 0.0) + (PUG_FRIES_ASSEMBLY_SALT_FX_ROTATION.z or 0.0),
                PUG_FRIES_ASSEMBLY_SALT_FX_SCALE,
                false,
                false,
                false,
                false
            )
        end

        if state.saltFxHandle and DoesParticleFxLoopedExist and DoesParticleFxLoopedExist(state.saltFxHandle) then
            if SetParticleFxLoopedScale then
                SetParticleFxLoopedScale(state.saltFxHandle, PUG_FRIES_ASSEMBLY_SALT_FX_SCALE)
            end
            if SetParticleFxLoopedColour then
                SetParticleFxLoopedColour(state.saltFxHandle, 1.0, 1.0, 1.0, false)
            end
            if SetParticleFxLoopedAlpha then
                SetParticleFxLoopedAlpha(state.saltFxHandle, 1.0)
            end
            if SetParticleFxLoopedEvolution then
                SetParticleFxLoopedEvolution(state.saltFxHandle, "ScaleX", PUG_FRIES_ASSEMBLY_SALT_FX_SCALE_X, false)
            end
        end
    end
end

function PugFriesAssemblySetSaltReady(state)
    if not state or not state.steps then return end
    local salt = PugBurgerAssemblyFindStep("salt")
    if not salt then return end

    state.saltClicks = tonumber(state.saltClicks) or 0
    state.saltRequired = tonumber(state.saltRequired) or PUG_FRIES_ASSEMBLY_SALT_CLICKS
    salt.status = "ready"
    if not state.saltRaised then
        salt.statusText = "Move Salt"
        salt.statusHint = "Move Salt"
        salt.hint = "Drag the salt shaker into the faded guide."
        PugFriesAssemblyEnsureSaltGhost(state)
    else
        PugFriesAssemblyDeleteSaltGhost(state)
        salt.statusText = ("Salt: %d/%d"):format(state.saltClicks, state.saltRequired)
        salt.statusHint = salt.statusText
        salt.hint = ("Click the raised shaker %d more time%s."):format(
            math.max(0, state.saltRequired - state.saltClicks),
            (state.saltRequired - state.saltClicks) == 1 and "" or "s"
        )
    end
end

function PugFriesAssemblyShakeSalt(step)
    local state = ActiveBurgerAssembly
    if not state or not step or not step.entity or state.salting then return end

    local shakePos = PugFriesAssemblySaltShakePosition(state)
    if not shakePos then return end

    state.salting = true
    state.saltClicks = (tonumber(state.saltClicks) or 0) + 1
    state.saltRequired = tonumber(state.saltRequired) or PUG_FRIES_ASSEMBLY_SALT_CLICKS
    PugFriesAssemblyStopSaltFx(state)
    state.saltFxOrigin = vector3(shakePos.x, shakePos.y, shakePos.z)
    state.saltFxUntil = GetGameTimer() + 520
    if RequestNamedPtfxAsset then
        RequestNamedPtfxAsset(PUG_FRIES_ASSEMBLY_SALT_FX_ASSET)
    end

    step.status = "salting"
    step.statusText = ("Salt: %d/%d"):format(math.min(state.saltClicks, state.saltRequired), state.saltRequired)
    step.statusHint = step.statusText
    PugBurgerAssemblySendUpdate()

    local startTime = GetGameTimer()
    local duration = 620

    CreateThread(function()
        while ActiveBurgerAssembly == state and GetGameTimer() - startTime < duration do
            local elapsed = GetGameTimer() - startTime
            local t = elapsed / duration
            local tip = math.sin(t * math.pi)
            SetEntityCoords(step.entity, shakePos.x, shakePos.y, shakePos.z - (tip * 0.012), false, false, false, false)
            PugBurgerAssemblyApplyEntityRotation(
                step.entity,
                68.0 + (tip * 30.0),
                0.0,
                state.heading or 0.0
            )
            Wait(0)
        end

        if ActiveBurgerAssembly ~= state then return end

        PugFriesAssemblySetSaltHoverPose(state, step)

        if state.saltClicks >= state.saltRequired then
            step.status = "done"
            step.statusText = "Seasoned"
            step.statusHint = "Seasoned"
            state.currentIndex = #state.steps + 1
            FreezeEntityPosition(step.entity, true)
            state.salting = false
            PugBurgerAssemblySendUpdate()
            CreateThread(function()
                Wait(350)
                if ActiveBurgerAssembly == state then
                    PugBurgerAssemblyFinish(true)
                end
            end)
        else
            FreezeEntityPosition(step.entity, true)
            state.salting = false
            PugFriesAssemblySetSaltReady(state)
            PugBurgerAssemblySendUpdate()
        end
    end)
end

function PugFriesAssemblyHandleSaltClick(step)
    local state = ActiveBurgerAssembly
    if not state or not step or not step.entity or state.salting then return end
    if not state.saltRaised then return end

    PugFriesAssemblyShakeSalt(step)
end

local function PugBurgerAssemblyStartCook(step)
    local state = ActiveBurgerAssembly
    if not state or not step or state.cooking then return end

    state.cooking = true
    step.status = "cooking"
    step.statusText = "Cooking"
    local grillPos = PugBurgerAssemblyGrillPosition(state) or PugBurgerAssemblyWorld(state.base, state.heading, step.grillOffset or PUG_BURGER_ASSEMBLY_GRILL_OFFSET)
    PugBurgerAssemblyMoveStep(step, grillPos)
    FreezeEntityPosition(step.entity, true)

    local rawEntity = step.entity
    PugBurgerAssemblyStartCookFx(state, rawEntity)

    local cooked = PugBurgerAssemblyFindStep("cooked_patty")
    local cookedEntity = nil
    if cooked then
        cooked.entity = nil
        cookedEntity = PugBurgerAssemblySpawnStepEntity(state, cooked, grillPos)
        if cookedEntity and DoesEntityExist(cookedEntity) then
            SetEntityAlpha(cookedEntity, 0, false)
            FreezeEntityPosition(cookedEntity, true)
        end
    end

    PugBurgerAssemblySendUpdate()

    CreateThread(function()
        local startTime = GetGameTimer()
        local duration = state.cookDuration or 3500
        while ActiveBurgerAssembly == state and GetGameTimer() - startTime < duration do
            local progress = math.max(0.0, math.min(1.0, (GetGameTimer() - startTime) / duration))
            local pct = math.floor(progress * 100)
            step.statusText = ("%d%%"):format(math.max(0, math.min(99, pct)))
            if rawEntity and DoesEntityExist(rawEntity) then
                SetEntityAlpha(rawEntity, math.floor(255 - (progress * 220)), false)
            end
            if cookedEntity and DoesEntityExist(cookedEntity) then
                SetEntityAlpha(cookedEntity, math.floor(progress * 255), false)
            end
            PugBurgerAssemblySendUpdate()
            Wait(120)
        end

        if ActiveBurgerAssembly ~= state then
            PugBurgerAssemblyStopCookFx(state)
            return
        end
        step.status = "done"
        step.statusText = "Cooked"
        PugBurgerAssemblyStopCookFx(state)

        if cooked then
            cooked.home = grillPos
            cooked.status = "ready"
            cooked.statusText = "Ready"
            if cookedEntity and DoesEntityExist(cookedEntity) then
                cooked.entity = cookedEntity
                SetEntityAlpha(cooked.entity, 255, false)
                PugBurgerAssemblyApplyRotation(state, cooked)
            elseif not PugBurgerAssemblySpawnStepEntity(state, cooked, grillPos) and rawEntity and DoesEntityExist(rawEntity) then
                cooked.entity = rawEntity
                SetEntityAlpha(cooked.entity, 255, false)
                PugBurgerAssemblyApplyRotation(state, cooked)
                rawEntity = nil
            end
        end

        if rawEntity and DoesEntityExist(rawEntity) then
            PugTargets_DeleteEntity(rawEntity)
        end
        step.entity = nil

        state.cooking = false
        state.currentIndex = state.currentIndex + 1
        PugBurgerAssemblySendUpdate()
    end)
end

function PugFriesAssemblyPlaceInContainer(step)
    local state = ActiveBurgerAssembly
    if not state or not step or not step.entity then return end

    local pos = PugFriesAssemblyContainerPosition(state)
    if not pos then return end
    local completePos = pos
    local completeRotation = state.containerRotation or { x = 0.0, y = 0.0, z = state.heading or 0.0 }

    if state.containerEntity and DoesEntityExist(state.containerEntity) then
        local containerCoords = GetEntityCoords(state.containerEntity)
        local containerRot = GetEntityRotation(state.containerEntity, 2)
        completePos = vector3(containerCoords.x, containerCoords.y, containerCoords.z)
        completeRotation = {
            x = tonumber(containerRot.x) or tonumber(completeRotation.x) or 0.0,
            y = tonumber(containerRot.y) or tonumber(completeRotation.y) or 0.0,
            z = tonumber(containerRot.z) or tonumber(completeRotation.z) or state.heading or 0.0,
        }
    end

    local completeSpawnPos = vector3(completePos.x, completePos.y, completePos.z + PUG_FRIES_ASSEMBLY_COMPLETE_Z_OFFSET)
    state.stackWorld = completeSpawnPos
    PugBurgerAssemblyMoveStep(step, completeSpawnPos)
    FreezeEntityPosition(step.entity, true)
    step.status = "placed"
    step.statusText = "Filled"
    state.stackCount = 1

    if state.containerEntity and DoesEntityExist(state.containerEntity) then
        PugTargets_DeleteEntity(state.containerEntity)
    end

    if step.entity and DoesEntityExist(step.entity) then
        PugTargets_DeleteEntity(step.entity)
    end
    step.entity = nil

    state.completedEntity = PugBurgerAssemblySpawnStaticPropAt(state, PUG_FRIES_ASSEMBLY_COMPLETE_MODEL, completeSpawnPos, completeRotation)

    state.currentIndex = state.currentIndex + 1
    PugFriesAssemblySetSaltReady(state)
    PugBurgerAssemblySendUpdate()
end

function PugNuggetsAssemblyPlaceInContainer(step)
    local state = ActiveBurgerAssembly
    if not state or not step or not step.entity then return end

    local stackIndex = tonumber(state.stackCount) or 0
    local pos, rot = PugNuggetsAssemblyPlacementTransform(state, stackIndex)
    if not pos then return end

    step.dragTarget = nil
    PugBurgerAssemblyMoveStep(step, pos)
    PugBurgerAssemblyApplyEntityRotation(step.entity, rot and rot.x or 0.0, rot and rot.y or 0.0, rot and rot.z or state.heading or 0.0)
    PugBurgerAssemblyApplyStepScale(step)
    FreezeEntityPosition(step.entity, true)
    step.status = "placed"
    step.statusText = ("Placed %d/%d"):format(math.min(stackIndex + 1, PUG_NUGGETS_ASSEMBLY_REQUIRED), PUG_NUGGETS_ASSEMBLY_REQUIRED)

    state.stackCount = stackIndex + 1
    state.currentIndex = state.currentIndex + 1

    if state.stackCount >= (state.nuggetsRequired or PUG_NUGGETS_ASSEMBLY_REQUIRED) then
        PugFriesAssemblySetSaltReady(state)
    end

    PugBurgerAssemblySendUpdate()
end

function PugPizzaAssemblyPlaceTopping(step)
    local state = ActiveBurgerAssembly
    if not state or not step or not step.entity then return end

    local stackIndex = tonumber(state.stackCount) or 0
    local pos, rot = PugPizzaAssemblyPlacementTransform(state, step, stackIndex)
    if not pos then return end

    step.dragTarget = nil
    PugBurgerAssemblyMoveStep(step, pos)
    PugBurgerAssemblyApplyEntityRotation(step.entity, rot and rot.x or 0.0, rot and rot.y or 0.0, rot and rot.z or state.heading or 0.0)
    PugBurgerAssemblyApplyStepScale(step)
    FreezeEntityPosition(step.entity, true)
    step.status = "placed"
    step.statusText = ("Placed %d/%d"):format(math.min(stackIndex + 1, PUG_PIZZA_ASSEMBLY_REQUIRED), PUG_PIZZA_ASSEMBLY_REQUIRED)

    state.stackCount = stackIndex + 1
    state.currentIndex = state.currentIndex + 1

    local current = state.steps and state.steps[state.currentIndex]
    if current and current.action == "salt" then
        PugFriesAssemblySetSaltReady(state)
        PugBurgerAssemblySendUpdate()
    elseif state.currentIndex > #state.steps then
        PugBurgerAssemblySendUpdate()
        CreateThread(function()
            Wait(250)
            if ActiveBurgerAssembly == state then
                PugBurgerAssemblyFinish(true)
            end
        end)
    else
        PugBurgerAssemblySendUpdate()
    end
end

function PugDrinkAssemblyPlaceCup(step)
    local state = ActiveBurgerAssembly
    if not state or not step or not step.entity then return end

    local pos = PugDrinkAssemblyCupPosition(state)
    if not pos then return end

    state.stackWorld = pos
    state.drinkCupWorld = pos
    step.dragTarget = nil
    PugBurgerAssemblyMoveStep(step, pos)
    PugBurgerAssemblyApplyRotation(state, step)
    FreezeEntityPosition(step.entity, true)
    step.status = "placed"
    step.statusText = "Placed"

    state.stackCount = 1
    state.currentIndex = state.currentIndex + 1
    PugBurgerAssemblySendUpdate()
end

function PugDrinkAssemblyPlaceIceInCup(step)
    local state = ActiveBurgerAssembly
    if not state or not step or not step.entity then return end

    local placed = tonumber(state.drinkIceCount) or 0
    local pos, rot = PugDrinkAssemblyIcePlacementTransform(state, step, placed + 1)
    if not pos then return end

    step.dragTarget = nil
    PugBurgerAssemblyMoveStep(step, pos)
    PugBurgerAssemblyApplyEntityRotation(step.entity, rot and rot.x or 0.0, rot and rot.y or 0.0, rot and rot.z or state.heading or 0.0)
    PugBurgerAssemblyApplyStepScale(step)
    FreezeEntityPosition(step.entity, true)
    step.status = "placed"

    local required = math.max(1, tonumber(PUG_DRINK_ASSEMBLY_ICE_REQUIRED) or 2)
    state.drinkIceCount = placed + 1
    step.statusText = ("Added %d/%d"):format(math.min(state.drinkIceCount, required), required)

    local cup = PugBurgerAssemblyFindStep("drink_cup")
    if cup then
        cup.statusText = state.drinkIceCount >= required and "Iced" or ("Ice %d/%d"):format(state.drinkIceCount, required)
        cup.statusHint = cup.statusText
    end

    state.stackCount = 1 + state.drinkIceCount
    state.currentIndex = state.currentIndex + 1

    local nextStep = state.steps and state.steps[state.currentIndex]
    if nextStep and nextStep.action == "pour" and (not nextStep.entity or not DoesEntityExist(nextStep.entity)) then
        PugBurgerAssemblyCreateStepProp(state, nextStep)
    end

    PugBurgerAssemblySendUpdate()
end

function PugDrinkAssemblyStartPour(step)
    local state = ActiveBurgerAssembly
    if not state or not step or not step.entity or state.pouring then return end

    local pourPos = PugDrinkAssemblyPourPosition(state, step)
    if not pourPos then return end

    state.pouring = true
    state.cooking = true
    step.dragTarget = nil
    step.status = "pouring"
    step.statusText = "Pouring"
    step.pourStartCoords = GetEntityCoords(step.entity)
    step.pourStartRotation = GetEntityRotation(step.entity, 2)
    FreezeEntityPosition(step.entity, false)
    PugBurgerAssemblySendUpdate()

    CreateThread(function()
        local startTime = GetGameTimer()
        local duration = tonumber(state.pourDuration) or PUG_DRINK_ASSEMBLY_POUR_DURATION
        local fxStarted = false
        local lastUpdate = 0
        while ActiveBurgerAssembly == state and GetGameTimer() - startTime < duration do
            local progress = math.max(0.0, math.min(1.0, (GetGameTimer() - startTime) / duration))
            PugDrinkAssemblySetPourPose(state, step, progress)
            if not fxStarted and progress >= 0.16 then
                fxStarted = true
                PugDrinkAssemblyStartPourFx(state, step)
            end
            PugDrinkAssemblyUpdatePourFx(state, step)
            if GetGameTimer() - lastUpdate >= 120 then
                lastUpdate = GetGameTimer()
                step.statusText = ("%d%%"):format(math.max(0, math.min(99, math.floor(progress * 100))))
                PugBurgerAssemblySendUpdate()
            end
            Wait(0)
        end

        PugDrinkAssemblyStopPourFx(state)
        if ActiveBurgerAssembly ~= state then return end
        PugDrinkAssemblySetPourPose(state, step, 1.0)
        FreezeEntityPosition(step.entity, true)

        step.status = "placed"
        step.statusText = "Poured"
        local cup = PugBurgerAssemblyFindStep("drink_cup")
        if cup then
            cup.statusText = step.id == "drink_pour_2" and "Filled" or "Mixed"
            cup.statusHint = cup.statusText
        end
        if step.entity and DoesEntityExist(step.entity) then
            PugTargets_DeleteEntity(step.entity)
        end
        step.entity = nil

        state.pouring = false
        state.cooking = false
        state.currentIndex = state.currentIndex + 1
        step.pourStartCoords = nil
        step.pourStartRotation = nil

        if state.currentIndex > #state.steps then
            PugBurgerAssemblySendUpdate()
            CreateThread(function()
                Wait(250)
                if ActiveBurgerAssembly == state then
                    PugBurgerAssemblyFinish(true)
                end
            end)
        else
            local nextStep = state.steps and state.steps[state.currentIndex]
            if nextStep and nextStep.action == "pour" and (not nextStep.entity or not DoesEntityExist(nextStep.entity)) then
                PugBurgerAssemblyCreateStepProp(state, nextStep)
            end
            PugBurgerAssemblySendUpdate()
        end
    end)
end

function PugBaggedFoodAssemblyUntrackStaticProp(state, ent)
    if not state or not ent or type(state.staticProps) ~= "table" then return end
    for i = #state.staticProps, 1, -1 do
        if state.staticProps[i] == ent then
            table.remove(state.staticProps, i)
            return
        end
    end
end

function PugBaggedFoodAssemblyBagPosition(state)
    if not state then return nil end
    if state.stackWorld then return state.stackWorld end
    return PugBurgerAssemblyWorld(state.base, state.heading, PUG_BAGGED_FOOD_ASSEMBLY_BAG_OFFSET)
end

function PugBaggedFoodAssemblyBagRotation(state)
    if state and type(state.bagRotation) == "table" then
        return state.bagRotation
    end

    local rot = PUG_BAGGED_FOOD_ASSEMBLY_BAG_ROTATION or { x = 0.0, y = 0.0, z = 0.0 }
    return {
        x = tonumber(rot.x or rot[1]) or 0.0,
        y = tonumber(rot.y or rot[2]) or 0.0,
        z = (tonumber(state and state.heading) or 0.0) + (tonumber(rot.z or rot[3]) or 0.0),
    }
end

function PugBaggedFoodAssemblyBagHeading(state)
    local rot = PugBaggedFoodAssemblyBagRotation(state)
    return tonumber(rot and (rot.z or rot[3])) or tonumber(state and state.heading) or 0.0
end

function PugBaggedFoodAssemblySetOpenBagAlpha(state, alpha)
    if not state or state.assemblyMode ~= "bagged_food" then return end
    local ent = state.bagOpenEntity
    if not ent or ent == 0 or not DoesEntityExist(ent) then return end

    alpha = math.max(0, math.min(255, math.floor(tonumber(alpha) or 255)))
    if state.bagOpenAlpha == alpha then return end

    if alpha >= 255 and ResetEntityAlpha then
        ResetEntityAlpha(ent)
    else
        SetEntityAlpha(ent, alpha, false)
    end
    state.bagOpenAlpha = alpha
end

function PugBaggedFoodAssemblyUpdateOpenBagDragAlpha(state)
    if not state or state.assemblyMode ~= "bagged_food" then return end

    local selected = state.selected
    local shouldFade = selected
        and selected.action == "assemble"
        and selected.entity
        and DoesEntityExist(selected.entity)

    PugBaggedFoodAssemblySetOpenBagAlpha(state, shouldFade and (PUG_BAGGED_FOOD_ASSEMBLY_OPEN_BAG_DRAG_ALPHA or 175) or 255)
end

function PugBaggedFoodAssemblySpawnOpenBag(state)
    if not state then return nil end

    local pos = PugBaggedFoodAssemblyBagPosition(state)
    if not pos then return nil end

    state.stackWorld = pos
    state.bagOpenEntity = PugBurgerAssemblySpawnStaticPropAt(
        state,
        PUG_BAGGED_FOOD_ASSEMBLY_OPEN_BAG_MODEL,
        pos,
        PugBaggedFoodAssemblyBagRotation(state),
        PUG_BAGGED_FOOD_ASSEMBLY_BAG_SCALE
    )
    state.bagOpenAlpha = nil
    PugBaggedFoodAssemblySetOpenBagAlpha(state, 255)
    return state.bagOpenEntity
end

function PugBaggedFoodAssemblyPlacementTransform(state, step)
    if not state or not step then return nil, nil end

    local bag = PugBaggedFoodAssemblyBagPosition(state)
    if not bag then return nil, nil end

    local offset = step.placementOffset or { x = 0.0, y = 0.0, z = 0.12 }
    local bagHeading = PugBaggedFoodAssemblyBagHeading(state)
    local rotated = PugBurgerAssemblyRotateOffset(offset, bagHeading)
    local pos = vector3(bag.x + rotated.x, bag.y + rotated.y, bag.z + rotated.z)
    local rot = step.rotation or {}

    return pos, {
        x = tonumber(rot.x or rot[1]) or 0.0,
        y = tonumber(rot.y or rot[2]) or 0.0,
        z = bagHeading + (tonumber(rot.z or rot[3]) or 0.0),
    }
end

function PugBaggedFoodAssemblyGuideTransform(state, step)
    if not state or not step then return nil, nil end

    local bag = PugBaggedFoodAssemblyBagPosition(state)
    if not bag then return nil, nil end

    local offset = step.guideOffset or step.ghostOffset or { x = 0.0, y = 0.0, z = 0.32 }
    local bagHeading = PugBaggedFoodAssemblyBagHeading(state)
    local rotated = PugBurgerAssemblyRotateOffset(offset, bagHeading)
    local pos = vector3(bag.x + rotated.x, bag.y + rotated.y, bag.z + rotated.z)
    local rot = step.rotation or {}

    return pos, {
        x = tonumber(rot.x or rot[1]) or 0.0,
        y = tonumber(rot.y or rot[2]) or 0.0,
        z = bagHeading + (tonumber(rot.z or rot[3]) or 0.0),
    }
end

function PugBaggedFoodAssemblySealPoints(state)
    local bag = PugBaggedFoodAssemblyBagPosition(state)
    if not state or not bag then return nil, nil end

    local bagHeading = PugBaggedFoodAssemblyBagHeading(state)
    local startOffset = PugBurgerAssemblyRotateOffset(PUG_BAGGED_FOOD_ASSEMBLY_SEAL_START_OFFSET, bagHeading)
    local endOffset = PugBurgerAssemblyRotateOffset(PUG_BAGGED_FOOD_ASSEMBLY_SEAL_END_OFFSET, bagHeading)

    return vector3(bag.x + startOffset.x, bag.y + startOffset.y, bag.z + startOffset.z),
        vector3(bag.x + endOffset.x, bag.y + endOffset.y, bag.z + endOffset.z)
end

function PugBaggedFoodAssemblySealPlaneZ(state)
    local startPoint, endPoint = PugBaggedFoodAssemblySealPoints(state)
    if not startPoint or not endPoint then return state and state.planeZ or nil end
    return (startPoint.z + endPoint.z) * 0.5
end

function PugBaggedFoodAssemblySealProjection(state, world)
    if not state or not world then return nil, nil end

    local startPoint, endPoint = PugBaggedFoodAssemblySealPoints(state)
    if not startPoint or not endPoint then return nil, nil end

    local vx = endPoint.x - startPoint.x
    local vy = endPoint.y - startPoint.y
    local wx = world.x - startPoint.x
    local wy = world.y - startPoint.y
    local lenSq = (vx * vx) + (vy * vy)
    if lenSq <= 0.000001 then return nil, nil end

    local t = ((wx * vx) + (wy * vy)) / lenSq
    t = math.max(0.0, math.min(1.0, t))

    local closest = vector3(startPoint.x + (vx * t), startPoint.y + (vy * t), startPoint.z + ((endPoint.z - startPoint.z) * t))
    local dx = world.x - closest.x
    local dy = world.y - closest.y

    return t, math.sqrt((dx * dx) + (dy * dy)), closest
end

function PugBaggedFoodAssemblyUpdateSealStep(state)
    if not state or not state.steps then return end

    local current = state.steps[state.currentIndex]
    if not current or current.action ~= "seal" then return end

    local progress = math.max(0.0, math.min(1.0, tonumber(state.sealProgress) or 0.0))
    current.status = progress >= PUG_BAGGED_FOOD_ASSEMBLY_SEAL_THRESHOLD and "done" or "ready"
    current.statusText = ("Seal %d%%"):format(math.floor(progress * 100.0))
    current.statusHint = current.statusText
end

function PugBaggedFoodAssemblyMarkSealBetween(state, startT, endT)
    if not state then return false end

    local segments = math.max(4, math.floor(tonumber(state.sealSegments) or PUG_BAGGED_FOOD_ASSEMBLY_SEAL_SEGMENTS))
    state.sealVisited = state.sealVisited or {}
    state.sealVisitedCount = tonumber(state.sealVisitedCount) or 0

    startT = math.max(0.0, math.min(1.0, tonumber(startT) or 0.0))
    endT = math.max(0.0, math.min(1.0, tonumber(endT) or startT))

    local fromSlot = math.floor((math.min(startT, endT) * (segments - 1)) + 0.5)
    local toSlot = math.floor((math.max(startT, endT) * (segments - 1)) + 0.5)
    local changed = false

    for slot = fromSlot, toSlot do
        local key = math.max(0, math.min(segments - 1, slot))
        if not state.sealVisited[key] then
            state.sealVisited[key] = true
            state.sealVisitedCount = state.sealVisitedCount + 1
            changed = true
        end
    end

    state.sealProgress = math.max(tonumber(state.sealProgress) or 0.0, math.min(1.0, state.sealVisitedCount / segments))
    if changed then
        PugBaggedFoodAssemblyUpdateSealStep(state)
        PugBurgerAssemblySendUpdate()
    end

    return changed
end

function PugBaggedFoodAssemblyCloseBag(state)
    if not state or state.bagClosedEntity then return end

    local bagPos = PugBaggedFoodAssemblyBagPosition(state)
    if not bagPos then return end

    if state.bagOpenEntity and DoesEntityExist(state.bagOpenEntity) then
        PugBaggedFoodAssemblyUntrackStaticProp(state, state.bagOpenEntity)
        PugTargets_DeleteEntity(state.bagOpenEntity)
    end
    state.bagOpenEntity = nil

    for _, step in ipairs(state.steps or {}) do
        if step.action == "assemble" and step.entity and DoesEntityExist(step.entity) then
            PugTargets_DeleteEntity(step.entity)
            step.entity = nil
        end
    end

    local spawnPos = vector3(bagPos.x, bagPos.y, bagPos.z + PUG_BAGGED_FOOD_ASSEMBLY_CLOSED_BAG_Z_OFFSET)
    state.bagClosedEntity = PugBurgerAssemblySpawnStaticPropAt(
        state,
        PUG_BAGGED_FOOD_ASSEMBLY_CLOSED_BAG_MODEL,
        spawnPos,
        PugBaggedFoodAssemblyBagRotation(state),
        PUG_BAGGED_FOOD_ASSEMBLY_CLOSED_BAG_SCALE
    )
end

function PugBaggedFoodAssemblyFinishSeal(state)
    state = state or ActiveBurgerAssembly
    if not state or state.sealCompleting then return end

    state.sealCompleting = true
    state.sealing = false
    state.sealProgress = 1.0
    PugBaggedFoodAssemblyUpdateSealStep(state)
    PugBaggedFoodAssemblyCloseBag(state)
    state.currentIndex = #state.steps + 1
    PugBurgerAssemblySendUpdate()

    CreateThread(function()
        Wait(450)
        if ActiveBurgerAssembly == state then
            PugBurgerAssemblyFinish(true)
        end
    end)
end

function PugBaggedFoodAssemblySetSealReady(state)
    if not state or not state.steps then return end

    local sealStep = nil
    for index, step in ipairs(state.steps) do
        if step.action == "seal" then
            sealStep = step
            state.currentIndex = index
            break
        end
    end

    if not sealStep then return end

    state.sealing = false
    state.sealProgress = 0.0
    state.sealVisited = {}
    state.sealVisitedCount = 0
    state.sealSegments = PUG_BAGGED_FOOD_ASSEMBLY_SEAL_SEGMENTS
    sealStep.status = "ready"
    sealStep.statusText = "Seal 0%"
    sealStep.statusHint = "Seal 0%"
    sealStep.hint = sealStep.hint or "Hold and drag across the top of the open bag to seal it."
    PugBurgerAssemblyDeletePlacementGhost(state)
    PugBurgerAssemblySendUpdate()
end

function PugBaggedFoodAssemblyPlaceInBag(step)
    local state = ActiveBurgerAssembly
    if not state or not step or not step.entity then return end

    local pos, rot = PugBaggedFoodAssemblyPlacementTransform(state, step)
    if not pos then return end

    step.dragTarget = nil
    PugBurgerAssemblyMoveStep(step, pos)
    PugBurgerAssemblyApplyEntityRotation(step.entity, rot and rot.x or 0.0, rot and rot.y or 0.0, rot and rot.z or state.heading or 0.0)
    PugBurgerAssemblyApplyStepScale(step)
    SetEntityAlpha(step.entity, PUG_BAGGED_FOOD_ASSEMBLY_PLACED_ITEM_ALPHA, false)
    FreezeEntityPosition(step.entity, true)
    step.status = "placed"
    step.statusText = "Packed"

    state.baggedPlacedCount = (tonumber(state.baggedPlacedCount) or 0) + 1
    state.stackCount = state.baggedPlacedCount
    state.currentIndex = state.currentIndex + 1

    local current = state.steps and state.steps[state.currentIndex]
    if current and current.action == "seal" then
        PugBaggedFoodAssemblySetSealReady(state)
    else
        PugBurgerAssemblySendUpdate()
    end
end

function PugBaggedFoodAssemblyDrawSealGuide(state)
    if not state or state.assemblyMode ~= "bagged_food" then return end

    local current = state.steps and state.steps[state.currentIndex]
    if not current or current.action ~= "seal" then return end

    local startPoint, endPoint = PugBaggedFoodAssemblySealPoints(state)
    if not startPoint or not endPoint then return end

    local progress = math.max(0.0, math.min(1.0, tonumber(state.sealProgress) or 0.0))
    local progressPoint = vector3(
        startPoint.x + ((endPoint.x - startPoint.x) * progress),
        startPoint.y + ((endPoint.y - startPoint.y) * progress),
        startPoint.z + ((endPoint.z - startPoint.z) * progress)
    )

    local markerSize = PUG_BAGGED_FOOD_ASSEMBLY_SEAL_MARKER_SIZE or 0.006
    local progressSize = PUG_BAGGED_FOOD_ASSEMBLY_SEAL_PROGRESS_MARKER_SIZE or markerSize

    DrawLine(startPoint.x, startPoint.y, startPoint.z, endPoint.x, endPoint.y, endPoint.z, 255, 255, 255, 120)
    DrawLine(startPoint.x, startPoint.y, startPoint.z, progressPoint.x, progressPoint.y, progressPoint.z, 34, 197, 94, 230)
    DrawMarker(28, startPoint.x, startPoint.y, startPoint.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, markerSize, markerSize, markerSize, 255, 255, 255, 170, false, false, 2, false, nil, nil, false)
    DrawMarker(28, endPoint.x, endPoint.y, endPoint.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, markerSize, markerSize, markerSize, 255, 255, 255, 170, false, false, 2, false, nil, nil, false)
    DrawMarker(28, progressPoint.x, progressPoint.y, progressPoint.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, progressSize, progressSize, progressSize, 34, 197, 94, 210, false, false, 2, false, nil, nil, false)
end

function PugBaggedFoodAssemblyHandleSealMouse(state, action, cursorX, cursorY)
    if not state or state.assemblyMode ~= "bagged_food" or state.sealCompleting then return false end

    local current = state.steps and state.steps[state.currentIndex]
    if not current or current.action ~= "seal" then return false end

    local planeZ = PugBaggedFoodAssemblySealPlaneZ(state)
    local world = planeZ and PugBurgerAssemblyScreenToWorld(cursorX, cursorY, planeZ) or nil
    local t, dist = PugBaggedFoodAssemblySealProjection(state, world)
    local radius = PUG_BAGGED_FOOD_ASSEMBLY_SEAL_RADIUS

    if action == "down" then
        if t and dist and dist <= radius then
            state.sealing = true
            state.sealLastT = t
            PugBaggedFoodAssemblyMarkSealBetween(state, t, t)
        end
        return true
    elseif action == "move" then
        if state.sealing and t and dist and dist <= (radius * 2.0) then
            PugBaggedFoodAssemblyMarkSealBetween(state, state.sealLastT or t, t)
            state.sealLastT = t
            if (tonumber(state.sealProgress) or 0.0) >= PUG_BAGGED_FOOD_ASSEMBLY_SEAL_THRESHOLD then
                PugBaggedFoodAssemblyFinishSeal(state)
            end
        end
        return true
    elseif action == "up" then
        state.sealing = false
        state.sealLastT = nil
        if (tonumber(state.sealProgress) or 0.0) >= PUG_BAGGED_FOOD_ASSEMBLY_SEAL_THRESHOLD then
            PugBaggedFoodAssemblyFinishSeal(state)
        else
            PugBaggedFoodAssemblyUpdateSealStep(state)
            PugBurgerAssemblySendUpdate()
        end
        return true
    end

    return false
end

local function PugBurgerAssemblyPlaceOnStack(step)
    local state = ActiveBurgerAssembly
    if not state or not step or not step.entity then return end

    if state.assemblyMode == "bagged_food" then
        PugBaggedFoodAssemblyPlaceInBag(step)
        return
    elseif state.assemblyMode == "fries" then
        PugFriesAssemblyPlaceInContainer(step)
        return
    elseif state.assemblyMode == "nuggets" then
        PugNuggetsAssemblyPlaceInContainer(step)
        return
    elseif state.assemblyMode == "pizza" then
        PugPizzaAssemblyPlaceTopping(step)
        return
    elseif state.assemblyMode == "drink" then
        if step.kind == "ice" then
            PugDrinkAssemblyPlaceIceInCup(step)
        else
            PugDrinkAssemblyPlaceCup(step)
        end
        return
    end

    local stackIndex = state.stackCount or 0
    local pos = PugBurgerAssemblyStackPosition(state, stackIndex)
    PugBurgerAssemblyMoveStep(step, pos)
    PugBurgerAssemblyApplyRotation(state, step)
    FreezeEntityPosition(step.entity, true)
    step.status = "placed"
    step.statusText = "Placed"
    state.stackCount = stackIndex + 1
    state.currentIndex = state.currentIndex + 1

    if state.currentIndex > #state.steps then
        PugBurgerAssemblySendUpdate()
        CreateThread(function()
            Wait(250)
            if ActiveBurgerAssembly == state then
                PugBurgerAssemblyFinish(true)
            end
        end)
    else
        PugBurgerAssemblySendUpdate()
    end
end

local function PugBurgerAssemblyStepMarkerCoords(state, step)
    if not step or not step.entity or not DoesEntityExist(step.entity) then return nil end

    local coords = GetEntityCoords(step.entity)
    local useSmallBallMarker = state and (
        state.completionFlag == "BurgerAssemblyComplete"
        or state.assemblyMode == nil
        or (state.assemblyMode == "fries" and step.action == "assemble")
        or (state.assemblyMode == "bagged_food" and step.action == "assemble")
    )
    local useModelCenterZ = useSmallBallMarker
    if GetModelDimensions and GetOffsetFromEntityInWorldCoords then
        local minDim, maxDim = GetModelDimensions(GetEntityModel(step.entity))
        if minDim and maxDim then
            local centerX = ((tonumber(minDim.x) or 0.0) + (tonumber(maxDim.x) or 0.0)) * 0.5
            local centerY = ((tonumber(minDim.y) or 0.0) + (tonumber(maxDim.y) or 0.0)) * 0.5
            local centerZ = useModelCenterZ and (((tonumber(minDim.z) or 0.0) + (tonumber(maxDim.z) or 0.0)) * 0.5) or 0.0
            if useModelCenterZ or math.abs(centerX) > 0.001 or math.abs(centerY) > 0.001 then
                local centered = GetOffsetFromEntityInWorldCoords(step.entity, centerX, centerY, centerZ)
                if centered then
                    coords = vector3(centered.x, centered.y, useModelCenterZ and centered.z or coords.z)
                end
            end
        end
    end

    if type(step.markerOffset) == "table" then
        local markerOffset = PugBurgerAssemblyRotateOffset(step.markerOffset, state and state.heading or 0.0)
        coords = vector3(coords.x + markerOffset.x, coords.y + markerOffset.y, coords.z + markerOffset.z)
    end

    return coords
end

local function PugBurgerAssemblyDrawCurrentStepMarker(state)
    if not state or state.cooking or state.respawning or state.markerReleaseTransition then return end

    local current = state.steps and state.steps[state.currentIndex]
    if not PugBurgerAssemblyCanSelect(current) then return end
    if state.selected == current then return end
    if current.action == "salt" and state.saltRaised then return end
    if state.assemblyMode == "drink" and current.kind ~= "ice" then return end
    if state.assemblyMode == "fries" and current.action == "salt" then return end

    local coords = PugBurgerAssemblyStepMarkerCoords(state, current)
    if not coords then return end
    local markerZ = tonumber(current.markerZOffset)
    if markerZ == nil then markerZ = 0.035 end
    local isBurgerAssembly = state.completionFlag == "BurgerAssemblyComplete" or state.assemblyMode == nil
    local useSmallBallMarker = isBurgerAssembly
        or (state.assemblyMode == "fries" and current.action == "assemble")
        or (state.assemblyMode == "bagged_food" and current.action == "assemble")
    if useSmallBallMarker then
        local ballSize = tonumber(current.markerBallSize) or 0.026
        local ballZ = tonumber(current.markerBallZOffset or current.markerZOffset) or 0.0
        DrawMarker(28, coords.x, coords.y, coords.z + ballZ, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, ballSize, ballSize, ballSize, 255, 255, 255, 170, false, false, 2, false, nil, nil, false)
        return
    end

    local markerSize = tonumber(current.markerSize) or (isBurgerAssembly and 0.205 or 0.18)
    local markerThickness = tonumber(current.markerThickness) or (isBurgerAssembly and 0.008 or 0.02)
    local r, g, b, a = 255, 255, 255, 185
    DrawMarker(25, coords.x, coords.y, coords.z + markerZ, 0.0, 0.0, 0.0, 0.0, 0.0, state.heading or 0.0, markerSize, markerSize, markerThickness, r, g, b, a, false, false, 2, false, nil, nil, false)
end

function PugDrinkAssemblyUpdatePropOutline(state)
    if not state or state.assemblyMode ~= "drink" then return end

    local current = state.steps and state.steps[state.currentIndex]
    local ent = nil
    local outlineColor = { r = 255, g = 255, b = 255, a = 165, shader = 1 }

    if PugBurgerAssemblyCanSelect(current) and current.entity and DoesEntityExist(current.entity) then
        ent = current.entity
        if current.kind == "ice" then
            outlineColor = { r = 255, g = 255, b = 255, a = 165, shader = 1 }
        end
    end

    if state.drinkOutlineEntity and state.drinkOutlineEntity ~= ent then
        PugBurgerAssemblySetEntityOutline(state.drinkOutlineEntity, false)
        state.drinkOutlineEntity = nil
    end

    if ent then
        PugBurgerAssemblySetEntityOutline(ent, true, outlineColor)
        state.drinkOutlineEntity = ent
    end
end

function PugFriesAssemblyUpdateSaltOutline(state)
    if not state then return end

    local current = state.steps and state.steps[state.currentIndex]
    local ent = nil
    if current and current.action == "salt" and (state.saltRaised or state.assemblyMode == "fries") and current.entity and DoesEntityExist(current.entity) then
        ent = current.entity
    end

    if state.saltOutlineEntity and state.saltOutlineEntity ~= ent then
        PugBurgerAssemblySetEntityOutline(state.saltOutlineEntity, false)
        state.saltOutlineEntity = nil
    end

    if ent then
        PugBurgerAssemblySetEntityOutline(ent, true)
        state.saltOutlineEntity = ent
    end
end

local function PugBurgerAssemblyHidePlayerLocally()
    if type(SetEntityLocallyInvisible) ~= "function" then return end

    local ped = PlayerPedId()
    if ped and ped ~= 0 then
        SetEntityLocallyInvisible(ped)
    end
end

local function PugBurgerAssemblyDrawLoop(state)
    CreateThread(function()
        ExecuteCommand("weaponsling")
        while ActiveBurgerAssembly == state do
            DisableControlAction(0, 1, true)
            DisableControlAction(0, 2, true)
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 30, true)
            DisableControlAction(0, 31, true)
            DisableControlAction(0, 32, true)
            DisableControlAction(0, 33, true)
            DisableControlAction(0, 34, true)
            DisableControlAction(0, 35, true)
            DisablePlayerFiring(PlayerPedId(), true)

            PugBurgerAssemblyHidePlayerLocally()
            PugBurgerAssemblyUpdateWeightedDrag(state)
            PugBaggedFoodAssemblyUpdateOpenBagDragAlpha(state)
            if state.selected then
                PugBurgerAssemblyEnsurePlacementGhost(state, state.selected)
            else
                PugBurgerAssemblyDeletePlacementGhost(state)
            end
            PugBurgerAssemblyDrawCurrentStepMarker(state)
            PugDrinkAssemblyUpdatePropOutline(state)
            PugFriesAssemblyUpdateSaltOutline(state)
            PugFriesAssemblyDrawSaltParticles(state)
            PugBaggedFoodAssemblyDrawSealGuide(state)
            Wait(0)
        end
        ExecuteCommand("weaponsling")
    end)
end

local function PugFoodAssemblyUpdateRunText(state)
    if not state or type(state.data) ~= "table" then return end

    local baseTitle = state.assemblyBaseTitle or state.title or "Burger Assembly"
    local required, _, current = PugFoodAssemblyRunInfo(state.data)
    state.assemblyRequired = required
    state.assemblyRun = current
    state.title = PugFoodAssemblyTitle(baseTitle, state.data)

    if state.assemblyMode == "nuggets" then
        state.subtitle = required > 1 and ("Fill nuggets container %d/%d."):format(current, required) or "Fill the container with five nuggets."
    elseif state.assemblyMode == "fries" then
        state.subtitle = required > 1 and ("Fill fry container %d/%d."):format(current, required) or "Fill the fry container with the world props."
    elseif state.assemblyMode == "pizza" then
        state.subtitle = required > 1 and ("Top pizza %d/%d with cheese, pepperoni, onions, basil, and salt."):format(current, required) or "Top the pizza with cheese, pepperoni, onions, basil, and salt."
    elseif state.assemblyMode == "bagged_food" then
        state.subtitle = required > 1 and ("Pack bagged meal %d/%d."):format(current, required) or "Pack the burger, fries, and drink, then seal the bag."
    elseif state.assemblyMode == "drink" then
        state.subtitle = required > 1 and ("%s %d/%d."):format(state.drinkRunLabel or "Pour drink", current, required) or (state.drinkSubtitle or "Pour the drink into the cup.")
    else
        state.subtitle = required > 1 and ("Build burger %d/%d with the world props."):format(current, required) or "Build the burger with the world props."
    end
end

local function PugBurgerAssemblySpawnBurgerRun(state)
    if not state then return end

    local layout = state.data and state.data.CookStationPresetLayout
    PugBurgerAssemblyApplyPresetLayout(state, layout)

    local griddleEntry = PugBurgerAssemblyLayoutEntry(layout, 1)
    local griddleCoords = PugBurgerAssemblyLayoutCoords(griddleEntry)
    if griddleCoords then
        PugBurgerAssemblySpawnStaticPropAt(state, PUG_BURGER_ASSEMBLY_GRIDDLE_MODEL, griddleCoords, PugBurgerAssemblyLayoutRotation(griddleEntry) or { x = 0.0, y = 0.0, z = state.heading or 0.0 }, PUG_BURGER_ASSEMBLY_GRIDDLE_SCALE)
    else
        PugBurgerAssemblySpawnStaticProp(state, PUG_BURGER_ASSEMBLY_GRIDDLE_MODEL, PUG_BURGER_ASSEMBLY_GRIDDLE_OFFSET, { x = 0.0, y = 0.0, z = 0.0 }, PUG_BURGER_ASSEMBLY_GRIDDLE_SCALE)
    end

    local plateEntry = PugBurgerAssemblyLayoutEntry(layout, 2)
    local plateCoords = PugBurgerAssemblyLayoutCoords(plateEntry)
    if plateCoords then
        PugBurgerAssemblySpawnStaticPropAt(state, PUG_BURGER_ASSEMBLY_PLATE_MODELS, plateCoords, PugBurgerAssemblyLayoutRotation(plateEntry) or { x = 0.0, y = 0.0, z = state.heading or 0.0 }, PUG_BURGER_ASSEMBLY_PLATE_SCALE)
    else
        PugBurgerAssemblySpawnStaticProp(state, PUG_BURGER_ASSEMBLY_PLATE_MODELS, PUG_BURGER_ASSEMBLY_PLATE_OFFSET, { x = 0.0, y = 0.0, z = 0.0 }, PUG_BURGER_ASSEMBLY_PLATE_SCALE)
    end

    for _, step in ipairs(state.steps or {}) do
        PugBurgerAssemblyCreateStepProp(state, step)
    end
end

local function PugFoodAssemblyRespawnCurrentRun(state)
    if not state or ActiveBurgerAssembly ~= state or type(state.data) ~= "table" then return false end

    state.respawning = true
    PugBurgerAssemblyDeleteProps(state)

    state.selected = nil
    state.cooking = false
    state.salting = false
    state.markerReleaseTransition = false
    state.currentIndex = 1
    state.stackCount = 0
    state.saltRaised = nil
    state.saltClicks = nil
    state.saltRequired = nil
    state.saltFxUntil = nil
    state.saltFxOrigin = nil
    state.saltFxHandle = nil
    state.pouring = false
    state.drinkCupWorld = nil
    state.drinkIceCount = 0
    state.drinkPourFxHandle = nil
    state.drinkPourFxWorldSpace = nil
    state.drinkPourFxRibbon = nil
    state.containerEntity = nil
    state.completedEntity = nil
    state.pizzaBaseEntity = nil
    state.saltGhostEntity = nil
    state.bagOpenEntity = nil
    state.bagClosedEntity = nil
    state.baggedPlacedCount = 0
    state.sealing = false
    state.sealProgress = 0.0
    state.sealVisited = nil
    state.sealVisitedCount = nil
    state.sealLastT = nil
    state.sealCompleting = false
    state.staticProps = {}

    PugFoodAssemblyUpdateRunText(state)

    if state.assemblyMode == "bagged_food" then
        state.steps = PugBaggedFoodAssemblyDefaultSteps()
        state.totalSteps = #state.steps

        local layout = state.data.CookStationPresetLayout
        PugBaggedFoodAssemblyApplyPresetLayout(state, layout)
        PugBaggedFoodAssemblySpawnOpenBag(state)
        for _, step in ipairs(state.steps) do
            PugBurgerAssemblyCreateStepProp(state, step)
        end
    elseif state.assemblyMode == "fries" or state.assemblyMode == "nuggets" then
        local isNuggets = state.assemblyMode == "nuggets"
        state.steps = isNuggets and PugNuggetsAssemblyDefaultSteps() or PugFriesAssemblyDefaultSteps()
        state.totalSteps = #state.steps

        local layout = state.data.CookStationPresetLayout
        if isNuggets then
            PugNuggetsAssemblyApplyPresetLayout(state, layout)
        else
            PugFriesAssemblyApplyPresetLayout(state, layout)
        end

        PugFriesAssemblySpawnContainer(state)
        for _, step in ipairs(state.steps) do
            PugBurgerAssemblyCreateStepProp(state, step)
        end

        local saltStep = PugBurgerAssemblyFindStep("salt")
        if saltStep then
            saltStep.status = "waiting"
            saltStep.statusText = "Waiting"
            saltStep.statusHint = "Salt: 0/3"
        end
    elseif state.assemblyMode == "pizza" then
        state.steps = PugPizzaAssemblyDefaultSteps()
        state.totalSteps = #state.steps

        local layout = state.data.CookStationPresetLayout
        PugPizzaAssemblyApplyPresetLayout(state, layout)
        PugPizzaAssemblySpawnBase(state)
        for _, step in ipairs(state.steps) do
            PugBurgerAssemblyCreateStepProp(state, step)
        end
    elseif state.assemblyMode == "drink" then
        if PugDrinkAssemblyUseConfigForData then
            PugDrinkAssemblyUseConfigForData(state.data)
        end
        state.steps = PugDrinkAssemblyDefaultSteps()
        state.totalSteps = #state.steps

        local layout = state.data.CookStationPresetLayout
        PugDrinkAssemblyApplyPresetLayout(state, layout)
        for _, step in ipairs(state.steps) do
            PugBurgerAssemblyCreateStepProp(state, step)
        end
    else
        state.steps = PugBurgerAssemblyDefaultSteps()
        state.totalSteps = #state.steps
        PugBurgerAssemblySpawnBurgerRun(state)
    end

    state.respawning = false
    PugBurgerAssemblySendUpdate()
    return true
end

local function PugBurgerAssemblyStop(sendClose)
    local state = ActiveBurgerAssembly
    ActiveBurgerAssembly = nil

    PugBurgerAssemblyDeleteProps(state)

    if state and state.cam and DoesCamExist(state.cam) then
        RenderScriptCams(false, true, 350, true, true)
        DestroyCam(state.cam, false)
    else
        RenderScriptCams(false, true, 350, true, true)
    end

    FreezeEntityPosition(PlayerPedId(), false)
    SetNuiFocus(false, false)
    if SetNuiFocusKeepInput then SetNuiFocusKeepInput(false) end

    if sendClose ~= false then
        SendNUIMessage({ type = "burgerAssembly", action = "close" })
    end
end

PugBurgerAssemblyFinish = function(success)
    local state = ActiveBurgerAssembly

    if success and state and type(state.data) == "table" then
        local completionFlag = state.completionFlag or "BurgerAssemblyComplete"
        local required, completed = PugFoodAssemblyRunInfo(state.data)
        completed = completed + 1
        state.data.AssemblyRequired = required
        state.data.CraftRuns = required
        state.data.AssemblyCompleted = completed

        if completed < required then
            state.data[completionFlag] = nil
            BusinessNotify(("Assembly %d/%d complete."):format(completed, required), "success")
            if PugFoodAssemblyRespawnCurrentRun(state) then
                return
            end
            PugBurgerAssemblyStop(true)
            TriggerEvent("Pug:client:CraftBusinessItem", state.data)
            return
        end

        state.data[completionFlag] = true
        PugBurgerAssemblyStop(true)
        TriggerEvent("Pug:client:CraftBusinessItem", state.data)
    elseif not success then
        PugBurgerAssemblyStop(true)
        ClearPedTasksImmediately(PlayerPedId())
        DestroyAllProps()
        BusinessNotify(Config.LangT["Canceled"] or "Canceled", "error")
    end
end

RegisterNUICallback("BurgerAssemblyResult", function(data, cb)
    PugBurgerAssemblyFinish(type(data) == "table" and data.success == true)
    if cb then cb({ ok = true }) end
end)

RegisterNUICallback("BurgerAssemblyMouse", function(data, cb)
    local state = ActiveBurgerAssembly
    if not state or type(data) ~= "table" then
        if cb then cb({ ok = false }) end
        return
    end

    local coords, cursorX, cursorY = PugBurgerAssemblyCursorToWorld(data)
    state.cursorWorld = coords
    state.cursorScreenX = cursorX
    state.cursorScreenY = cursorY
    local action = tostring(data.action or "")
    local current = state.steps and state.steps[state.currentIndex]

    if current and current.action == "seal" then
        PugBaggedFoodAssemblyHandleSealMouse(state, action, cursorX, cursorY)
        if cb then cb({ ok = true }) end
        return
    end

    if action == "down" then
        if current and current.action == "salt" and PugBurgerAssemblyCanSelect(current) then
            local saltHit = PugBurgerAssemblyScreenHitsStep(state, current, cursorX, cursorY, PUG_FRIES_ASSEMBLY_SALT_SCREEN_RADIUS)
            if not saltHit and not state.saltRaised and coords then
                local entCoords = GetEntityCoords(current.entity)
                saltHit = #(vector3(entCoords.x, entCoords.y, state.planeZ) - vector3(coords.x, coords.y, state.planeZ)) <= 0.35
            end

            if saltHit then
                if state.saltRaised then
                    PugFriesAssemblyHandleSaltClick(current)
                else
                    state.selected = current
                    current.dragTarget = GetEntityCoords(current.entity)
                    PugBurgerAssemblyApplyEntityRotation(current.entity, 68.0, 0.0, state.heading or 0.0)
                    PugBurgerAssemblyEnsurePlacementGhost(state, current)
                    FreezeEntityPosition(current.entity, false)
                end
            end
            if cb then cb({ ok = true }) end
            return
        end

        if coords and PugBurgerAssemblyCanSelect(current) then
            local entCoords = GetEntityCoords(current.entity)
            local canGrab = #(entCoords - coords) <= 0.35
            if state.assemblyMode == "drink" and current.kind == "ice" then
                canGrab = PugBurgerAssemblyScreenHitsStep(state, current, cursorX, cursorY, PUG_DRINK_ASSEMBLY_ICE_SCREEN_RADIUS or 0.045)
            end
            if canGrab then
                state.selected = current
                current.dragTarget = entCoords
                if state.assemblyMode == "nuggets" and current.kind == "nugget" then
                    PugBurgerAssemblyApplyEntityRotation(current.entity, 90.0, 0.0, state.heading or 0.0)
                    PugBurgerAssemblyApplyStepScale(current)
                elseif state.assemblyMode == "drink" and current.kind == "ice" then
                    local _, rot = PugDrinkAssemblyIcePlacementTransform(state, current)
                    PugBurgerAssemblyApplyEntityRotation(current.entity, rot and rot.x or 0.0, rot and rot.y or 0.0, rot and rot.z or state.heading or 0.0)
                    PugBurgerAssemblyApplyStepScale(current)
                    current.dragTarget = PugBurgerAssemblyDragCoords(state, current, entCoords)
                end
                PugBurgerAssemblyEnsurePlacementGhost(state, current)
                FreezeEntityPosition(current.entity, false)
            end
        end
    elseif action == "move" then
        if state.selected and coords then
            state.selected.dragTarget = PugBurgerAssemblyDragCoords(state, state.selected, coords)
        end
    elseif action == "up" then
        local selected = state.selected
        if selected then
            state.markerReleaseTransition = true
        end
        state.selected = nil

        if selected then
            local releaseCoords = selected.dragTarget or coords
            selected.dragTarget = nil
            if selected.action ~= "salt" then
                PugBurgerAssemblyDeletePlacementGhost(state)
            end
            FreezeEntityPosition(selected.entity, true)
            if not releaseCoords then
                PugBurgerAssemblyResetStep(selected)
            elseif selected.action == "salt" then
                local guide = PugFriesAssemblySaltShakePosition(state)
                if guide and #(vector3(releaseCoords.x, releaseCoords.y, guide.z) - vector3(guide.x, guide.y, guide.z)) <= PUG_FRIES_ASSEMBLY_SALT_DROP_RADIUS then
                    PugFriesAssemblyPlaceSaltAtGuide(selected)
                else
                    PugBurgerAssemblyResetStep(selected)
                end
            elseif selected.action == "grill" then
                local grill = PugBurgerAssemblyGrillPosition(state)
                if #(vector3(releaseCoords.x, releaseCoords.y, state.planeZ) - vector3(grill.x, grill.y, state.planeZ)) <= 0.45 then
                    PugBurgerAssemblyStartCook(selected)
                else
                    PugBurgerAssemblyResetStep(selected)
                end
            elseif selected.action == "cheese" then
                PugPizzaAssemblyFinishCheese(selected)
            elseif selected.action == "pour" then
                local guide = PugDrinkAssemblyPourPosition(state, selected)
                if guide and #(vector3(releaseCoords.x, releaseCoords.y, guide.z) - vector3(guide.x, guide.y, guide.z)) <= PUG_DRINK_ASSEMBLY_POUR_DROP_RADIUS then
                    PugDrinkAssemblyStartPour(selected)
                else
                    PugBurgerAssemblyResetStep(selected)
                end
            elseif selected.action == "assemble" then
                local assembly = PugBurgerAssemblyStackPosition(state, 0)
                local dropRadius = state.dropRadius or PUG_BURGER_ASSEMBLY_STACK_DROP_RADIUS
                if state.assemblyMode == "bagged_food" then
                    assembly = PugBaggedFoodAssemblyGuideTransform(state, selected) or PugBaggedFoodAssemblyBagPosition(state)
                    dropRadius = state.dropRadius or PUG_BAGGED_FOOD_ASSEMBLY_DROP_RADIUS or dropRadius
                elseif state.assemblyMode == "drink" and selected.kind == "ice" then
                    assembly = PugDrinkAssemblyIcePlacementTransform(state, selected)
                    dropRadius = selected.dropRadius or state.dropRadius or PUG_DRINK_ASSEMBLY_DROP_RADIUS or dropRadius
                end
                if assembly and #(vector3(releaseCoords.x, releaseCoords.y, state.planeZ) - vector3(assembly.x, assembly.y, state.planeZ)) <= dropRadius then
                    PugBurgerAssemblyPlaceOnStack(selected)
                else
                    PugBurgerAssemblyResetStep(selected)
                end
            end
        end

        if ActiveBurgerAssembly == state then
            state.markerReleaseTransition = false
        end
    end

    if cb then cb({ ok = true }) end
end)

local function PugBurgerAssemblyStart(data)
    if ActiveBurgerAssembly then
        BusinessNotify("A burger is already being assembled.", "error")
        return true
    end

    local base = PugBurgerAssemblyBaseCoords(data)
    local heading = PugBurgerAssemblyNormalizeHeading(tonumber(data.CookStationPresetHeading) or tonumber(data.Heading) or GetEntityHeading(PlayerPedId()))
    local planeZ = base.z + 0.10
    local camHeight = 1.10
    local fov = 45.0
    local cam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    local camOffset = PugBurgerAssemblyRotateOffset({ x = -0.05, y = -0.2, z = 0.0 }, heading)
    local camPos = vector3(base.x + camOffset.x, base.y + camOffset.y, base.z + camHeight)
    local camRot = vector3(-80.0, 0.0, heading)
    SetCamCoord(cam, camPos.x, camPos.y, camPos.z)
    SetCamRot(cam, camRot.x, camRot.y, camRot.z, 2)
    SetCamFov(cam, fov)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 350, true, true)

    local craftData = {}
    for k, v in pairs(data) do craftData[k] = v end
    local steps = PugBurgerAssemblyDefaultSteps()
    local assemblyRequired, _, assemblyRun = PugFoodAssemblyRunInfo(craftData)
    local title = PugFoodAssemblyTitle("Burger Assembly", craftData)

    ActiveBurgerAssembly = {
        cam = cam,
        data = craftData,
        base = base,
        heading = heading,
        planeZ = planeZ,
        camPos = camPos,
        camRot = camRot,
        fov = fov,
        steps = steps,
        staticProps = {},
        currentIndex = 1,
        totalSteps = #steps,
        stackCount = 0,
        cookDuration = 3500,
        completionFlag = "BurgerAssemblyComplete",
        assemblyBaseTitle = "Burger Assembly",
        assemblyRequired = assemblyRequired,
        assemblyRun = assemblyRun,
        title = title,
        subtitle = assemblyRequired > 1 and ("Build burger %d/%d with the world props."):format(assemblyRun, assemblyRequired) or "Build the burger with the world props.",
        defaultHint = "Use the mouse to move the burger props.",
        completeHint = "Burger complete.",
        assemblyTargetLabel = "plate",
    }

    local layout = craftData.CookStationPresetLayout
    PugBurgerAssemblyApplyPresetLayout(ActiveBurgerAssembly, layout)

    local griddleEntry = PugBurgerAssemblyLayoutEntry(layout, 1)
    local griddleCoords = PugBurgerAssemblyLayoutCoords(griddleEntry)
    if griddleCoords then
        PugBurgerAssemblySpawnStaticPropAt(ActiveBurgerAssembly, PUG_BURGER_ASSEMBLY_GRIDDLE_MODEL, griddleCoords, PugBurgerAssemblyLayoutRotation(griddleEntry) or { x = 0.0, y = 0.0, z = heading }, PUG_BURGER_ASSEMBLY_GRIDDLE_SCALE)
    else
        PugBurgerAssemblySpawnStaticProp(ActiveBurgerAssembly, PUG_BURGER_ASSEMBLY_GRIDDLE_MODEL, PUG_BURGER_ASSEMBLY_GRIDDLE_OFFSET, { x = 0.0, y = 0.0, z = 0.0 }, PUG_BURGER_ASSEMBLY_GRIDDLE_SCALE)
    end

    local plateEntry = PugBurgerAssemblyLayoutEntry(layout, 2)
    local plateCoords = PugBurgerAssemblyLayoutCoords(plateEntry)
    if plateCoords then
        PugBurgerAssemblySpawnStaticPropAt(ActiveBurgerAssembly, PUG_BURGER_ASSEMBLY_PLATE_MODELS, plateCoords, PugBurgerAssemblyLayoutRotation(plateEntry) or { x = 0.0, y = 0.0, z = heading }, PUG_BURGER_ASSEMBLY_PLATE_SCALE)
    else
        PugBurgerAssemblySpawnStaticProp(ActiveBurgerAssembly, PUG_BURGER_ASSEMBLY_PLATE_MODELS, PUG_BURGER_ASSEMBLY_PLATE_OFFSET, { x = 0.0, y = 0.0, z = 0.0 }, PUG_BURGER_ASSEMBLY_PLATE_SCALE)
    end

    for _, step in ipairs(steps) do
        PugBurgerAssemblyCreateStepProp(ActiveBurgerAssembly, step)
    end

    FreezeEntityPosition(PlayerPedId(), true)
    SetNuiFocus(true, true)
    if SetNuiFocusKeepInput then SetNuiFocusKeepInput(true) end

    local payload = PugBurgerAssemblyBuildPayload(ActiveBurgerAssembly) or {}
    payload.type = "burgerAssembly"
    payload.action = "open"
    payload.title = ActiveBurgerAssembly.title
    payload.item = data.Item
    payload.itemAmount = tonumber(data.ItemAmount) or 1
    SendNUIMessage(payload)
    PugBurgerAssemblyDrawLoop(ActiveBurgerAssembly)

    return true
end

function PugFriesAssemblyStart(data, assemblyMode)
    if ActiveBurgerAssembly then
        BusinessNotify("Food is already being assembled.", "error")
        return true
    end

    assemblyMode = tostring(assemblyMode or "fries"):lower()
    local isNuggets = assemblyMode == "nuggets"
    local base = PugBurgerAssemblyBaseCoords(data)
    local heading = PugBurgerAssemblyNormalizeHeading(tonumber(data.CookStationPresetHeading) or tonumber(data.Heading) or GetEntityHeading(PlayerPedId()))
    local planeZ = base.z + 0.10
    local fov = 50.0
    local cam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    local camPos = PugBurgerAssemblyWorld(base, heading, { x = 0.02, y = -0.62, z = 0.56 })
    local camAim = PugBurgerAssemblyWorld(base, heading, { x = 0.04, y = 0.02, z = 0.13 })
    SetCamCoord(cam, camPos.x, camPos.y, camPos.z)
    PointCamAtCoord(cam, camAim.x, camAim.y, camAim.z)
    SetCamFov(cam, fov)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 350, true, true)
    local camRot = GetCamRot(cam, 2)

    local craftData = {}
    for k, v in pairs(data) do craftData[k] = v end
    local steps = isNuggets and PugNuggetsAssemblyDefaultSteps() or PugFriesAssemblyDefaultSteps()
    local assemblyRequired, _, assemblyRun = PugFoodAssemblyRunInfo(craftData)
    local baseTitle = isNuggets and "Nuggets Assembly" or "Fries Assembly"
    local title = PugFoodAssemblyTitle(baseTitle, craftData)

    ActiveBurgerAssembly = {
        cam = cam,
        data = craftData,
        base = base,
        heading = heading,
        planeZ = planeZ,
        camPos = camPos,
        camRot = camRot,
        fov = fov,
        steps = steps,
        staticProps = {},
        currentIndex = 1,
        totalSteps = #steps,
        stackCount = 0,
        assemblyMode = isNuggets and "nuggets" or "fries",
        completionFlag = isNuggets and "NuggetsAssemblyComplete" or "FriesAssemblyComplete",
        assemblyBaseTitle = baseTitle,
        assemblyRequired = assemblyRequired,
        assemblyRun = assemblyRun,
        title = title,
        subtitle = assemblyRequired > 1
            and (isNuggets and ("Fill nuggets container %d/%d."):format(assemblyRun, assemblyRequired) or ("Fill fry container %d/%d."):format(assemblyRun, assemblyRequired))
            or (isNuggets and "Fill the container with five nuggets." or "Fill the fry container with the world props."),
        defaultHint = isNuggets and "Use the mouse to move each nugget prop." or "Use the mouse to move the fries prop.",
        completeHint = isNuggets and "Nuggets complete." or "Fries complete.",
        assemblyTargetLabel = "container",
        dropRadius = PUG_FRIES_ASSEMBLY_DROP_RADIUS,
        nuggetsRequired = isNuggets and PUG_NUGGETS_ASSEMBLY_REQUIRED or nil,
        containerScale = isNuggets and PUG_NUGGETS_ASSEMBLY_CONTAINER_SCALE or nil,
    }

    local layout = craftData.CookStationPresetLayout
    if isNuggets then
        PugNuggetsAssemblyApplyPresetLayout(ActiveBurgerAssembly, layout)
    else
        PugFriesAssemblyApplyPresetLayout(ActiveBurgerAssembly, layout)
    end
    PugFriesAssemblySpawnContainer(ActiveBurgerAssembly)

    for _, step in ipairs(steps) do
        PugBurgerAssemblyCreateStepProp(ActiveBurgerAssembly, step)
    end
    local saltStep = PugBurgerAssemblyFindStep("salt")
    if saltStep then
        saltStep.status = "waiting"
        saltStep.statusText = "Waiting"
        saltStep.statusHint = "Salt: 0/3"
    end

    FreezeEntityPosition(PlayerPedId(), true)
    SetNuiFocus(true, true)
    if SetNuiFocusKeepInput then SetNuiFocusKeepInput(true) end

    local payload = PugBurgerAssemblyBuildPayload(ActiveBurgerAssembly) or {}
    payload.type = "burgerAssembly"
    payload.action = "open"
    payload.title = ActiveBurgerAssembly.title
    payload.item = data.Item
    payload.itemAmount = tonumber(data.ItemAmount) or 1
    SendNUIMessage(payload)
    PugBurgerAssemblyDrawLoop(ActiveBurgerAssembly)

    return true
end

function PugPizzaAssemblyStart(data)
    if ActiveBurgerAssembly then
        BusinessNotify("Food is already being assembled.", "error")
        return true
    end

    local base = PugBurgerAssemblyBaseCoords(data)
    local heading = PugBurgerAssemblyNormalizeHeading(tonumber(data.CookStationPresetHeading) or tonumber(data.Heading) or GetEntityHeading(PlayerPedId()))
    local planeZ = base.z + 0.10
    local fov = 48.0
    local cam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    local camPos = PugBurgerAssemblyWorld(base, heading, { x = 0.04, y = -0.58, z = 0.58 })
    local camAim = PugBurgerAssemblyWorld(base, heading, { x = 0.08, y = 0.0, z = 0.10 })
    SetCamCoord(cam, camPos.x, camPos.y, camPos.z)
    PointCamAtCoord(cam, camAim.x, camAim.y, camAim.z)
    SetCamFov(cam, fov)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 350, true, true)
    local camRot = GetCamRot(cam, 2)

    local craftData = {}
    for k, v in pairs(data) do craftData[k] = v end
    local steps = PugPizzaAssemblyDefaultSteps()
    local assemblyRequired, _, assemblyRun = PugFoodAssemblyRunInfo(craftData)
    local title = PugFoodAssemblyTitle("Pizza Assembly", craftData)

    ActiveBurgerAssembly = {
        cam = cam,
        data = craftData,
        base = base,
        heading = heading,
        planeZ = planeZ,
        camPos = camPos,
        camRot = camRot,
        fov = fov,
        steps = steps,
        staticProps = {},
        currentIndex = 1,
        totalSteps = #steps,
        stackCount = 0,
        assemblyMode = "pizza",
        completionFlag = "PizzaAssemblyComplete",
        assemblyBaseTitle = "Pizza Assembly",
        assemblyRequired = assemblyRequired,
        assemblyRun = assemblyRun,
        title = title,
        subtitle = assemblyRequired > 1 and ("Top pizza %d/%d with cheese, pepperoni, onions, basil, and salt."):format(assemblyRun, assemblyRequired) or "Top the pizza with cheese, pepperoni, onions, basil, and salt.",
        defaultHint = "Use the mouse to move each pizza prop.",
        completeHint = "Pizza complete.",
        assemblyTargetLabel = "pizza",
        dropRadius = PUG_PIZZA_ASSEMBLY_DROP_RADIUS,
        dragHoverZ = PUG_PIZZA_ASSEMBLY_DRAG_HOVER_Z,
        icon = "fa-solid fa-pizza-slice",
    }

    local layout = craftData.CookStationPresetLayout
    PugPizzaAssemblyApplyPresetLayout(ActiveBurgerAssembly, layout)
    PugPizzaAssemblySpawnBase(ActiveBurgerAssembly)

    for _, step in ipairs(steps) do
        PugBurgerAssemblyCreateStepProp(ActiveBurgerAssembly, step)
    end

    FreezeEntityPosition(PlayerPedId(), true)
    SetNuiFocus(true, true)
    if SetNuiFocusKeepInput then SetNuiFocusKeepInput(true) end

    local payload = PugBurgerAssemblyBuildPayload(ActiveBurgerAssembly) or {}
    payload.type = "burgerAssembly"
    payload.action = "open"
    payload.title = ActiveBurgerAssembly.title
    payload.item = data.Item
    payload.itemAmount = tonumber(data.ItemAmount) or 1
    SendNUIMessage(payload)
    PugBurgerAssemblyDrawLoop(ActiveBurgerAssembly)

    return true
end

function PugBaggedFoodAssemblyStart(data)
    if ActiveBurgerAssembly then
        BusinessNotify("Food is already being assembled.", "error")
        return true
    end

    local base = PugBurgerAssemblyBaseCoords(data)
    local heading = PugBurgerAssemblyNormalizeHeading(tonumber(data.CookStationPresetHeading) or tonumber(data.Heading) or GetEntityHeading(PlayerPedId()))
    local planeZ = base.z + 0.10
    local fov = 55.0
    local cam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    local camPos = PugBurgerAssemblyWorld(base, heading, { x = 0.02, y = -0.92, z = 0.68 })
    local camAim = PugBurgerAssemblyWorld(base, heading, { x = 0.02, y = 0.02, z = 0.10 })
    SetCamCoord(cam, camPos.x, camPos.y, camPos.z)
    PointCamAtCoord(cam, camAim.x, camAim.y, camAim.z)
    SetCamFov(cam, fov)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 350, true, true)
    local camRot = GetCamRot(cam, 2)

    local craftData = {}
    for k, v in pairs(data) do craftData[k] = v end
    local steps = PugBaggedFoodAssemblyDefaultSteps()
    local assemblyRequired, _, assemblyRun = PugFoodAssemblyRunInfo(craftData)
    local title = PugFoodAssemblyTitle("Bagged Food Assembly", craftData)

    ActiveBurgerAssembly = {
        cam = cam,
        data = craftData,
        base = base,
        heading = heading,
        planeZ = planeZ,
        camPos = camPos,
        camRot = camRot,
        fov = fov,
        steps = steps,
        staticProps = {},
        currentIndex = 1,
        totalSteps = #steps,
        stackCount = 0,
        assemblyMode = "bagged_food",
        completionFlag = "BaggedFoodAssemblyComplete",
        assemblyBaseTitle = "Bagged Food Assembly",
        assemblyRequired = assemblyRequired,
        assemblyRun = assemblyRun,
        title = title,
        subtitle = assemblyRequired > 1 and ("Pack bagged meal %d/%d."):format(assemblyRun, assemblyRequired) or "Pack the burger, fries, and drink, then seal the bag.",
        defaultHint = "Use the mouse to move each item into the open bag.",
        completeHint = "Bagged meal complete.",
        assemblyTargetLabel = "bag",
        dropRadius = PUG_BAGGED_FOOD_ASSEMBLY_DROP_RADIUS,
        dragHoverZ = PUG_BAGGED_FOOD_ASSEMBLY_DRAG_HOVER_Z,
        dragFollow = PUG_BAGGED_FOOD_ASSEMBLY_DRAG_FOLLOW,
        dragSnapDistance = PUG_BAGGED_FOOD_ASSEMBLY_DRAG_SNAP_DISTANCE,
        baggedPlacedCount = 0,
        sealProgress = 0.0,
        icon = "fa-solid fa-bag-shopping",
    }

    local layout = craftData.CookStationPresetLayout
    PugBaggedFoodAssemblyApplyPresetLayout(ActiveBurgerAssembly, layout)
    PugBaggedFoodAssemblySpawnOpenBag(ActiveBurgerAssembly)

    for _, step in ipairs(steps) do
        PugBurgerAssemblyCreateStepProp(ActiveBurgerAssembly, step)
    end

    FreezeEntityPosition(PlayerPedId(), true)
    SetNuiFocus(true, true)
    if SetNuiFocusKeepInput then SetNuiFocusKeepInput(true) end

    local payload = PugBurgerAssemblyBuildPayload(ActiveBurgerAssembly) or {}
    payload.type = "burgerAssembly"
    payload.action = "open"
    payload.title = ActiveBurgerAssembly.title
    payload.item = data.Item
    payload.itemAmount = tonumber(data.ItemAmount) or 1
    SendNUIMessage(payload)
    PugBurgerAssemblyDrawLoop(ActiveBurgerAssembly)

    return true
end

function PugDrinkAssemblyStart(data)
    if ActiveBurgerAssembly then
        BusinessNotify("Food is already being assembled.", "error")
        return true
    end

    if PugDrinkAssemblyUseConfigForData then
        PugDrinkAssemblyUseConfigForData(data)
    end

    local base = PugBurgerAssemblyBaseCoords(data)
    local heading = PugBurgerAssemblyNormalizeHeading(tonumber(data.CookStationPresetHeading) or tonumber(data.Heading) or GetEntityHeading(PlayerPedId()))
    local planeZ = base.z + 0.10
    local fov = 48.0
    local cam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    local camPos = PugBurgerAssemblyWorld(base, heading, { x = 0.02, y = -0.56, z = 0.52 })
    local camAim = PugBurgerAssemblyWorld(base, heading, { x = 0.00, y = 0.02, z = 0.09 })
    SetCamCoord(cam, camPos.x, camPos.y, camPos.z)
    PointCamAtCoord(cam, camAim.x, camAim.y, camAim.z)
    SetCamFov(cam, fov)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 350, true, true)
    local camRot = GetCamRot(cam, 2)

    local craftData = {}
    for k, v in pairs(data) do craftData[k] = v end
    local steps = PugDrinkAssemblyDefaultSteps()
    local assemblyRequired, _, assemblyRun = PugFoodAssemblyRunInfo(craftData)
    local titleBase = PUG_DRINK_ASSEMBLY_TITLE or "Drink Assembly"
    local runLabel = PUG_DRINK_ASSEMBLY_RUN_LABEL or "Pour drink"
    local subtitle = PUG_DRINK_ASSEMBLY_SUBTITLE or "Pour the drink into the cup."
    local title = PugFoodAssemblyTitle(titleBase, craftData)

    ActiveBurgerAssembly = {
        cam = cam,
        data = craftData,
        base = base,
        heading = heading,
        planeZ = planeZ,
        camPos = camPos,
        camRot = camRot,
        fov = fov,
        steps = steps,
        staticProps = {},
        currentIndex = 1,
        totalSteps = #steps,
        stackCount = 0,
        assemblyMode = "drink",
        completionFlag = "DrinkAssemblyComplete",
        assemblyBaseTitle = titleBase,
        assemblyRequired = assemblyRequired,
        assemblyRun = assemblyRun,
        title = title,
        subtitle = assemblyRequired > 1 and ("%s %d/%d."):format(runLabel, assemblyRun, assemblyRequired) or subtitle,
        defaultHint = PUG_DRINK_ASSEMBLY_DEFAULT_HINT or "Use the mouse to move the cup and pour the drink.",
        completeHint = PUG_DRINK_ASSEMBLY_COMPLETE_HINT or "Drink complete.",
        assemblyTargetLabel = "cup",
        drinkVariantKey = PUG_DRINK_ASSEMBLY_VARIANT_KEY or "drink",
        drinkRunLabel = runLabel,
        drinkPouringLabel = ("Pouring %s"):format((runLabel:gsub("^Pour%s+", ""))),
        drinkSubtitle = subtitle,
        drinkIceCount = 0,
        dropRadius = PUG_DRINK_ASSEMBLY_DROP_RADIUS,
        dragHoverZ = PUG_DRINK_ASSEMBLY_DRAG_HOVER_Z,
        pourDuration = PUG_DRINK_ASSEMBLY_POUR_DURATION,
        icon = PUG_DRINK_ASSEMBLY_ICON or "fa-solid fa-glass-water",
    }

    local layout = craftData.CookStationPresetLayout
    PugDrinkAssemblyApplyPresetLayout(ActiveBurgerAssembly, layout)

    for _, step in ipairs(steps) do
        PugBurgerAssemblyCreateStepProp(ActiveBurgerAssembly, step)
    end

    FreezeEntityPosition(PlayerPedId(), true)
    SetNuiFocus(true, true)
    if SetNuiFocusKeepInput then SetNuiFocusKeepInput(true) end

    local payload = PugBurgerAssemblyBuildPayload(ActiveBurgerAssembly) or {}
    payload.type = "burgerAssembly"
    payload.action = "open"
    payload.title = ActiveBurgerAssembly.title
    payload.item = data.Item
    payload.itemAmount = tonumber(data.ItemAmount) or 1
    SendNUIMessage(payload)
    PugBurgerAssemblyDrawLoop(ActiveBurgerAssembly)

    return true
end

function PugNuggetsAssemblyStart(data)
    return PugFriesAssemblyStart(data, "nuggets")
end

local function PugOrdersCleanupPickup(orderId)
    local pickup = BusinessOrderPickups[orderId]
    if type(pickup) ~= "table" then return end

    if pickup.zone then
        PugRemoveTargetZone(pickup.zone)
    end
    if pickup.prop then
        PugTargets_DeleteEntity(pickup.prop)
    end

    BusinessOrderPickups[orderId] = nil
    BusinessOrderPickupCollecting[orderId] = nil
end

function PugNPCOrdersCleanupDelivery(orderId)
    local delivery = BusinessNPCOrderDeliveries[orderId]
    if type(delivery) ~= "table" then return end

    if delivery.cleaningUp then
        return
    end

    if delivery.blip and DoesBlipExist(delivery.blip) then
        SetBlipRoute(delivery.blip, false)
        RemoveBlip(delivery.blip)
    end
    if delivery.entityTarget and delivery.ped then
        PugRemoveTargetEntity(delivery.ped, delivery.targetNames)
    end
    if delivery.zone then
        PugRemoveTargetZone(delivery.zone)
    end
    if delivery.ped then
        PugTargets_DeleteEntity(delivery.ped)
    end

    BusinessNPCOrderDeliveries[orderId] = nil
    BusinessNPCOrderDeliveryBusy[orderId] = nil
end

function PugNPCOrdersCompleteDeliveryExit(orderId)
    local delivery = BusinessNPCOrderDeliveries[orderId]
    if type(delivery) ~= "table" then return end

    delivery.cleaningUp = true
    if delivery.blip and DoesBlipExist(delivery.blip) then
        SetBlipRoute(delivery.blip, false)
        RemoveBlip(delivery.blip)
        delivery.blip = nil
    end
    if delivery.entityTarget and delivery.ped then
        PugRemoveTargetEntity(delivery.ped, delivery.targetNames)
        delivery.entityTarget = nil
    end
    if delivery.zone then
        PugRemoveTargetZone(delivery.zone)
        delivery.zone = nil
    end

    local customer = delivery.ped
    if customer and DoesEntityExist(customer) then
        SetBlockingOfNonTemporaryEvents(customer, true)
        SetEntityInvincible(customer, true)
        SetPedCanRagdoll(customer, false)
        FreezeEntityPosition(customer, false)
        ClearPedTasksImmediately(customer)

        local turnHeading = (GetEntityHeading(customer) + 180.0) % 360.0
        TaskAchieveHeading(customer, turnHeading, 900)
        Wait(850)

        local dict = "anim@mp_player_intmenu@key_fob@"
        if PugOrdersLoadAnimDict(dict, 2000) then
            TaskPlayAnim(customer, dict, "fob_click", 8.0, -8.0, 1200, 48, 0.0, false, false, false)
            Wait(1150)
            StopAnimTask(customer, dict, "fob_click", 1.0)
            RemoveAnimDict(dict)
        else
            Wait(500)
        end

        PugTargets_DeleteEntity(customer)
    end

    BusinessNPCOrderDeliveries[orderId] = nil
    BusinessNPCOrderDeliveryBusy[orderId] = nil
end

function PugNPCOrdersCreateDeliveryBlip(order, coords)
    local blipConfig = Config.NPCOrders and Config.NPCOrders.DeliveryBlip or {}
    if blipConfig.Enabled == false then return nil end
    if not coords then return nil end

    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, tonumber(blipConfig.Sprite) or 280)
    SetBlipDisplay(blip, 2)
    SetBlipScale(blip, tonumber(blipConfig.Scale) or 0.85)
    SetBlipColour(blip, tonumber(blipConfig.Color) or 5)
    SetBlipAsShortRange(blip, false)

    local customerName = tostring(order and order.customerName or "")
    local label = tostring(blipConfig.Label or "NPC Delivery")
    if customerName ~= "" then
        label = ("%s: %s"):format(label, customerName)
    end

    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(label)
    EndTextCommandSetBlipName(blip)

    if blipConfig.Route ~= false then
        SetBlipRoute(blip, true)
        SetBlipRouteColour(blip, tonumber(blipConfig.Color) or 5)
    end

    if blipConfig.SetWaypoint ~= false then
        SetNewWaypoint(coords.x, coords.y)
    end

    return blip
end

function PugNPCOrdersPlayHandoff(orderId)
    local delivery = BusinessNPCOrderDeliveries[orderId]
    local customer = type(delivery) == "table" and delivery.ped or nil
    local playerPed = PlayerPedId()

    if customer and DoesEntityExist(customer) then
        TaskTurnPedToFaceEntity(playerPed, customer, 650)
        TaskTurnPedToFaceEntity(customer, playerPed, 650)
        Wait(500)
        ClearPedTasksImmediately(customer)
    end

    local function createLocalProp(modelNames)
        for _, modelName in ipairs(modelNames) do
            local hash = GetHashKey(modelName)
            if IsModelInCdimage(hash) and IsModelValid(hash) then
                LoadModel(hash)
                local obj = CreateObject(hash, 0.0, 0.0, 0.0, false, false, false)
                SetModelAsNoLongerNeeded(hash)
                if obj and obj ~= 0 then
                    SetEntityAsMissionEntity(obj, true, true)
                    return obj
                end
            end
        end
        return nil
    end

    local orderProp = createLocalProp({
        (Config.NPCOrders and Config.NPCOrders.DeliveryOrderProp) or "prop_food_bs_bag_01",
        "prop_paper_bag_01",
        "prop_cs_cardbox_01",
    })
    local payProp = createLocalProp({
        (Config.NPCOrders and Config.NPCOrders.DeliveryPayProp) or "hei_prop_heist_cash_pile",
        "prop_anim_cash_pile_01",
        "prop_cash_pile_01",
    })

    if orderProp then
        AttachEntityToEntity(orderProp, playerPed, GetPedBoneIndex(playerPed, 57005), 0.13, 0.02, 0.0, -90.0, 0.0, 0.0, true, true, false, true, 0, true)
    end
    if payProp and customer and DoesEntityExist(customer) then
        AttachEntityToEntity(payProp, customer, GetPedBoneIndex(customer, 57005), 0.13, 0.02, 0.0, -90.0, 0.0, 0.0, true, true, false, true, 0, true)
    end

    if customer and DoesEntityExist(customer) then
        SetPedTalk(customer)
        PlayAmbientSpeech1(customer, 'GENERIC_HI', 'SPEECH_PARAMS_STANDARD')
    end

    local dict = "mp_common"
    PugOrdersLoadAnimDict(dict, 2000)
    if HasAnimDictLoaded(dict) then
        TaskPlayAnim(playerPed, dict, "givetake2_a", 8.0, -8.0, -1, 0, 0.0, false, false, false)
        if customer and DoesEntityExist(customer) then
            TaskPlayAnim(customer, dict, "givetake2_a", 8.0, -8.0, -1, 0, 0.0, false, false, false)
        end
        Wait(1000)

        if payProp then
            AttachEntityToEntity(payProp, playerPed, GetPedBoneIndex(playerPed, 57005), 0.13, 0.02, 0.0, -90.0, 0.0, 0.0, true, true, false, true, 0, true)
        end
        if orderProp and customer and DoesEntityExist(customer) then
            AttachEntityToEntity(orderProp, customer, GetPedBoneIndex(customer, 57005), 0.13, 0.02, 0.0, -90.0, 0.0, 0.0, true, true, false, true, 0, true)
        end

        Wait(2300)
        StopAnimTask(playerPed, dict, "givetake2_a", 1.0)
        if customer and DoesEntityExist(customer) then
            StopAnimTask(customer, dict, "givetake2_a", 1.0)
            FreezeEntityPosition(customer, true)
            PlayAmbientSpeech1(customer, 'GENERIC_THANKS', 'SPEECH_PARAMS_STANDARD')
        end
        RemoveAnimDict(dict)
    else
        Wait(600)
    end

    if orderProp and DoesEntityExist(orderProp) then DeleteEntity(orderProp) end
    if payProp and DoesEntityExist(payProp) then DeleteEntity(payProp) end
end

function PugOrdersLoadAnimDict(dict, timeoutMs)
    RequestAnimDict(dict)
    local timeout = GetGameTimer() + (timeoutMs or 2000)
    while not HasAnimDictLoaded(dict) and GetGameTimer() < timeout do
        Wait(0)
    end
    return HasAnimDictLoaded(dict)
end

function PugOrdersFaceAndPickup(orderId)
    local pickup = BusinessOrderPickups[orderId]
    local ped = PlayerPedId()
    if type(pickup) == "table" and pickup.prop and DoesEntityExist(pickup.prop) then
        local coords = GetEntityCoords(pickup.prop)
        TaskTurnPedToFaceCoord(ped, coords.x, coords.y, coords.z, 600)
        Wait(450)
    end

    local dict = "pickup_object"
    if PugOrdersLoadAnimDict(dict, 2000) then
        TaskPlayAnim(ped, dict, "pickup_low", 8.0, -8.0, 900, 48, 0.0, false, false, false)
        Wait(850)
        StopAnimTask(ped, dict, "pickup_low", 1.0)
        RemoveAnimDict(dict)
    end
end

AddEventHandler("onResourceStop", function(res)
    if res ~= GetCurrentResourceName() then return end

    if ActiveBurgerAssembly then
        PugBurgerAssemblyStop(false)
    end

    if ActiveFoodSortAssembly then
        PugFoodSortAssemblyStop(false)
    elseif PugFoodSortAssemblyCamera then
        PugFoodSortAssemblyStopCamera(nil)
    end

    local targets = {
        RegisterTargets,
        TrashCanTargets,
        TrayTargets,
        StorageTargets,
        SeatsTargets,
        DutyTargets,
        BossMenuTargets,
        LockerTargets,
        CookStationTargets,
        AnimationTargets,
        SupplyTargets,
        ItemsTargets,
        GarageTargets,
        ClothingTargets,
        BuyBusinessTargets,
        StockingTargets,
        OrderTargets,
        CustomerOrderTargets,
        NPCOrderTargets,
        ElevatorTargets,
        ApplicationTargets,
        MenuimageTargets,
        AdvertiseBoardTargets,
    }

    for _, targetTable in ipairs(targets) do
        for name, entry in pairs(targetTable) do
            PugRemoveTargetZone(type(entry) == "table" and (entry.id or name) or name)
            targetTable[name] = nil
        end
    end

    for k, v in pairs(PropPlacements) do
        if type(v) == "table" then
            PugTargets_DeleteEntity(v.Spawned)
        end
        PropPlacements[k] = nil
    end

    for k, v in pairs(PedPlacements) do
        if type(v) == "table" then
            PugTargets_DeleteEntity(v.ped)
        end
        PedPlacements[k] = nil
    end

    for orderId in pairs(BusinessOrderPickups) do
        PugOrdersCleanupPickup(orderId)
    end

    for orderId in pairs(BusinessNPCOrderDeliveries) do
        PugNPCOrdersCleanupDelivery(orderId)
    end

    for key, _ in pairs(CookStationPresetProps) do
        PugCookStation_DeletePresetProps(key)
    end

    for job, blip in pairs(BusinesBlips) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
        BusinesBlips[job] = nil
        PugTargets_Yield(5)
    end

    for key, duiData in pairs(AdvertiseBoardDuis) do
        if type(duiData) == "table" and duiData.dui then
            DestroyDui(duiData.dui)
        end
        AdvertiseBoardDuis[key] = nil
        PugTargets_Yield(1)
    end

    for key in pairs(AdvertiseBoardBoards) do
        AdvertiseBoardBoards[key] = nil
    end
end)

local function PugTargets_ShowInput(data)
    if tostring(Config.Input or ""):lower() == "ox_lib" and lib and lib.inputDialog then
        local oxInputs = {}
        local keyOrder = {}

        for _, input in ipairs(data.inputs or {}) do
            local key = input.name or ("input_" .. tostring(#keyOrder + 1))
            keyOrder[#keyOrder + 1] = key

            local inputType = tostring(input.type or "text"):lower()
            if inputType == "text" then
                inputType = "input"
            end

            local row = {
                label = input.text or input.label or key,
                type = inputType,
                required = input.isRequired == true or input.required == true,
                default = input.default,
                description = input.description,
                placeholder = input.placeholder,
                min = input.min,
                max = input.max,
            }

            if inputType == "select" then
                row.options = {}
                for _, option in ipairs(input.options or {}) do
                    row.options[#row.options + 1] = {
                        value = option.value,
                        label = option.text or option.label or tostring(option.value or "")
                    }
                end
            elseif inputType ~= "number" and inputType ~= "checkbox" and inputType ~= "textarea" and inputType ~= "input" then
                row.type = "input"
            end

            oxInputs[#oxInputs + 1] = row
        end

        local result = lib.inputDialog(data.header or "Input", oxInputs)
        if not result then
            return nil
        end

        local mapped = {}
        for index, key in ipairs(keyOrder) do
            mapped[key] = result[index]
        end
        return mapped
    end

    if Config.Input and exports and exports[Config.Input] and exports[Config.Input].ShowInput then
        local ok, result = pcall(function()
            return exports[Config.Input]:ShowInput(data)
        end)
        if ok then return result end
    end
    return nil
end

local function CreateBlip(name, blip, color, coords, Scale, ThisJob)
    local x = coords.x
	local y = coords.y
	local z = coords.z
	if DoesBlipExist(BusinesBlips[ThisJob]) then RemoveBlip(BusinesBlips[ThisJob]) BusinesBlips[ThisJob] = nil PugTargets_Yield(1) end
    BusinesBlips[ThisJob] = AddBlipForCoord(x, y, z)
    SetBlipSprite(BusinesBlips[ThisJob], tonumber(blip))
    SetBlipDisplay(BusinesBlips[ThisJob], 2)
    SetBlipScale(BusinesBlips[ThisJob], tonumber(Scale))
    SetBlipColour(BusinesBlips[ThisJob], tonumber(color))
    SetBlipAsShortRange(BusinesBlips[ThisJob], Config.ShowBlipsOnMiniMapOnlyShortRange)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(name)
    EndTextCommandSetBlipName(BusinesBlips[ThisJob])
end
local function IsPlayerJob(jobName)
	jobName = tostring(jobName or ""):lower()
	if jobName == "" then return true end

	local playerJob = ""
	local gang = ""

	local ok, player = pcall(function()
		return Config.FrameworkFunctions.GetPlayer(true, false, true)
	end)
	if ok and player and player.PlayerData and player.PlayerData.job and player.PlayerData.job.name then
		playerJob = tostring(player.PlayerData.job.name or ""):lower()
	elseif ok and player and player.job and player.job.name then
		playerJob = tostring(player.job.name or ""):lower()
	end

	if Framework == "QBCore" and FWork and FWork.Functions then
		local pdata = FWork.Functions.GetPlayerData()
		if pdata and pdata.job and pdata.job.name then
			playerJob = tostring(pdata.job.name or playerJob):lower()
		end
		if pdata and pdata.gang and pdata.gang.name then
			gang = tostring(pdata.gang.name or ""):lower()
		end
	elseif Framework == "ESX" and FWork and FWork.GetPlayerData then
		local pdata = FWork.GetPlayerData()
		if pdata and pdata.job and pdata.job.name then
			playerJob = tostring(pdata.job.name or playerJob):lower()
		end
	end

	return playerJob == jobName or gang == jobName
end

local function IsPlayerBusinessBoss(jobName)
	jobName = tostring(jobName or ""):lower()
	if jobName == "" then return false end

	if type(PugBossMenu_IsBoss) == "function" then
		local isGang = false
		if Framework == "QBCore" and FWork and FWork.Shared and FWork.Shared.Gangs and FWork.Shared.Gangs[jobName] then
			isGang = true
		end
		if PugBossMenu_IsBoss(jobName, isGang) then return true end
		if not isGang and Framework == "QBCore" and PugBossMenu_IsBoss(jobName, true) then return true end
	end

	if Framework == "QBCore" and FWork and FWork.Functions then
		local pdata = FWork.Functions.GetPlayerData()
		if pdata and pdata.job and tostring(pdata.job.name or ""):lower() == jobName then
			return pdata.job.isboss == true or (pdata.job.grade and pdata.job.grade.isboss == true)
		end
		if pdata and pdata.gang and tostring(pdata.gang.name or ""):lower() == jobName then
			return pdata.gang.isboss == true or (pdata.gang.grade and pdata.gang.grade.isboss == true)
		end
	elseif Framework == "ESX" and FWork and FWork.GetPlayerData then
		local pdata = FWork.GetPlayerData()
		if pdata and pdata.job and tostring(pdata.job.name or ""):lower() == jobName then
			if pdata.job.grade_name ~= nil then
				return tostring(pdata.job.grade_name):lower() == tostring(Config.BuiltInBossMenu and Config.BuiltInBossMenu.ESXBossGradeName or "boss"):lower()
			end
			return tonumber(pdata.job.grade or 0) >= tonumber(Config.BuiltInBossMenu and Config.BuiltInBossMenu.ESXMinBossGrade or 0)
		end
	end

	return false
end
function PlayAnimation(AnimDict, AnimAction, Entity, AnimationKey)
	local function PlayConsumerAnimation(SelectedAnimation)
		DestroyAllProps()
		local targetEntity = Entity or PlayerPedId()
		local MovementType = 51
		local AnimationDuration = -1
		local Options = SelectedAnimation.AnimationOptions

		if Options then
			if tonumber(Options.onFootFlag) then
				MovementType = tonumber(Options.onFootFlag)
			elseif Options.EmoteMoving == false then
				MovementType = 1
			elseif Options.EmoteMoving == true then
				MovementType = 51
			end

			if Options.EmoteDuration then
				AnimationDuration = Options.EmoteDuration
			end

			if Options.Prop then
				local PropName = Options.Prop
				local PropBone = Options.PropBone
				local PropPl1, PropPl2, PropPl3, PropPl4, PropPl5, PropPl6 = table.unpack(Options.PropPlacement)
				local AttachWait = tonumber(Options.AttachWait or Options.PropAttachWait) or 0
				if AttachWait > 0 then
					Wait(AttachWait)
				end

				AddPropToPlayer(PropName, PropBone, PropPl1, PropPl2, PropPl3, PropPl4, PropPl5, PropPl6, targetEntity)
				if Options.SecondProp then
					local SecondPropPl1, SecondPropPl2, SecondPropPl3, SecondPropPl4, SecondPropPl5, SecondPropPl6 = table.unpack(Options.SecondPropPlacement)
					AddPropToPlayer(Options.SecondProp, Options.SecondPropBone, SecondPropPl1, SecondPropPl2, SecondPropPl3, SecondPropPl4, SecondPropPl5, SecondPropPl6, targetEntity)
				end
			end
		end

		TaskPlayAnim(targetEntity, SelectedAnimation.AnimDict, SelectedAnimation.AnimAction, 2.0, 2.0, AnimationDuration, MovementType, 1.0, 0, 0, 0)
	end

	local RequestedKey = tostring(AnimationKey or "")
	if RequestedKey ~= "" and Config.ItemconsumerAnimation and Config.ItemconsumerAnimation[RequestedKey] then
		local RequestedAnimation = Config.ItemconsumerAnimation[RequestedKey]
		if RequestedAnimation.AnimDict == AnimDict and RequestedAnimation.AnimAction == AnimAction then
			PlayConsumerAnimation(RequestedAnimation)
			return
		end
	end

	local Found
	for k, v in pairs(Config.Animations) do
		if Config.Animations[k].AnimDict == AnimDict and Config.Animations[k].AnimAction == AnimAction then
			TriggerEvent("Pug:client:DoBusinessAnimation", k, Entity or PlayerPedId())
			Found = true
			break
		end
	end
	if not Found then
		local SelectedKey = nil
		for k, v in pairs(Config.ItemconsumerAnimation) do
			if Config.ItemconsumerAnimation[k].AnimDict == AnimDict and Config.ItemconsumerAnimation[k].AnimAction == AnimAction then
				SelectedKey = k
				break
			end
		end

		if SelectedKey then
			PlayConsumerAnimation(Config.ItemconsumerAnimation[SelectedKey])
		end
	end
end

local function PugTargets_PlayPlacedAnimation(info)
    if type(info) ~= "table" or type(info.Animation) ~= "table" then return end

    if not info.Animation.IsScenario then
        PlayAnimation(info.Animation.AnimDict, info.Animation.AnimAction)
    else
        ClearPedTasksImmediately(PlayerPedId())
        DestroyAllProps()
        TaskStartScenarioInPlace(PlayerPedId(), info.Animation.AnimDict, 0, false)
    end
end
------------------------------


--========================
-- Target feature builders
--========================
local function PugTargets_DecorateEntry(info, job, feature, entryIndex)
    if type(info) ~= "table" then return info end
    if info.Business == nil then info.Business = job end
    if info.Feature == nil then info.Feature = feature end
    local normalizedIndex = tonumber(entryIndex)
    if normalizedIndex ~= nil then
        info.EntryIndex = normalizedIndex
        info.FeatureEntryIndex = normalizedIndex
        info._EntryIndex = normalizedIndex
    end
    return info
end

-- Default lock-to-job behavior (kept in sync with NUI "TARGET_DEFAULT_LOCKED")
local PUG_TARGET_DEFAULT_LOCKED = {
    advertiseboard = true,
    registers = true,
    application = true,
    blip = true,
    bossmenu = true,
    cookstations = true,
    duty = true,
    garage = true,
    items = true,
    locker = true,
    orders = true,
    npcorders = true,
    storage = true,
    supplies = true,
}

local function PugTargets_DefaultLocked(featureKey)
    featureKey = tostring(featureKey or ""):lower()
    return PUG_TARGET_DEFAULT_LOCKED[featureKey] == true
end

local function PugCookStation_DeletePresetProps(key)
    if key == nil then return end
    local props = CookStationPresetProps[key]
    if type(props) == "table" then
        for _, ent in ipairs(props) do
            if ent and ent ~= 0 and DoesEntityExist(ent) then
                TriggerEvent("FullyDeleteBusinessEntity", ent, true)
                PugTargets_Yield(1)
            end
        end
    end
    CookStationPresetProps[key] = nil
end

local function PugCookStation_ClearPresetPropsByJob(job)
    local jobKey = tostring(job or ""):lower()
    if jobKey == "" then return end
    for key, props in pairs(CookStationPresetProps) do
        if string.find(tostring(key):lower(), jobKey, 1, true) ~= nil then
            PugCookStation_DeletePresetProps(key)
        elseif type(props) == "table" and tostring(props.job or ""):lower() == jobKey then
            PugCookStation_DeletePresetProps(key)
        end
    end
end

local function PugCookStation_GetPresetByKey(key)
    key = tostring(key or "none"):lower()
    local presets = type(PugFoodAssemblyPropPresets) == "function" and PugFoodAssemblyPropPresets() or nil
    if type(presets) ~= "table" then return nil end
    for index, preset in ipairs(presets) do
        local presetKey = tostring((type(preset) == "table" and (preset.key or preset.name or preset.id)) or index):lower()
        if presetKey == key then return preset end
    end
    return nil
end

local function PugCookStation_RotateOffset(offset, heading)
    offset = offset or {}
    local x = tonumber(offset.x or offset[1]) or 0.0
    local y = tonumber(offset.y or offset[2]) or 0.0
    local z = tonumber(offset.z or offset[3]) or 0.0
    local rad = math.rad(tonumber(heading) or 0.0)
    local cosH = math.cos(rad)
    local sinH = math.sin(rad)
    return vector3((x * cosH) - (y * sinH), (x * sinH) + (y * cosH), z)
end

local function PugCookStation_SpawnPresetProps(targetName, job, info)
    PugCookStation_DeletePresetProps(targetName)
    if type(info) ~= "table" or type(info.Target) ~= "table" then return end

    local preset = PugCookStation_GetPresetByKey(info.CookStationPreset)
    local presetProps = type(preset) == "table" and (preset.props or preset.Props) or nil
    if type(presetProps) ~= "table" or #presetProps < 1 then return end

    local baseInfo = info.CookStationPresetCoords or info.Target
    local base = vector3(baseInfo.x + 0.0, baseInfo.y + 0.0, baseInfo.z + 0.0)
    local heading = PugBurgerAssemblyNormalizeHeading(tonumber(info.CookStationPresetHeading) or tonumber(info.Heading) or 0.0)
    local spawned = { job = job }

    for _, prop in ipairs(presetProps) do
        local modelName = prop.model or prop.Model
        local modelNames = {}

        if type(modelName) == "table" then
            for _, candidate in ipairs(modelName) do
                if type(candidate) == "string" and candidate ~= "" then
                    modelNames[#modelNames + 1] = candidate
                end
            end
        elseif type(modelName) == "string" and modelName ~= "" then
            modelNames[#modelNames + 1] = modelName
        end

        local fallback = prop.fallback or prop.Fallback or prop.fallbackModel or prop.FallbackModel
        if type(fallback) == "string" and fallback ~= "" then
            modelNames[#modelNames + 1] = fallback
        end

        for _, candidateName in ipairs(modelNames) do
            local model = GetHashKey(candidateName)
            if IsModelInCdimage(model) then
                RequestModel(model)
                local timeout = GetGameTimer() + 1500
                while not HasModelLoaded(model) and GetGameTimer() < timeout do Wait(0) end
                if HasModelLoaded(model) then
                    local offset = PugCookStation_RotateOffset(prop.offset or prop.Offset, heading)
                    local pos = base + offset
                    local ent = CreateObject(model, pos.x, pos.y, pos.z, false, false, false)
                    if ent and ent ~= 0 then
                        local rot = prop.rotation or prop.Rotation or {}
                        PugBurgerAssemblyApplyEntityRotation(
                            ent,
                            tonumber(rot.x or rot[1]) or 0.0,
                            tonumber(rot.y or rot[2]) or 0.0,
                            heading + (tonumber(rot.z or rot[3]) or 0.0)
                        )
                        PugBurgerAssemblyApplyScale(ent, prop.scale or prop.Scale)
                        SetEntityCollision(ent, false, false)
                        FreezeEntityPosition(ent, true)
                        spawned[#spawned + 1] = ent
                    end
                    SetModelAsNoLongerNeeded(model)
                    break
                else
                    print(("CookStation preset prop model failed to load: %s (hash: %d)"):format(candidateName, model))
                end
            end
        end
    end

    if #spawned > 0 then
        CookStationPresetProps[targetName] = spawned
    end
end


local function PugTargets_RegisterSphereFeature(opts)
    if type(opts) ~= "table" then return end
    local data = opts.data or {}
    local feature = opts.feature
    local store = opts.store

    if not feature or type(store) ~= "table" then return end
    local job = data.job or data["job"]
    if not job then return end

    local decoded = PugTargets_Decode(data[feature])
    if not decoded then return end

    PugTargets_ClearByJob(store, job)
    if feature == "cookstations" then
        PugCookStation_ClearPresetPropsByJob(job)
    end

    local hasMultiOptions = (type(opts.options) == "table" and #opts.options > 0)

    for key, info in pairs(decoded) do
        info = PugTargets_DecorateEntry(info, job, feature, key)
        local TargetName = tostring(job) .. tostring(key) .. tostring(feature)
        local zoneTarget = info.Target
        if feature == "seats" then
            zoneTarget = PugTargets_SeatCoords(info) or zoneTarget
        end

        local ZoneArgs = {
            Info = info,
            Name = TargetName,
            EntryIndex = PugTargets_EntryIndex(info),
        }

        local baseLabel = opts.label
        if type(baseLabel) == "function" then
            baseLabel = baseLabel(info, job, key)
        end

        local effectiveDistance = tonumber(info.TargetDistance) or opts.distance or 2.0
        if effectiveDistance <= 0 then effectiveDistance = opts.distance or 2.0 end
        local defaultRadius = tonumber(Config and Config.DefaultTargetRadius) or 0.55
        local effectiveRadius = PugTargets_NormalizeRadius(info.TargetRadius) or opts.radius or defaultRadius
        if effectiveRadius <= 0 then effectiveRadius = opts.radius or defaultRadius end

        local defaultLocked
        if opts.defaultLocked ~= nil then
            defaultLocked = opts.defaultLocked == true
        else
            defaultLocked = (opts.canInteract == true) or PugTargets_DefaultLocked(feature)
        end
        local locked = defaultLocked
        if info.TargetPublic == true then
            locked = false
        elseif info.TargetLockToJob == true then
            locked = true
        elseif info.TargetLockToJob == false then
            locked = false
        end

        local baseCanInteract
        if type(opts.canInteract) == "function" then
            baseCanInteract = function(entity)
                return opts.canInteract(entity, job, info)
            end
        elseif opts.canInteract == true then
            baseCanInteract = function()
                return true
            end
        end

        local optionDefs = opts.options
        if type(optionDefs) ~= "table" or #optionDefs == 0 then
            optionDefs = {
                {
                    event = opts.event,
                    icon = opts.icon,
                    label = baseLabel,
                }
            }
        end

        local options = {}
        for i, def in ipairs(optionDefs) do
            local optEvent = def.event or opts.event
            if optEvent ~= nil then
                local optLabel = def.label
                if optLabel == nil then
                    optLabel = baseLabel
                elseif type(optLabel) == "function" then
                    optLabel = optLabel(info, job, key)
                end

                local optIcon = def.icon or opts.icon

                -- Location overrides (TargetIcon/TargetLabel) only apply for single-option targets by default.
                if not hasMultiOptions or def.allowLocationOverrides == true then
                    if type(info.TargetIcon) == "string" and info.TargetIcon ~= "" then
                        optIcon = info.TargetIcon
                    end
                    if type(info.TargetLabel) == "string" and info.TargetLabel ~= "" then
                        optLabel = info.TargetLabel
                    end
                end
                local optLabelLower = tostring(optLabel or ""):lower()
                if feature == "orders" and (optLabelLower == "view orders" or optLabelLower == "order supplies") then
                    optLabel = baseLabel
                end

                local optionLocked = locked
                if def.locked ~= nil then
                    optionLocked = def.locked == true
                end

                local optCanInteract = def.canInteract

                local mergedCanInteract
                local optionBossOnly = info.TargetBossOnly == true
                if optionBossOnly or optionLocked or baseCanInteract ~= nil or optCanInteract ~= nil then
                    mergedCanInteract = function(entity)
                        if optionBossOnly and not IsPlayerBusinessBoss(job) then return false end
                        if optionLocked and not IsPlayerJob(job) then return false end
                        if baseCanInteract and not baseCanInteract(entity) then return false end
                        if type(optCanInteract) == "function" then
                            return optCanInteract(entity, job, info, key)
                        elseif optCanInteract ~= nil then
                            return optCanInteract == true
                        end
                        return true
                    end
                end

                local optName = def.name or (TargetName .. "_" .. tostring(def.nameSuffix or i))
                local optDistance = tonumber(def.distance) or effectiveDistance

                local option = {
                    name = optName,
                    type = "client",
                    event = optEvent,
                    args = ZoneArgs,
                    icon = optIcon,
                    label = optLabel,
                    distance = optDistance,
                }

                if mergedCanInteract then
                    option.canInteract = mergedCanInteract
                end

                options[#options + 1] = option
            end
        end

        if #options > 0 and type(zoneTarget) == "table" and zoneTarget.x and zoneTarget.y and zoneTarget.z then
            local zoneId = PugAddTargetZone(TargetName, {
                shape = "sphere",
                coords = vector3(zoneTarget.x, zoneTarget.y, zoneTarget.z),
                radius = effectiveRadius,
                debug = Config.Debug,
                distance = effectiveDistance,
                options = options
            })

            store[TargetName] = {
                job = job,
                id = zoneId
            }
            if feature == "cookstations" then
                PugCookStation_DeletePresetProps(TargetName)
            end
        end
    end
end


local function PugNormalizeSuppliesData(raw)
    if type(raw) ~= "table" then return {} end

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

    -- Legacy format: Supplies1/SuppliesAmount1/SuppliesPrice1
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

local function PugNormalizeRequiredItems(raw)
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

    -- Legacy format: required1/requiredAmount1/etc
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

---------- [CASH REGISTERS] ----------
RegisterNetEvent("Pug:client:CreateAllTargetsregisters", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "registers",
        data = Data,
        store = RegisterTargets,
        event = "Pug:Client:DoBusinessRegisteranLogic",
        icon = "fa-solid fa-print",
        label = Config.LangT["ChargeCustomer"],
    })
end)
RegisterNetEvent("Pug:Client:DoBusinessRegisteranLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
		if Config.HavePlayersWalkToTarget then
			TaskGoStraightToCoord(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 20000, 40000.0, 0.5)
			local Count = 0
			while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do Count = Count + 1 Wait(500) if Count >= 4 then return end end
			PugTargets_ApplyHeading(Info)
		else
			SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
			SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
		end
	end
	if Info.Animation ~= nil then
		PugTargets_PlayPlacedAnimation(Info)
	end
	TriggerEvent("Pug:client:UseBusinessRegisters")
	if Info.Animation ~= nil then
		PugTargets_WatchBusinessRegisterFocus(Info)
	else
		DestroyAllProps()
	end
end)
------------------------------

---------- [TRASH CANS] ----------
RegisterNetEvent("Pug:client:CreateAllTargetstrashcans", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "trashcans",
        data = Data,
        store = TrashCanTargets,
        event = "Pug:Client:DoBusinessTrashcanLogic",
        icon = "fa-solid fa-trash",
        label = Config.LangT["Trash"],
    })
end)
RegisterNetEvent("Pug:Client:DoBusinessTrashcanLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	local TargetName = Data.args.Name
	if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
		if Config.HavePlayersWalkToTarget then
			TaskGoStraightToCoord(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 20000, 40000.0, 0.5)
			local Count = 0
			while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do Count = Count + 1 Wait(500) if Count >= 4 then return end end
			PugTargets_ApplyHeading(Info)
		else
			SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
			SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
		end
	end
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			loadAnimDict(Info.Animation.AnimDict)
			PlayAnimation(Info.Animation.AnimDict, Info.Animation.AnimAction)
		else
			ClearPedTasksImmediately(PlayerPedId())
			DestroyAllProps()
			TaskStartScenarioInPlace(PlayerPedId(), Info.Animation.AnimDict, 0, false)
		end
	end
	if Config.InventoryType == "qs-inventory" then
		exports['qs-inventory']:RegisterStash(TargetName, Config.BusinessStorageSlots, Config.BusinessStorageSize) 
	elseif Config.InventoryType == "ox_inventory" then
		TriggerServerEvent("Pug:server:BusinessOxTrashCanOpen", TargetName, Config.BusinessStorageSlots, Config.BusinessStorageSize)
	elseif Config.InventoryType == "tgiann-inventory" then
		TriggerServerEvent("Pug:Server:OpenStash", TargetName, Config.BusinessStorageSize, Config.BusinessStorageSlots)
	else
		-- if Config.UsingNewQBCore then
			TriggerServerEvent("Pug:Server:OpenStash", TargetName, Config.BusinessStorageSize, Config.BusinessStorageSlots)
		-- else
			TriggerServerEvent("inventory:server:OpenInventory", "stash", TargetName, {
				maxweight = Config.BusinessStorageSize,
				slots = Config.BusinessStorageSlots,
			})
			TriggerEvent("inventory:client:SetCurrentStash", TargetName)
		-- end
	end
	Wait(2000)
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			StopAnimTask(PlayerPedId(), Info.Animation.AnimDict, Info.Animation.AnimAction, 1.0)
		else
			ClearPedTasksImmediately(PlayerPedId())
		end
	end
	DestroyAllProps()
end)
------------------------------

---------- [TRAYS] ----------
RegisterNetEvent("Pug:client:CreateAllTargetstrays", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "trays",
        data = Data,
        store = TrayTargets,
        event = "Pug:Client:DoBusinessTrayLogic",
        icon = "fa-solid fa-box",
        label = Config.LangT["Counter"],
    })
end)
RegisterNetEvent("Pug:Client:DoBusinessTrayLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local TargetName = Data.args.Name
	if Config.InventoryType == "qs-inventory" then
		exports['qs-inventory']:RegisterStash(TargetName, Config.CounterTopTreySlots, Config.CounterTopTreySize) 
	elseif Config.InventoryType == "ox_inventory" then
		TriggerServerEvent("Pug:server:BusinessOxStashOpen", TargetName, Config.CounterTopTreySlots, Config.CounterTopTreySize)
		exports.ox_inventory:openInventory('stash', TargetName)
	elseif Config.InventoryType == "tgiann-inventory" then
		TriggerServerEvent("Pug:Server:OpenStash", TargetName, Config.CounterTopTreySize, Config.CounterTopTreySlots)
	else
		-- if Config.UsingNewQBCore then
			TriggerServerEvent("Pug:Server:OpenStash", TargetName, Config.CounterTopTreySize, Config.CounterTopTreySlots)
		-- else
			TriggerServerEvent("inventory:server:OpenInventory", "stash", TargetName, {
				maxweight = Config.CounterTopTreySize,
				slots = Config.CounterTopTreySlots,
			})
			TriggerEvent("inventory:client:SetCurrentStash", TargetName)
		-- end
	end
end)
------------------------------

---------- [STORAGE] ----------
RegisterNetEvent("Pug:client:CreateAllTargetsstorage", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "storage",
        data = Data,
        store = StorageTargets,
        event = "Pug:Client:DoBusinessStorageLogic",
        icon = "fa-solid fa-box",
        label = Config.LangT["Storage"],
    })
end)
RegisterNetEvent("Pug:Client:DoBusinessStorageLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local TargetName = Data.args.Name
	if Config.InventoryType == "qs-inventory" then
		exports['qs-inventory']:RegisterStash(TargetName, Config.BusinessStorageSlots, Config.BusinessStorageSize) 
	elseif Config.InventoryType == "ox_inventory" then
		TriggerServerEvent("Pug:server:BusinessOxStashOpen", TargetName, Config.BusinessStorageSlots, Config.BusinessStorageSize)
		exports.ox_inventory:openInventory('stash', TargetName)
	elseif Config.InventoryType == "tgiann-inventory" then
		TriggerServerEvent("Pug:Server:OpenStash", TargetName, Config.BusinessStorageSize, Config.BusinessStorageSlots)
	else
		-- if Config.UsingNewQBCore then
			TriggerServerEvent("Pug:Server:OpenStash", TargetName, Config.BusinessStorageSize, Config.BusinessStorageSlots)
		-- else
			TriggerServerEvent("inventory:server:OpenInventory", "stash", TargetName, {
				maxweight = Config.BusinessStorageSize,
				slots = Config.BusinessStorageSlots,
			})
			TriggerEvent("inventory:client:SetCurrentStash", TargetName)
		-- end
	end
end)
------------------------------

---------- [SEATS] ----------
RegisterNetEvent("Pug:client:CreateAllTargetsseats", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "seats",
        data = Data,
        store = SeatsTargets,
        event = "Pug:Client:DoBusinessSeatsLogic",
        icon = "fa-solid fa-chair",
        label = Config.LangT["Sit"],
        distance = 1.5,
    })
end)

RegisterNetEvent("Pug:Client:DoBusinessSeatsLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	local seatId = Data.args.Name
	if not Info or not seatId then return end
	if PugSeatState then
		BusinessNotify(Config.LangT["AlreadySitting"] or "You are already sitting.", 'error')
		return
	end
	local ped = PlayerPedId()
	local returnCoords = GetEntityCoords(ped)
	local returnHeading = GetEntityHeading(ped)
	local seatCoords = PugTargets_SeatCoords(Info)
	if type(seatCoords) ~= "table" or not seatCoords.x or not seatCoords.y or not seatCoords.z then return end

	Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:BusinessSeats:TryClaim", function(ok)
		if not ok then
			BusinessNotify(Config.LangT["SeatOccupied"] or "Someone is already sitting here", 'error')
			return
		end

		PugSeatState = {
			seatId = seatId,
			returnCoords = returnCoords,
			returnHeading = returnHeading,
			seatCoords = vector3(seatCoords.x, seatCoords.y, seatCoords.z),
			seatHeading = tonumber(Info.Heading) or 0.0,
			teleportToAnim = Info.TeleportToAnim ~= false,
			scenarioIndex = 1,
		}

		-- Preserve original seat placement logic
		if Info.TeleportToAnim ~= false then
			PugTargets_ApplyHeading(Info)
		end
		PugSeat_PlayScenario(1)
		TriggerEvent("Pug:client:ClearPedTaskLoopCheck")
		PugSeat_StartMonitor(seatId)
	end, seatId)
end)
------------------------------

---------- [DUTY] ----------
RegisterNetEvent("Pug:client:CreateAllTargetsduty", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "duty",
        data = Data,
        store = DutyTargets,
        event = "Pug:Client:DoBusinessDutyLogic",
        icon = "fa-solid fa-clipboard",
        label = Config.LangT["ToggleDuty"],
    })
end)
RegisterNetEvent("Pug:Client:DoBusinessDutyLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
		if Config.HavePlayersWalkToTarget then
			TaskGoStraightToCoord(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 20000, 40000.0, 0.5)
			local Count = 0
			while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do Count = Count + 1 Wait(500) if Count >= 4 then return end end
			PugTargets_ApplyHeading(Info)
		else
			SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
			SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
		end
	end
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			loadAnimDict(Info.Animation.AnimDict)
			PlayAnimation(Info.Animation.AnimDict, Info.Animation.AnimAction)
		else
			ClearPedTasksImmediately(PlayerPedId())
			DestroyAllProps()
			TaskStartScenarioInPlace(PlayerPedId(), Info.Animation.AnimDict, 0, false)
		end
	end
	if Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData.job.onduty then
        ExecuteCommand('me '..Config.LangT["SignsOffDuty"], "success")
    else
        ExecuteCommand('me '..Config.LangT["SignsOnDuty"], "success")
    end
    FreezeEntityPosition(PlayerPedId(), true)
    Wait(2200)
    FreezeEntityPosition(PlayerPedId(), false)
    TriggerServerEvent("QBCore:ToggleDuty")
	ReloadSkin()
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			StopAnimTask(PlayerPedId(), Info.Animation.AnimDict, Info.Animation.AnimAction, 1.0)
		else
			ClearPedTasksImmediately(PlayerPedId())
		end
	end
	DestroyAllProps()
end)
------------------------------

---------- [BOSS MENU] ----------
RegisterNetEvent("Pug:client:CreateAllTargetsbossmenu", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "bossmenu",
        data = Data,
        store = BossMenuTargets,
        event = "Pug:Client:DoBusinessBossMenuLogic",
        icon = "fa-solid fa-clipboard",
        label = Config.LangT["BossMenu"],
canInteract = function(entity, job, info)
    if type(PugBossMenu_IsBoss) ~= "function" then
        return true
    end
    local isGang = false
    if Framework == "QBCore" and FWork and FWork.Shared and FWork.Shared.Gangs and FWork.Shared.Gangs[job] then
        isGang = true
    end
    return PugBossMenu_IsBoss(job, isGang)
end,
    })
end)
RegisterNetEvent("Pug:Client:DoBusinessBossMenuLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
		if Config.HavePlayersWalkToTarget then
			TaskGoStraightToCoord(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 20000, 40000.0, 0.5)
			local Count = 0
			while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do Count = Count + 1 Wait(500) if Count >= 4 then return end end
			PugTargets_ApplyHeading(Info)
		else
			SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
			SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
		end
	end
	if Info.Animation ~= nil then
		PugTargets_PlayPlacedAnimation(Info)
	end
	TriggerEvent("Pug:Client:OpenBuiltInBossMenu", Info.Business)
	if Info.Animation ~= nil then
		PugTargets_WatchBossMenuFocus(Info)
	end
end)
------------------------------

---------- [LOCKERS] ----------
RegisterNetEvent("Pug:client:CreateAllTargetslocker", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "locker",
        data = Data,
        store = LockerTargets,
        event = "Pug:Client:DoBusinessLockerLogic",
        icon = "fa-solid fa-clipboard",
        label = function(_, job)
            return job == "apartment" and "Storage" or Config.LangT["OpenLocker"]
        end,
    })
end)
RegisterNetEvent("Pug:Client:DoBusinessLockerLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	local TargetName = Data.args.Name
	if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
	if Config.HavePlayersWalkToTarget then
		TaskGoStraightToCoord(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 20000, 40000.0, 0.5)
		local Count = 0
		while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do Count = Count + 1 Wait(500) if Count >= 4 then return end end
		PugTargets_ApplyHeading(Info)
	else
		SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
		SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
	end
	end
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			loadAnimDict(Info.Animation.AnimDict)
			PlayAnimation(Info.Animation.AnimDict, Info.Animation.AnimAction)
		else
			ClearPedTasksImmediately(PlayerPedId())
			DestroyAllProps()
			TaskStartScenarioInPlace(PlayerPedId(), Info.Animation.AnimDict, 0, false)
		end
	end
	local CitizenId = Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData.charinfo.citizenid
	if Config.InventoryType == "qs-inventory" then
		exports['qs-inventory']:RegisterStash(TargetName..CitizenId, Config.BusinessLockerSlots, Config.BusinessLockerSize)
	elseif Config.InventoryType == "ox_inventory" then
		local StorageName = Info.Business == "apartment" and "Storage"..tostring(CitizenId) or tostring(TargetName..CitizenId)
		TriggerServerEvent("Pug:server:BusinessOxStashOpen", StorageName, Config.BusinessLockerSlots, Config.BusinessLockerSize)
		exports.ox_inventory:openInventory('stash', StorageName)
	elseif Config.InventoryType == "tgiann-inventory" then
		TriggerServerEvent("Pug:Server:OpenStash", TargetName..CitizenId, Config.BusinessLockerSize, Config.BusinessLockerSlots)
	else
		-- if Config.UsingNewQBCore then
			TriggerServerEvent("Pug:Server:OpenStash", TargetName, Config.BusinessLockerSize, Config.BusinessLockerSlots)
		-- else
			TriggerServerEvent("inventory:server:OpenInventory", "stash", TargetName..CitizenId, {
				maxweight = Config.BusinessLockerSize,
				slots = Config.BusinessLockerSlots,
			})
			TriggerEvent("inventory:client:SetCurrentStash", TargetName..CitizenId)
		-- end
	end
	Wait(3000)
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			StopAnimTask(PlayerPedId(), Info.Animation.AnimDict, Info.Animation.AnimAction, 1.0)
		else
			ClearPedTasksImmediately(PlayerPedId())
		end
	end
	DestroyAllProps()
end)
------------------------------

---------- [SUPPLIES] ----------
RegisterNetEvent("Pug:client:CreateAllTargetssupplies", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "supplies",
        data = Data,
        store = SupplyTargets,
        event = "Pug:Client:DoBusinessSuppliesLogic",
        icon = "fa-solid fa-burger",
        label = Config.LangT["GrabSupplies"],
    })
end)

local function OpenShop(items, Name)
	WaitForToken(5000)
	if Config.InventoryType == "ox_inventory" then
		SendProtected("Pug:server:BusinessOxShopOpen", items)
		exports.ox_inventory:openInventory("shop", {type = Name})
	elseif Config.InventoryType == "qs-inventory" then
		TriggerServerEvent("inventory:server:OpenInventory", "shop", "Itemshop_" .. Name, items)
	else
		-- if Config.UsingNewQBCore then
			SendProtected("Pug:Server:OpenShop", Name, items)
		-- else
			TriggerServerEvent("inventory:server:OpenInventory", "shop", Name, items)
		-- end
	end
end
RegisterNetEvent("Pug:Client:DoBusinessSuppliesLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local items = {}
	local Info = Data.args.Info
	if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
	if Config.HavePlayersWalkToTarget then
		TaskGoStraightToCoord(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 20000, 40000.0, 0.5)
		local Count = 0
		while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do Count = Count + 1 Wait(500) if Count >= 4 then return end end
		PugTargets_ApplyHeading(Info)
	else
		SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
		SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
	end
	end
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			loadAnimDict(Info.Animation.AnimDict)
			PlayAnimation(Info.Animation.AnimDict, Info.Animation.AnimAction)
		else
			ClearPedTasksImmediately(PlayerPedId())
			DestroyAllProps()
			TaskStartScenarioInPlace(PlayerPedId(), Info.Animation.AnimDict, 0, false)
		end
	end
    local supplies = PugNormalizeSuppliesData(Info.SuppliesData or {})
    local items = {}
    local FinalSLot = 0

    for idx, entry in ipairs(supplies) do
        items[idx] = {
            name = entry.item,
            price = tonumber(entry.price) or 1,
            amount = tonumber(entry.amount) or 1,
            info = {},
            type = "item",
            slot = idx
        }
        FinalSLot = idx
    end
	local FinalItemsShopOpening = {
		label = Data.args.Name,
		slots = FinalSLot,
		items = items
	}
	OpenShop(FinalItemsShopOpening, Data.args.Name)
	Wait(3000)
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			StopAnimTask(PlayerPedId(), Info.Animation.AnimDict, Info.Animation.AnimAction, 1.0)
		else
			ClearPedTasksImmediately(PlayerPedId())
		end
	end
	DestroyAllProps()
end)
------------------------------

---------- [ORDERS] ----------
local function PugOrdersVec3(raw)
    if type(raw) == "vector3" then
        return vector3(raw.x + 0.0, raw.y + 0.0, raw.z + 0.0)
    end
    if type(raw) == "table" and raw.x and raw.y and raw.z then
        return vector3((tonumber(raw.x) or 0.0) + 0.0, (tonumber(raw.y) or 0.0) + 0.0, (tonumber(raw.z) or 0.0) + 0.0)
    end
    return nil
end

local function PugOrdersBuildUiItems(raw)
    local sourceItems = PugNormalizeSuppliesData(raw or {})
    local uiItems = {}

    for _, entry in ipairs(sourceItems) do
        local itemName = tostring(entry.item or "")
        if itemName ~= "" then
            local label = itemName
            local image = nil

            if type(GetItemsInformation) == "function" then
                local ok, rawImage, itemLabel = pcall(GetItemsInformation, itemName, true)
                if ok then
                    if type(itemLabel) == "string" and itemLabel ~= "" then
                        label = itemLabel
                    end
                    if type(PugResolveItemImageSrc) == "function" then
                        image = PugResolveItemImageSrc(rawImage)
                    end
                end
            end

            uiItems[#uiItems + 1] = {
                item = itemName,
                label = label,
                amount = 1,
                price = math.max(0, math.floor(tonumber(entry.price) or 0)),
                image = image,
            }
        end
    end

    return uiItems
end

local function PugOrdersCloseUi()
    SetNuiFocus(false, false)
    if SetNuiFocusKeepInput then SetNuiFocusKeepInput(false) end
    SendNUIMessage({ type = "businessOrders", action = "close" })

    if ActiveBusinessOrdersInfo then
        PugTargets_StopFeatureAnimation(ActiveBusinessOrdersInfo)
        ActiveBusinessOrdersInfo = nil
    else
        DestroyAllProps()
    end
end

function PugOrdersGetTabletAppearance(businessJob)
    local appearance = { theme = "creator" }
    if not Config.FrameworkFunctions or type(Config.FrameworkFunctions.TriggerCallback) ~= "function" then
        return appearance
    end

    local done = false
    Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:BusinessOrders:GetAppearance", function(response)
        if type(response) == "table" and response.theme then
            appearance.theme = response.theme
        end
        done = true
    end, { business = businessJob })

    local timeout = GetGameTimer() + 1500
    while not done and GetGameTimer() < timeout do
        Wait(25)
    end

    return appearance
end

RegisterNetEvent("Pug:client:CreateAllTargetsorders", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "orders",
        data = Data,
        store = OrderTargets,
        event = "Pug:Client:DoBusinessOrdersLogic",
        icon = "fa-solid fa-cart-shopping",
        label = (Config.LangT and Config.LangT["ViewOrders"]) or "Supply Orders",
    })
end)

RegisterNetEvent("Pug:Client:DoBusinessOrdersLogic", function(Data)
    local args = type(Data) == "table" and (Data.args or Data) or {}
    local Info = args.Info
    if type(Info) ~= "table" then return end

    local orderItems = PugOrdersBuildUiItems(Info.OrderData or Info.SuppliesData or {})
    if #orderItems < 1 then
        BusinessNotify("No order items have been configured.", "error")
        return
    end

    PugTargets_MovePlayerToInfo(Info)
    ClearPedTasksImmediately(PlayerPedId())
    DestroyAllProps()
    PugTargets_PlayPlacedAnimation(Info)
    ActiveBusinessOrdersInfo = Info

    SetNuiFocus(true, true)
    if SetNuiFocusKeepInput then SetNuiFocusKeepInput(false) end
    local businessJob = Info.Business or Info.job or Info.Job
    local appearance = PugOrdersGetTabletAppearance(businessJob)
    local stationName = Info.TargetLabel or Info.DisplayName or ((Config.LangT and Config.LangT["ViewOrders"]) or "Supply Orders")
    local stationNameLower = tostring(stationName or ""):lower()
    if stationNameLower == "view orders" or stationNameLower == "order supplies" then
        stationName = (Config.LangT and Config.LangT["ViewOrders"]) or "Supply Orders"
    end
    SendNUIMessage({
        type = "businessOrders",
        action = "open",
        business = businessJob,
        theme = appearance.theme or "creator",
        uiTranslation = PugBusinessCreatorUiTranslationConfig(),
        stationName = stationName,
        entryIndex = args.EntryIndex or Info.EntryIndex,
        target = Info.Target,
        items = orderItems,
    })
end)

RegisterNUICallback("BusinessOrdersClose", function(data, cb)
    PugOrdersCloseUi()
    if cb then cb({ ok = true }) end
end)

RegisterNUICallback("BusinessOrdersCheckout", function(data, cb)
    local finished = false

    local function finish(response)
        if finished then return end
        finished = true

        if type(response) ~= "table" then
            response = { ok = false, message = "Unable to place this order." }
        end

        if response.ok then
            if response.message and response.message ~= "" then
                BusinessNotify(tostring(response.message), "success")
            end
            PugOrdersCloseUi()
        end

        if cb then cb(response) end
    end

    if not Config.FrameworkFunctions or type(Config.FrameworkFunctions.TriggerCallback) ~= "function" then
        finish({ ok = false, message = "Order checkout callback is unavailable." })
        return
    end

    Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:BusinessOrders:Checkout", function(response)
        finish(response)
    end, data or {})

    CreateThread(function()
        local timeout = GetGameTimer() + 7000
        while not finished and GetGameTimer() < timeout do
            Wait(50)
        end
        if not finished then
            finish({ ok = false, message = "Order checkout timed out." })
        end
    end)
end)

local function PugCustomerOrdersBuildUiItems(raw)
    local uiItems = {}
    if type(raw) ~= "table" then return uiItems end

    for _, entry in ipairs(raw) do
        if type(entry) == "table" then
            local itemName = tostring(entry.item or entry.name or "")
            if itemName ~= "" then
                local image = entry.image
                local hasImage = type(image) == "string" and image ~= "" and image ~= " "
                if hasImage and type(PugResolveItemImageSrc) == "function" then
                    image = PugResolveItemImageSrc(image)
                elseif not hasImage and type(PugGetItemImageSrc) == "function" then
                    local ok, src = pcall(PugGetItemImageSrc, itemName)
                    image = ok and src or nil
                end
                uiItems[#uiItems + 1] = {
                    item = itemName,
                    label = tostring(entry.label or itemName),
                    amount = 1,
                    price = math.max(0, math.floor(tonumber(entry.price) or 0)),
                    image = image,
                }
            end
        end
    end

    return uiItems
end

RegisterNetEvent("Pug:client:CreateAllTargetscustomerorders", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "customerorders",
        data = Data,
        store = CustomerOrderTargets,
        event = "Pug:Client:DoBusinessCustomerOrdersLogic",
        icon = "fa-solid fa-receipt",
        label = PugLang("PlaceOrder"),
    })
end)

RegisterNetEvent("Pug:Client:DoBusinessCustomerOrdersLogic", function(Data)
    local args = type(Data) == "table" and (Data.args or Data) or {}
    local Info = args.Info
    if type(Info) ~= "table" then return end

    local businessJob = Info.Business or Info.job or Info.Job
    if not businessJob then return end

    if not Config.FrameworkFunctions or type(Config.FrameworkFunctions.TriggerCallback) ~= "function" then
        BusinessNotify("Customer order callback is unavailable.", "error")
        return
    end

    Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:BusinessCustomerOrders:GetItems", function(response)
        if type(response) ~= "table" or not response.ok then
            BusinessNotify(tostring(response and response.message or "Unable to load sold items."), "error")
            return
        end

        local orderItems = PugCustomerOrdersBuildUiItems(response.items or {})
        if #orderItems < 1 then
            BusinessNotify("No sold items have been added for this business.", "error")
            return
        end

        PugTargets_MovePlayerToInfo(Info)
        ClearPedTasksImmediately(PlayerPedId())
        DestroyAllProps()
        PugTargets_PlayPlacedAnimation(Info)
        ActiveBusinessOrdersInfo = Info

        SetNuiFocus(true, true)
        if SetNuiFocusKeepInput then SetNuiFocusKeepInput(false) end
        local appearance = PugOrdersGetTabletAppearance(businessJob)
        local stationName = Info.TargetLabel or Info.DisplayName or "Customer Orders"

        SendNUIMessage({
            type = "businessOrders",
            action = "open",
            mode = "customer",
            business = businessJob,
            theme = appearance.theme or "creator",
            uiTranslation = PugBusinessCreatorUiTranslationConfig(),
            stationName = stationName,
            entryIndex = args.EntryIndex or Info.EntryIndex,
            target = Info.Target,
            items = orderItems,
        })
    end, {
        business = businessJob,
        entryIndex = args.EntryIndex or Info.EntryIndex,
        target = Info.Target,
    })
end)

RegisterNUICallback("BusinessCustomerOrdersSubmit", function(data, cb)
    local finished = false

    local function finish(response)
        if finished then return end
        finished = true

        if type(response) ~= "table" then
            response = { ok = false, message = "Unable to submit this order." }
        end

        if response.ok then
            if response.message and response.message ~= "" then
                BusinessNotify(tostring(response.message), "success")
            end
            PugOrdersCloseUi()
        end

        if cb then cb(response) end
    end

    if not Config.FrameworkFunctions or type(Config.FrameworkFunctions.TriggerCallback) ~= "function" then
        finish({ ok = false, message = "Customer order callback is unavailable." })
        return
    end

    Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:BusinessCustomerOrders:Submit", function(response)
        finish(response)
    end, data or {})

    CreateThread(function()
        local timeout = GetGameTimer() + 7000
        while not finished and GetGameTimer() < timeout do
            Wait(50)
        end
        if not finished then
            finish({ ok = false, message = "Customer order submit timed out." })
        end
    end)
end)

local function PugOrdersGroundPickupProp(prop, coords)
    if not coords then return nil end
    if not prop or prop == 0 or not DoesEntityExist(prop) then return coords end

    local placed = false
    if PlaceObjectOnGroundProperly then
        placed = PlaceObjectOnGroundProperly(prop) == true
    end

    if not placed and GetModelDimensions then
        local minDim = GetModelDimensions(GetEntityModel(prop))
        local minZ = minDim and tonumber(minDim.z) or 0.0
        SetEntityCoords(prop, coords.x, coords.y, coords.z - minZ, false, false, false, false)
    end

    return GetEntityCoords(prop)
end

RegisterNetEvent("Pug:client:BusinessOrders:SpawnPickup", function(order)
    if type(order) ~= "table" then return end

    local orderId = tostring(order.orderId or order.id or "")
    if orderId == "" then return end

    PugOrdersCleanupPickup(orderId)

    local coords = PugOrdersVec3(order.coords)
    if not coords then return end
    local pickupCoords = coords
    local exactPlacement = order.exactPlacement == true or order.PickupExactPlacement == true

    local propName = tostring(order.prop or (Config and Config.OrdersBoxProp) or "prop_cs_cardbox_01")
    local propHash = GetHashKey(propName)
    if not IsModelInCdimage(propHash) then
        propHash = GetHashKey("prop_cs_cardbox_01")
    end

    LoadModel(propHash)
    local prop = CreateObject(propHash, coords.x, coords.y, coords.z, false, false, false)
    if prop and prop ~= 0 then
        SetEntityAsMissionEntity(prop, true, true)
        SetEntityHeading(prop, tonumber(order.heading) or 0.0)
        if exactPlacement then
            SetEntityCoords(prop, coords.x, coords.y, coords.z, false, false, false, false)
            pickupCoords = GetEntityCoords(prop)
        else
            pickupCoords = PugOrdersGroundPickupProp(prop, coords) or coords
        end
        SetEntityHeading(prop, tonumber(order.heading) or 0.0)
        FreezeEntityPosition(prop, true)
        SetModelAsNoLongerNeeded(propHash)
    end

    local safeId = orderId:gsub("[^%w_]", "_")
    local zoneName = "pug_order_pickup_" .. safeId
    PugAddTargetZone(zoneName, {
        coords = pickupCoords,
        size = vec3(1.1, 1.1, 1.0),
        heading = tonumber(order.heading) or 0.0,
        debug = Config.Debug,
        distance = 2.0,
        options = {
            {
                name = zoneName .. "_grab",
                type = "client",
                event = "Pug:client:BusinessOrders:CollectPickup",
                icon = "fa-solid fa-box-open",
                label = (Config.LangT and Config.LangT["GrabOrder"]) or "Grab Order",
                args = { orderId = orderId },
            }
        }
    })

    BusinessOrderPickups[orderId] = {
        prop = prop,
        zone = zoneName,
        business = order.business,
    }

    BusinessNotify(tostring(order.message or "Order package is ready. Grab it from the pickup box."), "success")
end)

RegisterNetEvent("Pug:client:BusinessOrders:CollectPickup", function(Data)
    local args = type(Data) == "table" and (Data.args or Data) or {}
    local orderId = tostring(args.orderId or args.OrderId or args.id or "")
    if orderId == "" or BusinessOrderPickupCollecting[orderId] then return end

    BusinessOrderPickupCollecting[orderId] = true
    CreateThread(function()
        PugOrdersFaceAndPickup(orderId)
        TriggerServerEvent("Pug:server:BusinessOrders:Collect", orderId)
        Wait(1250)
        BusinessOrderPickupCollecting[orderId] = nil
    end)
end)

RegisterNetEvent("Pug:client:BusinessOrders:PickupCollected", function(orderId)
    PugOrdersCleanupPickup(tostring(orderId or ""))
end)
------------------------------

---------- [NPC ORDERS] ----------
function PugNPCOrdersFormatItems(items)
    local labels = {}
    if type(items) ~= "table" then return "No items" end

    for _, item in ipairs(items) do
        if type(item) == "table" then
            local amount = math.floor(tonumber(item.amount) or 1)
            local label = tostring(item.label or item.item or "item")
            labels[#labels + 1] = ("%sx %s"):format(amount, label)
        end
    end

    if #labels < 1 then return PugLang("NoItems") end
    return table.concat(labels, ", ")
end

function PugNPCOrdersFormatTime(seconds)
    seconds = math.floor(tonumber(seconds) or 0)
    if seconds <= 0 then return PugLang("Soon") end
    if seconds < 60 then
        return PugLang("SecondsShort", seconds)
    end
    local minutes = math.floor(seconds / 60)
    local remain = seconds % 60
    if remain <= 0 then return PugLang("MinutesShort", minutes) end
    return PugLang("MinutesSecondsShort", minutes, remain)
end

function PugNPCOrdersStopStationAnimation()
    if ActiveBusinessNPCOrdersInfo then
        PugTargets_StopFeatureAnimation(ActiveBusinessNPCOrdersInfo)
        ActiveBusinessNPCOrdersInfo = nil
    end
end

RegisterNetEvent("Pug:client:CreateAllTargetsnpcorders", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "npcorders",
        data = Data,
        store = NPCOrderTargets,
        event = "Pug:Client:DoBusinessNPCOrdersLogic",
        icon = "fa-solid fa-person-walking-luggage",
        label = PugLang("NPCOrders"),
    })
end)

RegisterNetEvent("Pug:Client:DoBusinessNPCOrdersLogic", function(Data)
    local args = type(Data) == "table" and (Data.args or Data) or {}
    local Info = args.Info
    if type(Info) ~= "table" then return end

    if not lib or type(lib.registerContext) ~= "function" or type(lib.showContext) ~= "function" then
        BusinessNotify(PugLang("OxLibMenuRequiredNPCOrders"), "error")
        return
    end

    local businessJob = Info.Business or Info.job or Info.Job
    if not businessJob then return end

    PugTargets_MovePlayerToInfo(Info)
    ClearPedTasksImmediately(PlayerPedId())
    DestroyAllProps()
    PugTargets_PlayPlacedAnimation(Info)
    ActiveBusinessNPCOrdersInfo = Info

    if not Config.FrameworkFunctions or type(Config.FrameworkFunctions.TriggerCallback) ~= "function" then
        PugNPCOrdersStopStationAnimation()
        BusinessNotify(PugLang("NPCOrderCallbackUnavailable"), "error")
        return
    end

    Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:BusinessNPCOrders:GetOrders", function(response)
        if type(response) ~= "table" or not response.ok then
            PugNPCOrdersStopStationAnimation()
            BusinessNotify(tostring(response and response.message or PugLang("UnableToLoadNPCOrders")), "error")
            return
        end

        local options = {}
        local orders = type(response.orders) == "table" and response.orders or {}
        if #orders < 1 then
            local waitText = PugLang("NoNPCOrdersAvailable")
            if response.nextAt then
                local remaining = math.max(0, tonumber(response.nextAt) - math.floor(GetCloudTimeAsInt()))
                waitText = PugLang("NoNPCOrdersNext", PugNPCOrdersFormatTime(remaining))
            end
            options[#options + 1] = {
                title = PugLang("NoOrders"),
                description = waitText,
                icon = "clock",
                disabled = true,
            }
        else
            for _, order in ipairs(orders) do
                options[#options + 1] = {
                    title = tostring(order.customerName or PugLang("Customer")),
                    description = PugLang("NPCOrderDescription", PugNPCOrdersFormatItems(order.items), tostring(order.businessValue or 0), tostring(order.tip or 0)),
                    icon = "person-walking-luggage",
                    event = "Pug:client:BusinessNPCOrders:Accept",
                    args = {
                        business = businessJob,
                        entryIndex = args.EntryIndex or Info.EntryIndex,
                        target = Info.Target,
                        orderId = order.id,
                    },
                }
            end
        end

        local contextId = ("pug_npc_orders_%s_%s"):format(tostring(businessJob), tostring(args.EntryIndex or Info.EntryIndex or "1"))
        lib.registerContext({
            id = contextId,
            title = PugLang("NPCOrders"),
            onExit = function()
                PugNPCOrdersStopStationAnimation()
            end,
            options = options,
        })
        lib.showContext(contextId)
    end, {
        business = businessJob,
        entryIndex = args.EntryIndex or Info.EntryIndex,
        target = Info.Target,
    })
end)

RegisterNetEvent("Pug:client:BusinessNPCOrders:Accept", function(data)
    if type(data) ~= "table" then return end
    if not Config.FrameworkFunctions or type(Config.FrameworkFunctions.TriggerCallback) ~= "function" then return end

    Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:BusinessNPCOrders:Accept", function(response)
        if type(response) ~= "table" or not response.ok then
            BusinessNotify(tostring(response and response.message or PugLang("UnableToAcceptNPCOrder")), "error")
            return
        end

        BusinessNotify(tostring(response.message or PugLang("NPCOrderAccepted")), "success")
        TriggerEvent("Pug:client:BusinessNPCOrders:SpawnDelivery", response.order)
    end, data)
end)

RegisterNetEvent("Pug:client:BusinessNPCOrders:SpawnDelivery", function(order)
    if type(order) ~= "table" then return end
    local orderId = tostring(order.id or order.orderId or "")
    if orderId == "" then return end

    PugNPCOrdersCleanupDelivery(orderId)

    local delivery = order.delivery or {}
    local coords = PugOrdersVec3(delivery.coords)
    if not coords then return end

    local modelName = tostring(order.pedModel or "a_m_m_business_01")
    local model = GetHashKey(modelName)
    if not IsModelInCdimage(model) then
        model = GetHashKey("a_m_m_business_01")
    end

    LoadModel(model)
    local ped = CreatePed(4, model, coords.x, coords.y, coords.z, tonumber(delivery.heading) or 0.0, false, false)
    if ped and ped ~= 0 then
        SetEntityAsMissionEntity(ped, true, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
        SetPedCanRagdoll(ped, false)
        SetEntityInvincible(ped, true)
        FreezeEntityPosition(ped, true)
        RemoveAllPedWeapons(ped, true)
        ClearPedTasksImmediately(ped)
        SetPedDefaultComponentVariation(ped)
        local scenario = Config.NPCOrders and Config.NPCOrders.CustomerScenario
        if type(scenario) == "string" and scenario ~= "" then
            TaskStartScenarioInPlace(ped, scenario, 0, true)
        end
        SetModelAsNoLongerNeeded(model)
    else
        SetModelAsNoLongerNeeded(model)
        BusinessNotify(PugLang("UnableToSpawnDeliveryCustomer"), "error")
        return
    end

    local safeId = orderId:gsub("[^%w_]", "_")
    local zoneName = "pug_npc_order_delivery_" .. safeId
    local targetName = zoneName .. "_deliver"
    PugAddTargetEntity(ped, {
        {
            name = targetName,
            type = "client",
            event = "Pug:client:BusinessNPCOrders:Complete",
            icon = "fa-solid fa-hand-holding-heart",
            label = PugLang("DeliverOrder"),
            distance = tonumber(Config.NPCOrders and Config.NPCOrders.DeliveryTargetDistance) or 2.0,
            args = {
                orderId = orderId,
                business = order.business,
                entryIndex = order.entryIndex,
            },
        }
    }, tonumber(Config.NPCOrders and Config.NPCOrders.DeliveryTargetDistance) or 2.0)

    local blip = PugNPCOrdersCreateDeliveryBlip(order, coords)

    BusinessNPCOrderDeliveries[orderId] = {
        ped = ped,
        blip = blip,
        entityTarget = true,
        targetNames = { targetName },
        business = order.business,
        entryIndex = order.entryIndex,
    }

    BusinessNotify(PugLang("DeliveryLocationMarkedFor", tostring(order.customerName or PugLang("TheCustomer"))), "success")
end)

RegisterNetEvent("Pug:client:BusinessNPCOrders:Complete", function(Data)
    local args = type(Data) == "table" and (Data.args or Data) or {}
    local orderId = tostring(args.orderId or args.OrderId or args.id or "")
    if orderId == "" or BusinessNPCOrderDeliveryBusy[orderId] then return end

    BusinessNPCOrderDeliveryBusy[orderId] = true
    Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:BusinessNPCOrders:Complete", function(response)
        if type(response) ~= "table" or not response.ok then
            BusinessNPCOrderDeliveryBusy[orderId] = nil
            BusinessNotify(tostring(response and response.message or PugLang("UnableToCompleteDelivery")), "error")
            return
        end

        CreateThread(function()
            PugNPCOrdersPlayHandoff(orderId)
            Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:BusinessNPCOrders:Complete", function(finalResponse)
                if type(finalResponse) ~= "table" or not finalResponse.ok then
                    BusinessNPCOrderDeliveryBusy[orderId] = nil
                    BusinessNotify(tostring(finalResponse and finalResponse.message or PugLang("UnableToCompleteDelivery")), "error")
                    return
                end

                PugNPCOrdersCompleteDeliveryExit(orderId)
                BusinessNotify(tostring(finalResponse.message or PugLang("DeliveryComplete")), "success")
            end, {
                orderId = orderId,
                business = args.business,
                entryIndex = args.entryIndex,
                Phase = "finish",
                AnimationComplete = true,
            })
        end)
    end, {
        orderId = orderId,
        business = args.business,
        entryIndex = args.entryIndex,
        Phase = "start",
    })
end)
------------------------------

---------- [BLIPS] ----------
RegisterNetEvent("Pug:client:CreateAllTargetsblip", function(Data, Bool, Context)
    if type(Data) ~= "table" then return end
    local ThisJob = Data.job or Data["job"]
    if not ThisJob then return end

    if DoesBlipExist(BusinesBlips[ThisJob]) then
        RemoveBlip(BusinesBlips[ThisJob])
        BusinesBlips[ThisJob] = nil
        PugTargets_Yield(1)
    end

    local createToggleTarget = GetConvar("pug_bc_blip_targets", "1") ~= "0"
    if createToggleTarget then
        PugTargets_RegisterSphereFeature({
            feature = "blip",
            data = Data,
            store = BlipIconDatas,
            event = "Pug:Client:DoBusinessBlipLogic",
            icon = "fa-solid fa-clipboard",
            label = Config.LangT["ToggleBlip"],
        })
    else
        PugTargets_ClearByJob(BlipIconDatas, ThisJob)
    end

    -- Create / refresh the actual map blip for everyone (when enabled)
    local decoded = PugTargets_Decode(Data["blip"])
    if type(decoded) == "table" then
        local enabledInfo = nil
        for _, info in pairs(decoded) do
            if type(info) == "table" then
                local enabled = info.Enabled
                if enabled == true or enabled == 1 or tostring(enabled) == "true" or tostring(enabled) == "1" then
                    enabledInfo = info
                end
            end
        end

        if enabledInfo and enabledInfo.Target then
            CreateBlip(
                tostring(enabledInfo.Name or ThisJob),
                tonumber(enabledInfo.Sprite) or 1,
                tonumber(enabledInfo.Color) or 0,
                enabledInfo.Target,
                tonumber(enabledInfo.Scale) or 0.85,
                ThisJob
            )
        end
    end
end)

local ToggleBlipCooldown = false
RegisterNetEvent("Pug:Client:DoBusinessBlipLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	if not ToggleBlipCooldown then
        if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
				if Config.HavePlayersWalkToTarget then
					TaskGoToCoordAnyMeans(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 0, 0, 786603, 0xbf800000)
					local Count = 0 
					while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do Count = Count + 1 Wait(500) if Count >= 4 then return end end
					PugTargets_ApplyHeading(Info)
				else
					SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
					SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
				end
        end

		if Info.Animation ~= nil then
			if not Info.Animation.IsScenario then
				loadAnimDict(Info.Animation.AnimDict)
				PlayAnimation(Info.Animation.AnimDict, Info.Animation.AnimAction)
			else
				ClearPedTasksImmediately(PlayerPedId())
				DestroyAllProps()
				TaskStartScenarioInPlace(PlayerPedId(), Info.Animation.AnimDict, 0, false)
			end
		end
		ToggleBlipCooldown = true
		Wait(2000)
		ReloadSkin()
		TriggerEvent("Pug:client:ChangeBlipEnableStatus", Info)
		if Config.InventoryType == "qs-inventory" then
			ClearPedTasksImmediately(PlayerPedId())
		else
			ClearPedTasks(PlayerPedId())
		end
		DestroyAllProps()
		ToggleBlipCooldown = false
	else
		if Info.Animation ~= nil then
			StopAnimTask(PlayerPedId(), Info.Animation.AnimDict, Info.Animation.AnimAction, 1.0)
		end
		DestroyAllProps()
		BusinessNotify(Config.LangT["CantSpamThis"], "error")
	end
end)
------------------------------

---------- [CRAFT STATIONS] ----------
RegisterNetEvent("Pug:client:CreateAllTargetscookstations", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "cookstations",
        data = Data,
        store = CookStationTargets,
        event = "Pug:Client:DoBusinessCraftLogic",
        icon = "fa-solid fa-clipboard",
        label = function(info)
            return info.CookStationText or "Crafting"
        end,
    })
end)
RegisterNetEvent("Pug:Client:DoBusinessCraftLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info

	if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
		if Config.HavePlayersWalkToTarget then
			TaskGoStraightToCoord(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 20000, 40000.0, 0.5)
			local Count = 0
			while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do
				Count = Count + 1
				Wait(500)
				if Count >= 4 then return end
			end
			PugTargets_ApplyHeading(Info)
		else
			SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
			SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
		end
	end

	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			loadAnimDict(Info.Animation.AnimDict)
			PlayAnimation(Info.Animation.AnimDict, Info.Animation.AnimAction)
		else
			ClearPedTasksImmediately(PlayerPedId())
			TaskStartScenarioInPlace(PlayerPedId(), Info.Animation.AnimDict, 0, false)
		end
		DestroyAllProps()
	end

	-- local UsingOxCrafting = GetResourceState('ox_inventory') == 'started' and Config.InventoryType == "ox_inventory"

	-- if UsingOxCrafting then
	-- 	local OxRecipes = {}

	-- 	for k, v in pairs(Info.CookStationData or {}) do
	-- 		local ingredients = {}

	-- 		for _, req in ipairs(PugNormalizeRequiredItems(v.RequiredItems or v.RequiredItemToCraftIt or {})) do
	-- 			if req.item then
	-- 				ingredients[req.item] = tonumber(req.amount) or 1
	-- 			end
	-- 		end

	-- 		OxRecipes[#OxRecipes + 1] = {
	-- 			name = v.MainIngredientItem,
	-- 			count = tonumber(v.AmountCanCraft) or 1,
	-- 			duration = tonumber(v.Duration) or 3000,
	-- 			ingredients = ingredients,
	-- 			metadata = v.Metadata or {},
	-- 		}
	-- 	end

	-- 	TriggerServerEvent('pug-business:server:openCraftingBench', {
	-- 		label = Info.CookStationText or 'Crafting',
	-- 		recipes = OxRecipes
	-- 	})

	-- 	return
	-- end

	local AllCraftableData = PugTargets_GetLatestCookStationData(Info)
	local CraftMenu = {}

	if Config.Menu ~= "ox_lib" then
		CraftMenu = {
			{
				header = Info.CookStationText,
				txt = " ",
				isMenuHeader = true,
			},
		}
	end

	for k, v in pairs(AllCraftableData) do
		local requiredList = PugNormalizeRequiredItems(v.RequiredItems or v.RequiredItemToCraftIt or {})
		local itemsString = " "
		local ItemStringText = " "

	for _, req in ipairs(requiredList) do
		local value = req.item
		if value then
			local itemName = tostring(value)
			local amount = tostring(req.amount or "")
			local itemLabel = GetItemsInformation(itemName) or itemName
			itemsString = itemsString .. amount .. "x " .. itemName .. ", "
			ItemStringText = ItemStringText .. amount .. "x " .. tostring(itemLabel) .. ", "
		end
	end

		itemsString = itemsString:sub(1, -3)

		local ItemsToCraft = {
			Item = AllCraftableData[k].MainIngredientItem,
			ItemAmount = AllCraftableData[k].AmountCanCraft,
			ItemsToRemove = itemsString,
			CookStationPreset = Info.CookStationPreset,
			CookStationPresetHeading = Info.CookStationPresetHeading,
			CookStationPresetCoords = Info.CookStationPresetCoords,
			CookStationPresetLayout = Info.CookStationPresetLayout,
			CookStationTarget = Info.Target,
			CookStationEntryIndex = PugTargets_EntryIndex(Info),
			CookStationRecipeIndex = k,
			CookStationText = Info.CookStationText,
		}

		local DisabledMenu = true
		local items = {}

		for item in itemsString:gmatch("[^,]+") do
			table.insert(items, item:match("^%s*(.-)%s*$"))
		end

		for _, item in ipairs(items) do
			local quantity, name = item:match("(%d+)x%s*(.*)")
			if HasItem(tostring(name), tonumber(quantity)) then
				DisabledMenu = false
			else
				DisabledMenu = true
				break
			end
		end

		if Config.Menu == "ox_lib" then
			local itemImage, itemName = GetItemsInformation(AllCraftableData[k].MainIngredientItem, true)
			local Image = PugResolveItemImageSrc(itemImage)
			local Icon = Image

			CraftMenu[#CraftMenu + 1] = {
				title = Config.LangT["Make"] .. AllCraftableData[k].AmountCanCraft .. "x " .. itemName,
				description = ItemStringText,
				icon = Icon,
				disabled = DisabledMenu,
				event = "Pug:client:PromptCraftAmount",
				args = ItemsToCraft,
				image = Image,
				metadata = {
					{ label = 'Craft:', value = AllCraftableData[k].MainIngredientItem },
				},
			}
		else
			local _, itemName = GetItemsInformation(AllCraftableData[k].MainIngredientItem, true)

			CraftMenu[#CraftMenu + 1] = {
				header = Config.LangT["Make"] .. AllCraftableData[k].AmountCanCraft .. "x " .. itemName,
				txt = ItemStringText,
				icon = "fas fa-hand",
				disabled = DisabledMenu,
				params = {
					event = "Pug:client:CraftBusinessItem",
					args = ItemsToCraft,
				}
			}
		end
	end

	if Config.Menu == "ox_lib" then
		-- CraftMenu[#CraftMenu + 1] = {
		-- 	title = Config.LangT["Close"],
		-- 	icon = "fas fa-x",
		-- 	event = "Pug:client:CraftBusinessItem",
		-- }

		lib.registerContext({
			id = Info.CookStationText,
			title = Info.CookStationText,
			onExit = function()
				ClearPedTasksImmediately(PlayerPedId())
				DestroyAllProps()
			end,
			options = CraftMenu
		})

		lib.showContext(Info.CookStationText)
	else
		-- CraftMenu[#CraftMenu + 1] = {
		-- 	header = Config.LangT["Close"],
		-- 	icon = "fas fa-x",
		-- 	params = {
		-- 		event = "Pug:client:CraftBusinessItem",
		-- 	}
		-- }

		exports[Config.Menu]:openMenu(CraftMenu)
	end
end)

function PugInventoryNormalizeItemName(itemName)
    return tostring(itemName or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
end

function PugInventoryEntryAmount(item)
    if type(item) ~= "table" then return 0 end
    local amount = item.amount or item.count or item.quantity or item.qty or item.Amount or item.Count
    if amount == nil then return 1 end
    return math.floor(tonumber(amount) or 0)
end

function PugInventoryEntryMatches(item, itemName)
    if type(item) ~= "table" then return false end
    itemName = PugInventoryNormalizeItemName(itemName)
    if itemName == "" then return false end

    return PugInventoryNormalizeItemName(item.name or item.item or item.Name or item.Item) == itemName
        or PugInventoryNormalizeItemName(item.label or item.Label) == itemName
end

function PugCountInventoryItemInList(items, itemName)
    local count = 0
    if type(items) ~= "table" then return count end

    for _, item in pairs(items) do
        if PugInventoryEntryMatches(item, itemName) then
            count = count + PugInventoryEntryAmount(item)
        end
    end

    return count
end

function PugGetServerItemCount(itemName)
    if Framework ~= "QBCore" then return nil end
    local finished = false
    local count = nil

    Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:GetBusinessItemCount", function(result)
        count = tonumber(result)
        finished = true
    end, itemName)

    local start = GetGameTimer()
    while not finished and (GetGameTimer() - start) < 2500 do
        Wait(0)
    end

    return count
end

function PugGetPlayerItemCount(itemName)
    itemName = PugInventoryNormalizeItemName(itemName)
    if itemName == "" then return 0 end

    local serverCount = PugGetServerItemCount(itemName)
    if serverCount ~= nil and serverCount > 0 then
        return math.floor(serverCount)
    end

    local count = 0
    local SharedItem

    if Config.InventoryType == "ox_inventory" then
        SharedItem = exports.ox_inventory:GetPlayerItems()
    elseif Config.InventoryType == "qs-inventory" then
        SharedItem = exports['qs-inventory']:getUserInventory()
    elseif Config.InventoryType == "codem-inventory" then
        SharedItem = exports['codem-inventory']:getUserInventory()
    elseif Config.InventoryType == "ak47_inventory" then
        SharedItem = exports['ak47_inventory']:GetPlayerItems()
    elseif Config.InventoryType == "tgiann-inventory" then
        SharedItem = exports["tgiann-inventory"]:GetPlayerItems()
    elseif fwaawff then
        SharedItem = exports.core_inventory:getInventory()
    elseif Framework == "QBCore" then
        SharedItem = FWork.Functions.GetPlayerData().items
    end

    count = PugCountInventoryItemInList(SharedItem, itemName)
    return math.max(count, math.floor(serverCount or 0))
end

local function GetPlayerItemCount(itemName)
    return PugGetPlayerItemCount(itemName)
end

local function CalculateMaxCraftable(Data)
    local items = {}
    local limits = {}
    for item in Data.ItemsToRemove:gmatch("[^,]+") do
        table.insert(items, item:match("^%s*(.-)%s*$"))
    end
    for _, item in ipairs(items) do
        local quantity, name = item:match("(%d+)x%s*(.*)")
        local playerAmount = GetPlayerItemCount(name)
        local maxCraft = math.floor(playerAmount / tonumber(quantity))
        table.insert(limits, maxCraft)
    end
    table.sort(limits)
    return limits[1] or 0
end
RegisterNetEvent("Pug:client:PromptCraftAmount", function(data)
    local input = PugTargets_ShowInput({
        header = "Craft Amount",
        submitText = "Submit",
        inputs = {
            {
                text = "Amount",
                name = "amount",
                type = "number",
                description = "How many do you want to craft?",
                min = 1,
                isRequired = true
            }
        }
    })

    if not input or not input.amount or tonumber(input.amount) <= 0 then
        BusinessNotify("Invalid amount entered.", "error")
        ClearPedTasksImmediately(PlayerPedId())
        return
    end

    local maxCraftable = CalculateMaxCraftable(data)
    local enteredAmount = math.floor(tonumber(input.amount) or 0)

    if enteredAmount <= 0 then
        BusinessNotify("Invalid amount entered.", "error")
        ClearPedTasksImmediately(PlayerPedId())
        return
    end

    if enteredAmount > maxCraftable then
        BusinessNotify("You don't have enough ingredients to craft that many.", "error")
        ClearPedTasksImmediately(PlayerPedId())
        return
    end

    data.BaseItemAmount = data.BaseItemAmount or data.ItemAmount
    data.BaseItemsToRemove = data.BaseItemsToRemove or data.ItemsToRemove
    data.AssemblyRequired = enteredAmount
    data.CraftRuns = enteredAmount
    data.AssemblyCompleted = 0
    data.BurgerAssemblyComplete = nil
    data.FriesAssemblyComplete = nil
    data.NuggetsAssemblyComplete = nil
    data.PizzaAssemblyComplete = nil
    data.DrinkAssemblyComplete = nil
    data.BaggedFoodAssemblyComplete = nil
    data.FoodSortAssemblyComplete = nil

    -- Update ItemAmount
    data.ItemAmount = math.ceil((tonumber(data.BaseItemAmount) or tonumber(data.ItemAmount) or 1) * enteredAmount)

    -- Parse and scale ItemsToRemove
    local newItemsToRemove = {}
    for itemStr in string.gmatch(tostring(data.BaseItemsToRemove or data.ItemsToRemove or ""), "([^,]+)") do
        local amount, item = itemStr:match("^%s*(%d+)x%s*(%S+)%s*$")
        if amount and item then
            local newAmount = tonumber(amount) * enteredAmount
            table.insert(newItemsToRemove, string.format("%dx %s", newAmount, item))
        end
    end

    data.ItemsToRemove = table.concat(newItemsToRemove, ", ")

    TriggerEvent("Pug:client:CraftBusinessItem", data)
end)
RegisterNetEvent("Pug:client:CraftBusinessItem", function(Data)
	if not Data then ClearPedTasksImmediately(PlayerPedId()) DestroyAllProps() return end
	local DisabledMenu = true
	local items = {}
	for item in Data.ItemsToRemove:gmatch("[^,]+") do
		table.insert(items, item:match("^%s*(.-)%s*$"))
	end
	for _, item in ipairs(items) do
		local quantity, name = item:match("(%d+)x%s*(.*)")
		if HasItem(tostring(name), tonumber(quantity)) then
			DisabledMenu = false
		else
			DisabledMenu = Config.LangT["MissingItems"]..quantity.."x ".. name
			break
		end
	end
	if DisabledMenu then BusinessNotify(DisabledMenu, 'error') return end
	if PugFoodSortAssemblyShouldRun(Data) then
		if PugFoodSortAssemblyStart(Data) then
			return
		end
	end
	if PugBaggedFoodAssemblyShouldRun(Data) then
		if PugBaggedFoodAssemblyStart(Data) then
			return
		end
	end
	if PugBurgerAssemblyShouldRun(Data) then
		if PugBurgerAssemblyStart(Data) then
			return
		end
	end
	if PugPizzaAssemblyShouldRun(Data) then
		if PugPizzaAssemblyStart(Data) then
			return
		end
	end
	if PugDrinkAssemblyShouldRun(Data) then
		if PugDrinkAssemblyStart(Data) then
			return
		end
	end
	if PugNuggetsAssemblyShouldRun(Data) then
		if PugNuggetsAssemblyStart(Data) then
			return
		end
	end
	if PugFriesAssemblyShouldRun(Data) then
		if PugFriesAssemblyStart(Data) then
			return
		end
	end
	local function finishCraft()
		BusinessToggleItem(true, Data.Item, Data.ItemAmount, {
			CookStationTarget = Data.CookStationTarget,
			CookStationEntryIndex = Data.CookStationEntryIndex,
			CookStationRecipeIndex = Data.CookStationRecipeIndex,
		})
	end
	if Data.BurgerAssemblyComplete or Data.FriesAssemblyComplete or Data.NuggetsAssemblyComplete or Data.PizzaAssemblyComplete or Data.DrinkAssemblyComplete or Data.BaggedFoodAssemblyComplete or Data.FoodSortAssemblyComplete then
		finishCraft()
		ClearPedTasksImmediately(PlayerPedId())
		DestroyAllProps()
		return
	end
	if Config.UseProgressBar then
		if GetResourceState("17mov_Hud") == 'started' then
			local action = {
				duration = 7500, -- Duration of the progress bar in milliseconds
				label = Config.LangT["Crafting"]..Data.ItemAmount.."x ".. GetItemsInformation(Data.Item), -- Text to be displayed on the progress bar
				useWhileDead = false, -- Cannot be used while the player is dead
				canCancel = true, -- Allow the progress bar to be canceled
				controlDisables = { -- Disable specific controls during the progress
					disableMovement = true, -- Disable movement controls
					disableCarMovement = true, -- Disable car movement controls
					disableMouse = false, -- Disable mouse controls
					disableCombat = true -- Disable combat controls
				},
				animation = { -- Optional animation during the progress bar
					animDict = nil,
					anim = nil,
					flags = 0,
					task = nil
				},
				prop = { -- Optional prop during the progress bar
					model = nil,
					bone = nil,
					coords = vec3(0.0, 0.0, 0.0),
					rotation = vec3(0.0, 0.0, 0.0)
				},
				propTwo = { -- Optional second prop during the progress bar
					model = nil,
					bone = nil,
					coords = vec3(0.0, 0.0, 0.0),
					rotation = vec3(0.0, 0.0, 0.0)
				}
			}
			
			exports["17mov_Hud"]:StartProgress(action, function()
				-- onStart: Hooked when progress is starting
				print("Progress started")
			end, function()
				-- onTick: Hooked every frame of progress
				print("Progress ongoing")
			end, function(wasCanceled)
				-- onFinish: Hooked when progress has ended
				if wasCanceled then
					-- BusinessNotify(Config.LangT["Canceled"], 'error')
					-- for _, item in ipairs(items) do
					-- 	local quantity, name = item:match("(%d+)x%s*(.*)")
					-- 	BusinessToggleItem(true, name, quantity)
					-- end
					-- ClearPedTasksImmediately(PlayerPedId())
					-- DestroyAllProps()
				else
					finishCraft()
					ClearPedTasksImmediately(PlayerPedId())
					DestroyAllProps()
				end
			end)
		elseif Config.UseProgressBar == "ox_lib" then
			if lib.progressCircle({
				duration = 7500,
				label = Config.LangT["Crafting"]..Data.ItemAmount.."x ".. GetItemsInformation(Data.Item),
				useWhileDead = false,
				canCancel = true,
				disable = {
					car = true,
				},
				anim = {},
				prop = {},
			}) then 
				finishCraft()
				ClearPedTasksImmediately(PlayerPedId())
				DestroyAllProps()
			else 
				-- BusinessNotify(Config.LangT["Canceled"], 'error')
				-- for _, item in ipairs(items) do
				-- 	local quantity, name = item:match("(%d+)x%s*(.*)")
				-- 	BusinessToggleItem(true, name, quantity)
				-- end
				-- ClearPedTasksImmediately(PlayerPedId())
				-- DestroyAllProps()
			end
		elseif Framework == "ESX" then
			FWork.Progressbar(Config.LangT["Crafting"]..Data.ItemAmount.."x ".. GetItemsInformation(Data.Item), 7500, {FreezePlayer = true, onFinish = function()
					finishCraft()
				ClearPedTasksImmediately(PlayerPedId())
				DestroyAllProps()
			end, onCancel = function()
				-- BusinessNotify("YOU SPILLED YOUR ITEMS... DONT CANCEL", 'error')
				-- BusinessNotify(Config.LangT["Canceled"], 'error')
				-- for _, item in ipairs(items) do
				-- 	local quantity, name = item:match("(%d+)x%s*(.*)")
				-- 	BusinessToggleItem(true, name, quantity)
				-- end
				-- ClearPedTasksImmediately(PlayerPedId())
				-- DestroyAllProps()
			end})
		else
			FWork.Functions.Progressbar("Crafting", Config.LangT["Crafting"]..Data.ItemAmount.."x ".. GetItemsInformation(Data.Item), 7500, false, false, {
				disableMovement = true,
				disableCarMovement = true,
				disableMouse = false,
				disableCombat = true,
			}, {}, {}, {}, function() -- Done
					finishCraft()
				ClearPedTasksImmediately(PlayerPedId())
				DestroyAllProps()
			end, function()
				-- BusinessNotify(Config.LangT["Canceled"], 'error')
				-- for _, item in ipairs(items) do
				-- 	local quantity, name = item:match("(%d+)x%s*(.*)")
				-- 	BusinessToggleItem(true, name, quantity)
				-- end
				-- ClearPedTasksImmediately(PlayerPedId())
				-- DestroyAllProps()
			end)
		end
	else
		Wait(1500)
		BusinessNotify(Config.LangT["Crafting"].. GetItemsInformation(Data.Item), 'error')
		Wait(1500)
		BusinessNotify(3, 'error')
		Wait(1500)
		BusinessNotify(2, 'error')
		Wait(1500)
		BusinessNotify(1, 'error')
		Wait(1500)
		finishCraft()
		ClearPedTasksImmediately(PlayerPedId())
		DestroyAllProps()
	end
end)
------------------------------

---------- [ANIMATIONS] ----------
RegisterNetEvent("Pug:client:CreateAllTargetsanimations", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "animations",
        data = Data,
        store = AnimationTargets,
        event = "Pug:Client:DoBusinessAnimationsLogic",
        icon = "fa-solid fa-land-mine-on",
        label = Config.LangT["Emote"],
    })
end)
RegisterNetEvent("Pug:Client:DoBusinessAnimationsLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
		if Config.HavePlayersWalkToTarget then
			TaskGoStraightToCoord(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 20000, 40000.0, 0.5)
			local Count = 0 
			while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do Count = Count + 1 Wait(500) if Count >= 4 then return end end
			PugTargets_ApplyHeading(Info)
		else
			SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
			SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
		end
	end
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			if Info.Animation.IsNetWorkedScene and Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
				loadAnimDict(Info.Animation.AnimDict)
				local NetworkScene = NetworkCreateSynchronisedScene(vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z+1), vector3(0.0, 0.0, tonumber(Info.Heading) or GetEntityHeading(PlayerPedId())), 2, false, true, 1065353216, 0, 1.3)
				NetworkAddPedToSynchronisedScene(PlayerPedId(), NetworkScene, Info.Animation.AnimDict, Info.Animation.AnimAction, 1.5, -4.0, 1, 1, 1148846080, 0)
				NetworkStartSynchronisedScene(NetworkScene)
			else
				loadAnimDict(Info.Animation.AnimDict)
				PlayAnimation(Info.Animation.AnimDict, Info.Animation.AnimAction)
			end
			TriggerEvent("Pug:client:ClearPedTaskLoopCheck")
		else
			ClearPedTasksImmediately(PlayerPedId())
			DestroyAllProps()
			TaskStartScenarioInPlace(PlayerPedId(), Info.Animation.AnimDict, 0, false)
		end
	end
end)
------------------------------

function PugTargets_PropExactPlacement(value)
    if value == true then return true end

    local text = tostring(value or ""):lower()
    return text == "true" or text == "1" or text == "yes"
end

function PugTargets_LegacyPropZOffset(modelName)
    modelName = tostring(modelName or "")
    if modelName == "gr_prop_gr_bench_03a" then
        return -1.44
    elseif modelName == "prop_b_board_blank" then
        return -0.93
    elseif modelName == "prop_tv_flat_michael" then
        return -0.53
    end
    return 0.0
end

function PugTargets_PropSpawnCoords(modelName, coords, exactPlacement)
    if type(coords) ~= "table" or coords.x == nil or coords.y == nil or coords.z == nil then return nil end

    local z = tonumber(coords.z) or 0.0
    if not PugTargets_PropExactPlacement(exactPlacement) then
        z = z + PugTargets_LegacyPropZOffset(modelName)
    end

    return vector3(tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, z)
end

function PugTargets_CreatePropObject(modelHash, coords, exactPlacement)
    if not coords then return nil end

    if PugTargets_PropExactPlacement(exactPlacement) and type(CreateObjectNoOffset) == "function" then
        local prop = CreateObjectNoOffset(modelHash, coords.x, coords.y, coords.z, false, false, false)
        if prop and prop ~= 0 and DoesEntityExist(prop) then
            SetEntityCoords(prop, coords.x, coords.y, coords.z, false, false, false, false)
        end
        return prop
    end

    return CreateObject(modelHash, coords.x, coords.y, coords.z, false, false, false)
end

RegisterNetEvent("Pug:client:CreateAllTargetsprops", function(Data, Bool)
    if type(Data) ~= "table" then return end

    local defaultBusiness = tostring(Data.job or Data["job"] or Data.Business or Data["Business"] or "")
    local jobKey = defaultBusiness:lower()

    local function _pug_delete_entity(ent)
        if ent and ent ~= 0 and DoesEntityExist(ent) then
            TriggerEvent("FullyDeleteBusinessEntity", ent, true)
            PugTargets_Yield(1)
        end
    end

    local function _pug_decode_props(payload)
        if type(payload) == "string" then
            local ok, decoded = pcall(json.decode, payload)
            if ok and type(decoded) == "table" then
                return decoded
            end
        elseif type(payload) == "table" then
            return payload
        end
        return {}
    end

    local propsPayload = Data.props or Data["props"] or Data
    local decoded = _pug_decode_props(propsPayload)

    -- Bool=true is commonly used on resource start to cleanup leftover world entities
    -- before we repopulate PropPlacements (so the spawn thread can recreate them).
    if Bool then
        for _, info in pairs(decoded) do
            if type(info) == "table" then
                local model = info.Animation or info.Prop
                local coords = info.Target or info.Coords
                if model and coords and coords.x and coords.y and coords.z then
                    local spawnCoords = PugTargets_PropSpawnCoords(model, coords, info.ExactPlacement)
                    local closest = GetClosestObjectOfType(
                        spawnCoords or vector3(coords.x, coords.y, coords.z),
                        5.0,
                        GetHashKey(model)
                    )
                    if (not closest or closest == 0 or not DoesEntityExist(closest)) and spawnCoords then
                        closest = GetClosestObjectOfType(vector3(coords.x, coords.y, coords.z), 5.0, GetHashKey(model))
                    end
                    _pug_delete_entity(closest)
                end
                PugTargets_Yield(4)
            end
        end
    end

    -- Clear existing cached entries/spawned entities for this business
    if jobKey ~= "" then
        for idx = #PropPlacements, 1, -1 do
            local p = PropPlacements[idx]
            if p and tostring(p.Business or ""):lower() == jobKey then
                _pug_delete_entity(p.Spawned)
                table.remove(PropPlacements, idx)
                PugTargets_Yield(3)
            end
        end
    end

    -- Repopulate from payload so the spawn thread can re-create them
    for _, info in pairs(decoded) do
        if type(info) == "table" then
            local model = info.Animation or info.Prop
            local coords = info.Target or info.Coords
            if model and coords and coords.x and coords.y and coords.z then
                PropPlacements[#PropPlacements + 1] = {
                    Prop = model,
                    Coords = coords,
                    Heading = info.Heading or 0,
                    Spawned = nil,
                    Business = info.Business or defaultBusiness,
                    ExactPlacement = PugTargets_PropExactPlacement(info.ExactPlacement),
                }
                PugTargets_Yield(6)
            end
        end
    end
end)


CreateThread(function()
	while true do
		Wait(1000)
		local playerCoords = GetEntityCoords(PlayerPedId())
		for k, v in pairs(PropPlacements) do
			local ThisJob = v.Business
			if not (v.Prop == "prop_tv_flat_michael") and #(playerCoords - vector3(v.Coords.x, v.Coords.y, v.Coords.z)) <= 100 then
				if not PropPlacements[k].Spawned then
					local spawnCoords = PugTargets_PropSpawnCoords(v.Prop, v.Coords, v.ExactPlacement) or vector3(v.Coords.x, v.Coords.y, v.Coords.z)
					local ZAxis = spawnCoords.z
					LoadModel(v.Prop)
					PropPlacements[k].Spawned = PugTargets_CreatePropObject(GetHashKey(v.Prop), spawnCoords, v.ExactPlacement)
					PugTargets_Yield(1)
					local counter = 0
                    local maxDuration = 30 -- Maximum duration in 100ms intervals (3 seconds)
					local PropDidintSpawn
					while not DoesEntityExist(PropPlacements[k].Spawned) do Wait(100) counter = counter + 1 if counter >= maxDuration then PropDidintSpawn = true print("^2"..v.Prop.." Entity did not spawn within 3 seconds for job "..ThisJob.." at location: "..vector3(v.Coords.x,v.Coords.y,ZAxis)) break end end
					if PropDidintSpawn then
						PropPlacements[k] = nil
						BusinessNotify("Pug Business Creator: "..v.Prop.." Entity did not spawn within 3 seconds for job "..ThisJob.." so it has been removed from the database", 'success')
                       -- CODE HERE TO REMOVE THE PROP FROM THE DATABASE
					   	local Info = {
							Business = v.Business,
							Feature = "props",
							Target = vector3(v.Coords.x, v.Coords.y, v.Coords.z),
							PedCoords = vector3(v.Coords.x, v.Coords.y, v.Coords.z),
							Animation = v.Prop,
							Heading = v.Heading,
						}
					   	TriggerServerEvent("Pug:server:AttemptToRemoveZone", Info, true)
					end
					if PropPlacements[k] then
						SetEntityHeading(PropPlacements[k].Spawned, v.Heading)
						FreezeEntityPosition(PropPlacements[k].Spawned, true)
						if v.Prop == "prop_b_board_blank" or v.Prop == "prop_tv_flat_michael" then
							if Config.Target == "ox_target" then
								local Data = {
									Business = v.Business,
									Prop = v.Prop,
									Target = v.Coords,
									PedCoords = v.Coords,
									Heading = v.Heading,
								}
								exports.ox_target:addLocalEntity(PropPlacements[k].Spawned, {
									{
										name= "ChangeChalkBoardImage"..tostring(ZAxis),
										type = "client",
										event = "Pug:client:ChangeChalkBoardImage",
										icon = "fa-solid fa-paintbrush",
										label = Config.LangT["ChangeImage"],
										canInteract = function(entity)
											return IsPlayerJob(ThisJob)
										end,
										args = Data,
										distance = 2.0
									},
								})
								PugTargets_Yield(1)
							else
								exports[Config.Target]:AddTargetModel(tostring(v.Prop), {
									options = {
										{
											type = "client",
											action = function()
												local Data = {
													Business = v.Business,
													Prop = v.Prop,
													Target = v.Coords,
													PedCoords = v.Coords,
													Heading = v.Heading,
												}
												TriggerEvent("Pug:client:ChangeChalkBoardImage", Data)
											end,
											canInteract = function(entity)
												return IsPlayerJob(ThisJob)
											end,
											icon = "fa-solid fa-paintbrush",
											label = Config.LangT["ChangeImage"],
										},
									},
									distance = 2.0    
								})
								PugTargets_Yield(1)
							end
						end
					end
				end
			elseif #(playerCoords - vector3(v.Coords.x, v.Coords.y, v.Coords.z)) <= Config.TVSpawnDistance and v.Prop == "prop_tv_flat_michael" then
				if not PropPlacements[k].Spawned then
					local spawnCoords = PugTargets_PropSpawnCoords(v.Prop, v.Coords, v.ExactPlacement) or vector3(v.Coords.x, v.Coords.y, v.Coords.z)
					local ZAxis = spawnCoords.z
					LoadModel(v.Prop)
					PropPlacements[k].Spawned = PugTargets_CreatePropObject(GetHashKey(v.Prop), spawnCoords, v.ExactPlacement)
					PugTargets_Yield(1)
					while not DoesEntityExist(PropPlacements[k].Spawned) do Wait(100) end
					SetEntityHeading(PropPlacements[k].Spawned, v.Heading)
					FreezeEntityPosition(PropPlacements[k].Spawned, true)
					if Config.Target == "ox_target" then
						local Data = {
							Business = v.Business,
							Prop = v.Prop,
							Target = v.Coords,
							PedCoords = v.Coords,
							Heading = v.Heading,
						}
						exports.ox_target:addLocalEntity(PropPlacements[k].Spawned, {
							{
								name= "ChangeChalkBoardImage"..tostring(ZAxis),
								type = "client",
								event = "Pug:client:ChangeChalkBoardImage",
								icon = "fa-solid fa-paintbrush",
								label = Config.LangT["ChangeImage"],
								canInteract = function(entity)
									return IsPlayerJob(ThisJob)
								end,
								args = Data,
								distance = 2.0
							},
							{
								name= "UseMouseOnTv"..tostring(ZAxis),
								type = "client",
								event = "Pug:client:UseMouseOnTv",
								canInteract = function(entity)
									return IsPlayerJob(ThisJob)
								end,
								icon = "fa-solid fa-computer-mouse",
								label = Config.LangT["UseMouse"],
								args = Data,
								distance = 2.0
							},
						})
						PugTargets_Yield(1)
					else
						exports[Config.Target]:AddTargetModel(tostring(v.Prop), {
							options = {
								{
									type = "client",
									action = function()
										local Data = {
											Business = v.Business,
											Prop = v.Prop,
											Target = v.Coords,
											PedCoords = v.Coords,
											Heading = v.Heading,
										}
										TriggerEvent("Pug:client:ChangeChalkBoardImage", Data)
									end,
									canInteract = function(entity)
										return IsPlayerJob(ThisJob)
									end,
									icon = "fa-solid fa-paintbrush",
									label = Config.LangT["ChangeImage"],
								},
								{
									type = "client",
									event = "Pug:client:UseMouseOnTv",
									canInteract = function(entity)
										return IsPlayerJob(ThisJob)
									end,
									icon = "fa-solid fa-computer-mouse",
									label = Config.LangT["UseMouse"],
								},
							},
							distance = 2.0    
						})
						PugTargets_Yield(1)
					end
				end
			else
				if PropPlacements[k].Spawned then
					if PropPlacements[k].Prop == "prop_tv_flat_michael" or PropPlacements[k].Prop == "prop_b_board_blank" then
						ChangeChalkBoardImage("none", tostring(PropPlacements[k].Prop))
					end
					if DoesEntityExist(PropPlacements[k].Spawned) then
						TriggerEvent("FullyDeleteBusinessEntity",PropPlacements[k].Spawned)
						PugTargets_Yield(1)
					end
					PropPlacements[k].Spawned = nil
				end
			end
		end
	end
end)
------------------------------

---------- [PED PLACEMENTS] ----------
RegisterNetEvent("Pug:client:CreateAllTargetspeds", function(Data, Bool)
	if type(Data) ~= "table" then return end
	local ThisJob = tostring(Data["job"] or Data.job or "")
	if ThisJob == "" then return end

	local decoded = PugTargets_Decode(Data["peds"] or Data.peds)
	if type(decoded) ~= "table" then return end

	for key, entry in pairs(PedPlacements) do
		if type(entry) == "table" and tostring(entry.job or "") == ThisJob then
			if DoesEntityExist(entry.ped) then
				TriggerEvent("FullyDeleteBusinessEntity", entry.ped)
				PugTargets_Yield(1)
			end
			PedPlacements[key] = nil
		end
	end

	for u, Info in pairs(decoded) do
		if type(Info) == "table" and Info.Model and Info.Target and Info.Target.x and Info.Target.y and Info.Target.z then
			PedPlacements[ThisJob..tostring(u)] = {
				ped = nil,
				job = ThisJob,
				Model = Info.Model,
				Target = Info.Target,
				Heading = Info.Heading,
				Animation = Info.Animation,
			}
		elseif type(Info) == "table" and Info.Target and Info.Target.x then
			print(vector3(Info.Target.x,Info.Target.y,Info.Target.z), "this location is messed up")
		end
		PugTargets_Yield(1)
	end
end)

CreateThread(function()
	local spawnDistance = tonumber(Config.BusinessPedSpawnDistance or Config.PedSpawnDistance) or 100.0
	if spawnDistance < 25.0 then spawnDistance = 100.0 end

	while true do
		Wait(1000)
		local playerCoords = GetEntityCoords(PlayerPedId())
		for key, info in pairs(PedPlacements) do
			if type(info) == "table" and info.Target and info.Target.x and info.Target.y and info.Target.z then
				local pedCoords = vector3(info.Target.x, info.Target.y, info.Target.z)
				local nearby = #(playerCoords - pedCoords) <= spawnDistance

				if nearby and not DoesEntityExist(info.ped) then
					LoadModel(info.Model)
					info.ped = CreatePed(2, info.Model, pedCoords)
					PugTargets_Yield(1)
					if DoesEntityExist(info.ped) then
						SetEntityHeading(info.ped, tonumber(info.Heading) or 0.0)
						FreezeEntityPosition(info.ped, true)
						SetPedFleeAttributes(info.ped, 0, 0)
						SetPedDiesWhenInjured(info.ped, false)
						SetPedKeepTask(info.ped, true)
						SetBlockingOfNonTemporaryEvents(info.ped, true)
						SetEntityInvincible(info.ped, true)
						if info.Animation ~= nil then
							if not info.Animation.IsScenario then
								loadAnimDict(info.Animation.AnimDict)
								PlayAnimation(info.Animation.AnimDict, info.Animation.AnimAction, info.ped)
							else
								ClearPedTasksImmediately(info.ped)
								TaskStartScenarioInPlace(info.ped, info.Animation.AnimDict, 0, false)
							end
						end
					end
				elseif not nearby and DoesEntityExist(info.ped) then
					TriggerEvent("FullyDeleteBusinessEntity", info.ped)
					info.ped = nil
					PugTargets_Yield(1)
				end
			elseif type(info) == "table" and DoesEntityExist(info.ped) then
				TriggerEvent("FullyDeleteBusinessEntity", info.ped)
				info.ped = nil
				PugTargets_Yield(1)
			end
		end
	end
end)
------------------------------

---------- [BUSINESS ZONES] ----------
RegisterNetEvent("Pug:client:CreateAllTargetszone", function(Data, Bool)
	local ThisJob = Data["job"]
	for k, v in pairs(Data) do
		if tostring(k) == "zone" then
			local TableToRun = ZoneLocations
			if Bool then
				TableToRun = json.decode(Data["zone"])
			end
			if not Bool then
				for zoneName, zone in pairs(TableToRun) do
					local activeName = type(zone) == "table" and zone.name or zoneName
					if tostring(activeName or "") == tostring(ThisJob) or tostring(zoneName or "") == tostring(ThisJob) then
						PugTargets_RemoveBusinessZone(zoneName)
					end
				end
			end
		end
	end
	for k, v in pairs(Data) do
		if tostring(k) == "zone" then
			for u, i in pairs(json.decode(Data["zone"])) do
				local Info = i
				if Info.Target ~= nil then
					if Info.Target[1] ~= nil then
						local businessName = Info.Business or Info.business or ThisJob
						if businessName then
							businessName = tostring(businessName)
						end

						if businessName and businessName ~= "" then
							Info.Business = businessName
							local baseZ = tonumber(Info.Target[1].z) or 0.0
							local minOffset = tonumber(Info.MinZ) or 30.0
							local maxOffset = tonumber(Info.MaxZ) or 30.0

							local minZ = baseZ - minOffset
							local maxZ = baseZ + maxOffset
							local thickness = math.max(0.1, maxZ - minZ)
							local centerZ = maxZ - (thickness / 2.0)
							local points = PugTargets_PolyPoints(Info.Target, centerZ)

							PugTargets_RemoveBusinessZone(businessName)

							if not lib or not lib.zones or type(lib.zones.poly) ~= "function" then
								if Config.Debug then
									print("[pug-businesscreator] ox_lib zones are unavailable; skipped business zone for " .. businessName)
								end
							elseif #points < 3 then
								if Config.Debug then
									print("[pug-businesscreator] Skipped business zone with fewer than 3 points for " .. businessName)
								end
							else
								local showZoneNotifications = Info.NotifyOnEnterExit ~= false and Info.Notify ~= false and Info.Notifications ~= false
								ZoneLocations[businessName] = lib.zones.poly({
									name = businessName,
									points = points,
									thickness = thickness,
									debug = Config.Debug == true,
									onEnter = function(self)
										local activeZone = ZoneLocations[businessName]
										if activeZone ~= self then return end

										if showZoneNotifications and businessName == activeZone.name then
											BusinessNotify("Entered ".. activeZone.name, 'success')
										end
									end,
									onExit = function(self)
										local activeZone = ZoneLocations[businessName]
										if activeZone ~= self then return end

										if businessName == activeZone.name then
											if Framework == "QBCore" then
												if Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData.job.onduty then
													if Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData.job.name == businessName then
														TriggerServerEvent("QBCore:ToggleDuty")
													end
												end
											end
											if showZoneNotifications then
												BusinessNotify("Exited ".. activeZone.name, 'error')
											end
										end
									end,
								})
								PugTargets_Yield(1)
							end
						elseif Config.Debug then
							print("[pug-businesscreator] Skipped zone target with missing business name.")
						end
					end
				end
			end
		end
	end
end)
------------------------------

---------- [CHALKBOARD TEXTURE] ----------
PugTargets_WhiteboardProps = {
	prop_b_board_blank = true,
	prop_tv_flat_michael = true,
}

function PugTargets_WhiteboardVec(coords)
	if type(coords) == "vector3" then
		return vector3(coords.x, coords.y, coords.z)
	end

	if type(coords) ~= "table" or coords.x == nil or coords.y == nil or coords.z == nil then
		return nil
	end

	return vector3(tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, tonumber(coords.z) or 0.0)
end

function PugTargets_FindWhiteboardPropPlacement(propName, job, nearCoords)
	local propKey = tostring(propName or "")
	local jobKey = tostring(job or ""):lower()
	local bestPlacement = nil
	local bestDistance = nil

	for _, placement in pairs(PropPlacements) do
		if type(placement) == "table" then
			local placementProp = tostring(placement.Prop or placement.Animation or "")
			local propMatches = propKey == "" or placementProp == propKey
			if propMatches and PugTargets_WhiteboardProps[placementProp] then
				local placementJob = tostring(placement.Business or placement.job or ""):lower()
				if jobKey == "" or placementJob == "" or placementJob == jobKey then
					local coords = PugTargets_WhiteboardVec(placement.Coords or placement.Target)
					if coords then
						local distance = nearCoords and #(coords - nearCoords) or 0.0
						if not bestPlacement or distance < bestDistance then
							bestPlacement = placement
							bestDistance = distance
						end
					end
				end
			end
		end
	end

	return bestPlacement
end

function PugTargets_NormalizeWhiteboardTexture(info, fallbackJob)
	if type(info) ~= "table" then return nil end

	local job = tostring(info.Business or info.business or info.job or fallbackJob or "")
	local propName = tostring(info.Prop or info.Animation or "")
	local coords = PugTargets_WhiteboardVec(info.Target or info.Coords)
	local placement = PugTargets_FindWhiteboardPropPlacement(propName, job, coords)

	if placement then
		propName = tostring(placement.Prop or placement.Animation or propName)
		job = tostring(placement.Business or placement.job or job)
		coords = PugTargets_WhiteboardVec(placement.Coords or placement.Target) or coords
	end

	if not coords then
		return nil
	end

	local url = tostring(info.UrlLink or info.Image or "none")
	if url == "" then url = "none" end

	if propName == "" or not PugTargets_WhiteboardProps[propName] then
		return {
			Coords = coords,
			UrlLink = url,
			Prop = propName,
			Business = job,
			Spawned = false,
			PendingProp = true,
		}
	end

	return {
		Coords = coords,
		UrlLink = url,
		Prop = propName,
		Business = job,
		Spawned = false,
	}
end

function PugTargets_UpsertWhiteboardTexture(info, fallbackJob)
	local texture = PugTargets_NormalizeWhiteboardTexture(info, fallbackJob)
	if not texture then return false end

	local jobKey = tostring(texture.Business or ""):lower()
	for key, existing in pairs(WhiteboardTexture) do
		if type(existing) == "table" then
			local sameProp = texture.Prop ~= "" and tostring(existing.Prop or "") == texture.Prop
			local existingJob = tostring(existing.Business or ""):lower()
			local sameJob = jobKey ~= "" and existingJob == jobKey
			local existingCoords = PugTargets_WhiteboardVec(existing.Coords)
			local sameCoords = existingCoords and #(existingCoords - texture.Coords) <= 1.5

			if (sameProp and sameJob) or sameCoords then
				WhiteboardTexture[key] = texture
				return true
			end
		end
	end

	WhiteboardTexture[#WhiteboardTexture + 1] = texture
	return true
end

function PugTargets_ClearWhiteboardTexturesForJob(job)
	local jobKey = tostring(job or ""):lower()
	if jobKey == "" then return end

	for key, texture in pairs(WhiteboardTexture) do
		if type(texture) == "table" and tostring(texture.Business or ""):lower() == jobKey then
			WhiteboardTexture[key] = nil
		end
	end
end

function PugTargets_RefreshWhiteboardTexture(texture)
	if type(texture) ~= "table" then return nil end

	local normalized = PugTargets_NormalizeWhiteboardTexture({
		Target = texture.Coords,
		UrlLink = texture.UrlLink,
		Prop = texture.Prop,
		Business = texture.Business,
	}, texture.Business)

	if normalized then
		texture.Coords = normalized.Coords
		texture.Prop = normalized.Prop
		texture.Business = normalized.Business
	end

	return PugTargets_WhiteboardVec(texture.Coords)
end

RegisterNetEvent("Pug:client:CreateAllTargetswhiteboard", function(Data, Bool, Changed, Upgrades)
	if Changed then
		local changedProp = tostring(Changed or "")
		local fallbackJob = type(Data) == "table" and (Data.Business or Data.business or Data.job) or nil
		local source = type(Upgrades) == "table" and Upgrades or { Data }
		local updated = false

		for _, info in pairs(source) do
			if type(info) == "table" then
				local propName = tostring(info.Prop or info.Animation or "")
				if changedProp == "" or changedProp == "nil" or propName == changedProp then
					if PugTargets_UpsertWhiteboardTexture(info, fallbackJob) then
						updated = true
					end
				end
			end
		end

		if not updated then
			PugTargets_UpsertWhiteboardTexture(Data, fallbackJob)
		end
	else
		if type(Data) ~= "table" then return end

		local job = Data.job or Data.Business or Data.business
		local decoded = nil

		if Data.whiteboard ~= nil then
			decoded = PugTargets_Decode(Data.whiteboard)
		elseif Data["whiteboard"] ~= nil then
			decoded = PugTargets_Decode(Data["whiteboard"])
		else
			decoded = PugTargets_Decode(Data)
		end

		if type(decoded) ~= "table" then return end
		PugTargets_ClearWhiteboardTexturesForJob(job)

		for _, info in pairs(decoded) do
			PugTargets_UpsertWhiteboardTexture(info, job)
		end
	end
end)

CreateThread(function()
	while true do
		local playerCoords = GetEntityCoords(PlayerPedId())
		for k, v in pairs(WhiteboardTexture) do
			local coords = PugTargets_RefreshWhiteboardTexture(v)
			if coords and PugTargets_WhiteboardProps[v.Prop] and not (v.Prop == "prop_tv_flat_michael") and #(playerCoords - coords) <= Config.TVSpawnDistance then
				if not WhiteboardTexture[k].Spawned then
					ChangeChalkBoardImage(tostring(v.UrlLink), v.Prop)
					WhiteboardTexture[k].Spawned = tostring(v.UrlLink)
				end
			elseif coords and PugTargets_WhiteboardProps[v.Prop] and #(playerCoords - coords) <= Config.TVSpawnDistance and v.Prop == "prop_tv_flat_michael" then
				if not WhiteboardTexture[k].Spawned then
					ChangeChalkBoardImage(tostring(v.UrlLink), v.Prop)
					WhiteboardTexture[k].Spawned = tostring(v.UrlLink)
				end
			elseif WhiteboardTexture[k].Spawned then
				if WhiteboardTexture[k].Spawned == tostring(v.UrlLink) then
					WhiteboardTexture[k].Spawned = nil
				end
			end
		end
		Wait(2000)
	end
end)
------------------------------

------------------------------

---------- [ITEM CREATOR] ----------

local function PugItemCreator_GetConfig()
    local cfg = Config.ItemCreator or {}
    local ingredients = cfg.Ingredients or {}
    local minIngredients = tonumber(cfg.MinIngredients) or 5
    local maxIngredients = tonumber(cfg.MaxIngredients) or 15
    if maxIngredients < minIngredients then
        maxIngredients = minIngredients
    end
    local allowDuplicates = cfg.AllowDuplicates == true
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
        allowDuplicates = allowDuplicates,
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

local function PugItemCreator_BuildIngredientOptions(exclude, useOx)
    local cfg = PugItemCreator_GetConfig()
    local options = {}

    for itemName, _ in pairs(cfg.ingredients) do
        if not exclude or not exclude[itemName] then
            local def = cfg.ingredients[itemName] or {}
            local label = GetItemsInformation(itemName) or itemName
            local display = ("%s (%s)"):format(itemName, label)
            local option = {
                value = itemName,
                hunger = tonumber(def.hunger) or 0,
                water = tonumber(def.water) or 0,
                health = tonumber(def.health) or 0,
                armor = tonumber(def.armor) or 0,
                stress = tonumber(def.stress) or 0,
            }
            if useOx then
                option.label = display
            else
                option.text = display
            end
            options[#options + 1] = option
        end
    end

    table.sort(options, function(a, b)
        local al = (a.label or a.text or ""):lower()
        local bl = (b.label or b.text or ""):lower()
        return al < bl
    end)

    return options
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

local function PugItemCreator_ValidateImageUrl(url)
    url = tostring(url or "")
    if url == "" then
        return false, Config.LangT["MissingUrlLink"] or "Missing image URL."
    end
    if not url:match("^https?://") then
        return false, "Image URL must start with http:// or https://."
    end

    -- Accept the extension on the file path or at the very end of the full link,
    -- so links with a query string ending in .png (like the chalkboard) also work.
    local clean = (url:match("^[^?#]+") or url):lower()
    local full = url:lower()
    if not (clean:match("%.png$") or clean:match("%.gif$") or full:match("%.png$") or full:match("%.gif$")) then
        return false, Config.LangT["NeedsToBePNG"] or "Image must be .png or .gif."
    end

    local allowed = Config.ItemImage and Config.ItemImage.AllowedDomains
    if type(allowed) == "table" and #allowed > 0 then
        local host = (url:match("^https?://([^/]+)") or ""):gsub(":%d+$", ""):lower()
        local ok = false
        for _, d in ipairs(allowed) do
            local dom = tostring(d or ""):lower()
            if dom ~= "" then
                if host == dom or host:sub(-(#dom + 1)) == "." .. dom then
                    ok = true
                    break
                end
            end
        end
        if not ok then
            return false, PugLang("ThatImageHostIsNotAllowed")
        end
    end

    return true, nil
end


local function PugItemCreator_ShouldAddMoreOx(count, minIngredients, maxIngredients)
    local res = lib.alertDialog({
        header = PugLang("Ingredients"),
        content = PugLang("IngredientsContent", count, minIngredients, maxIngredients),
        centered = true,
        cancel = true,
        labels = { confirm = PugLang("Add"), cancel = PugLang("Finish") }
    })
    return res == "confirm"
end

local function PugItemCreator_ShouldAddMoreInput(count, minIngredients, maxIngredients)
    local input = PugTargets_ShowInput({
        header = PugLang("IngredientsHeader", count, minIngredients, maxIngredients),
        submitText = PugLang("Select"),
        inputs = {
            {
                text = PugLang("NextStep"),
                name = "choice",
                type = "select",
                options = {
                    { value = "add", text = PugLang("AddAnotherIngredient") },
                    { value = "finish", text = PugLang("Finish") },
                },
                isRequired = true
            }
        }
    })
    return input and input.choice == "add"
end

local function PugItemCreator_PromptIngredientOx(options, slotIndex, minIngredients, maxIngredients, amountMin, amountMax)
    if not options or #options == 0 then
        return nil
    end

    local input = lib.inputDialog(PugLang("IngredientDialogTitle", slotIndex, minIngredients, maxIngredients), {
        { label = PugLang("Ingredient"), type = "select", options = options, required = true },
        { label = PugLang("IngredientAmount"), type = "number", min = amountMin, max = amountMax, default = 1, required = true },
    })

    if not input then
        return nil
    end

    local itemName = input[1]
    local amount = tonumber(input[2]) or 1
    amount = math.floor(amount)
    if amount < amountMin then
        amount = amountMin
    elseif amount > amountMax then
        amount = amountMax
    end

    return { item = tostring(itemName), amount = amount }
end

local function PugItemCreator_PromptIngredientInput(options, slotIndex, minIngredients, maxIngredients, amountMin, amountMax)
    if not options or #options == 0 then
        return nil
    end

    local input = PugTargets_ShowInput({
        header = ("Ingredient %d (%d-%d)"):format(slotIndex, minIngredients, maxIngredients),
        submitText = "Add",
        inputs = {
            {
                text = "Ingredient",
                name = "ingredient",
                type = "select",
                options = options,
                isRequired = true
            },
            {
                text = "Amount",
                name = "amount",
                type = "number",
                isRequired = true
            }
        }
    })

    if not input then
        return nil
    end

    local itemName = input.ingredient
    local amount = tonumber(input.amount) or 1
    amount = math.floor(amount)
    if amount < amountMin then
        amount = amountMin
    elseif amount > amountMax then
        amount = amountMax
    end

    return { item = tostring(itemName), amount = amount }
end

local function PugItemCreator_SelectIngredients(useOx, opts)
    local cfg = PugItemCreator_GetConfig()
    if not cfg.ingredients or next(cfg.ingredients) == nil then
        return nil, "No ingredients configured in Config.ItemCreator.Ingredients"
    end

    opts = opts or {}
    local minIngredients = tonumber(opts.minIngredients or cfg.minIngredients) or cfg.minIngredients
    local maxIngredients = tonumber(opts.maxIngredients or cfg.maxIngredients) or cfg.maxIngredients
    local amountMin = tonumber(opts.amountMin or cfg.amountMin) or cfg.amountMin
    local amountMax = tonumber(opts.amountMax or cfg.amountMax) or cfg.amountMax
    local allowDuplicates = opts.allowDuplicates
    if allowDuplicates == nil then
        allowDuplicates = cfg.allowDuplicates
    end
    if minIngredients < 1 then
        minIngredients = 1
    end
    if maxIngredients < minIngredients then
        maxIngredients = minIngredients
    end
    if amountMax < amountMin then
        amountMax = amountMin
    end

    local options = PugItemCreator_BuildIngredientOptions(nil, true)
    if #options == 0 then
        return nil, "No ingredients are available."
    end

    local result = PugOpenBusinessItemIngredients({
        type = "showItemIngredients",
        action = "open",
        title = "Choose Ingredients",
        business = opts.business or "",
        itemName = opts.itemName or "",
        itemLabel = opts.itemLabel or opts.itemName or "Item",
        ingredients = options,
        minIngredients = minIngredients,
        maxIngredients = maxIngredients,
        amountMin = amountMin,
        amountMax = amountMax,
        allowDuplicates = allowDuplicates,
        statCaps = cfg.statCaps,
    })

    if not result then
        return nil, "cancelled"
    end

    local ingredients = {}
    local seen = {}
    for _, ing in ipairs(result.ingredients or {}) do
        if type(ing) == "table" then
            local itemName = tostring(ing.item or ing.Item or "")
            local amount = math.floor(tonumber(ing.amount or ing.Amount or 0) or 0)
            if itemName ~= "" and amount > 0 and cfg.ingredients[itemName] and (allowDuplicates or not seen[itemName]) then
                if amount < amountMin then
                    amount = amountMin
                elseif amount > amountMax then
                    amount = amountMax
                end
                ingredients[#ingredients + 1] = { item = itemName, amount = amount }
                seen[itemName] = true
                if #ingredients >= maxIngredients then
                    break
                end
            end
        end
    end

    if #ingredients < minIngredients then
        return nil, ("You must select at least %d ingredients."):format(minIngredients)
    end

    return ingredients
end


--========================
-- Item creator: crafting bench picker
--========================
local function PugItemCreator_AwaitBusinessData(timeoutMs)
    timeoutMs = tonumber(timeoutMs) or 5000
    local finished = false
    local payload = nil

    Config.FrameworkFunctions.TriggerCallback("Pug:serverCB:GetBusinessData", function(data)
        payload = data
        finished = true
    end)

    local start = GetGameTimer()
    while not finished and (GetGameTimer() - start) < timeoutMs do
        Wait(0)
    end

    return payload
end

local function PugItemCreator_GetCookstationsForBusiness(job)
    local data = PugItemCreator_AwaitBusinessData(5000)
    if not data or data == false then
        return nil, "Failed to fetch business data."
    end

    local jobLower = tostring(job or ""):lower()
    for _, business in pairs(data) do
        if tostring(business.job or ""):lower() == jobLower then
            local raw = business.cookstations or business["cookstations"]
            if type(raw) == "string" and raw ~= "" then
                local ok, decoded = pcall(json.decode, raw)
                if ok and type(decoded) == "table" then
                    return decoded, nil
                end
            elseif type(raw) == "table" then
                return raw, nil
            end
            return {}, nil
        end
    end

    return {}, nil
end

local function PugItemCreator_BuildCookstationOptions(job, useOx)
    local cookstations, err = PugItemCreator_GetCookstationsForBusiness(job)
    if not cookstations then
        return nil, nil, err
    end

    local options, map = {}, {}
    local idx = 0

    for key, station in pairs(cookstations) do
        if type(station) == "table" and type(station.Target) == "table" and station.Target.x and station.Target.y and station.Target.z then
            idx = idx + 1
            local value = tostring(idx)
            local entryIndex = tonumber(key)
            if entryIndex ~= nil then
                station.EntryIndex = entryIndex
                station.FeatureEntryIndex = entryIndex
                station._EntryIndex = entryIndex
            end
            map[value] = station

            local name = station.DisplayName or station.CookStationText or ("Crafting Bench " .. tostring(idx))
            local display = ("%s (%.1f, %.1f, %.1f)"):format(name, station.Target.x + 0.0, station.Target.y + 0.0, station.Target.z + 0.0)

            if useOx then
                options[#options + 1] = { value = value, label = display }
            else
                options[#options + 1] = { value = value, text = display }
            end
        end
    end

    table.sort(options, function(a, b)
        local al = (a.label or a.text or ""):lower()
        local bl = (b.label or b.text or ""):lower()
        return al < bl
    end)

    return options, map, nil
end

function PugItemCreator_FormatChance(chance)
    chance = tonumber(chance) or 0
    if math.floor(chance) == chance then
        return ("%d%%"):format(chance)
    end
    return ("%.1f%%"):format(chance)
end

function PugItemCreator_BuildChanceOptions(useOx, onlyChance)
    local cfg = PugItemCreator_GetConfig()
    local options = {}
    for _, chance in ipairs(cfg.mysteryBox.chancePresets or {}) do
        if not onlyChance or math.abs(chance - onlyChance) < 0.001 then
            local label = PugItemCreator_FormatChance(chance)
            if useOx then
                options[#options + 1] = { value = tostring(chance), label = label }
            else
                options[#options + 1] = { value = tostring(chance), text = label }
            end
        end
    end
    return options
end

function PugItemCreator_ChanceAllowed(chance, presets)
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

function PugItemCreator_NormalizeClientItemType(itemType)
    itemType = tostring(itemType or "food"):lower()
    if itemType == "nonfood" or itemType == "non-food" or itemType == "nonefood" or itemType == "non_food" or itemType == "neither" then
        return "neither"
    end
    if itemType == "mystery" or itemType == "mystery_box" or itemType == "mystery-box" or itemType == "mysterybox" then
        return "mysterybox"
    end
    return "food"
end

function PugItemCreator_DecodeTable(value, fallback)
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

function PugItemCreator_RecipeOutputItem(recipe)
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

function PugItemCreator_AddCraftedRewardItem(items, seen, createdTypes, itemName, label)
    itemName = tostring(itemName or ""):lower()
    if itemName == "" or seen[itemName] then
        return
    end

    local knownType = createdTypes and createdTypes[itemName]
    if knownType == "neither" or knownType == "mysterybox" then
        return
    end

    seen[itemName] = true
    items[#items + 1] = {
        item = itemName,
        label = label or GetItemsInformation(itemName) or itemName,
    }
end

function PugItemCreator_ScanCraftedItems(cookstations, createdTypes, items, seen)
    if type(cookstations) ~= "table" then
        return
    end

    if cookstations.CookStationData or cookstations["CookStationData"] then
        cookstations = { cookstations }
    end

    for _, station in pairs(cookstations) do
        if type(station) == "table" then
            local stationData = PugItemCreator_DecodeTable(station.CookStationData or station["CookStationData"], {})
            for _, recipe in pairs(stationData) do
                if type(recipe) == "table" then
                    local itemName = PugItemCreator_RecipeOutputItem(recipe)
                    local label = recipe.Label or recipe.label or recipe.ItemLabel or recipe.itemLabel
                    PugItemCreator_AddCraftedRewardItem(items, seen, createdTypes, itemName, label)
                end
            end
        end
    end
end

function PugItemCreator_GetCreatedItemTypes(job)
    local data = PugItemCreator_AwaitBusinessData(5000)
    local jobLower = tostring(job or ""):lower()
    local types = {}

    if not data or data == false then
        return types
    end

    for _, business in pairs(data) do
        if tostring(business.job or ""):lower() == jobLower then
            local createdItems = PugItemCreator_DecodeTable(business.createditems or business["createditems"], {})
            if type(createdItems) == "table" then
                for _, itemInfo in pairs(createdItems) do
                    if type(itemInfo) == "table" and itemInfo.Item then
                        types[tostring(itemInfo.Item):lower()] = PugItemCreator_NormalizeClientItemType(itemInfo.Type)
                    end
                end
            end
            break
        end
    end

    return types
end

function PugItemCreator_GetCraftedItemsForBusiness(job, fallbackCookstations)
    local cookstations, err = PugItemCreator_GetCookstationsForBusiness(job)
    if not cookstations and not fallbackCookstations then
        return nil, err
    end

    local createdTypes = PugItemCreator_GetCreatedItemTypes(job)
    local seen, items = {}, {}
    PugItemCreator_ScanCraftedItems(cookstations, createdTypes, items, seen)
    PugItemCreator_ScanCraftedItems(fallbackCookstations, createdTypes, items, seen)

    table.sort(items, function(a, b)
        return tostring(a.label or a.item or ""):lower() < tostring(b.label or b.item or ""):lower()
    end)

    return items, nil
end

function PugItemCreator_BuildCraftedItemOptions(items, used, useOx)
    local options = {}
    for _, data in ipairs(items or {}) do
        local itemName = tostring(data.item or ""):lower()
        if itemName ~= "" and (not used or not used[itemName]) then
            local display = ("%s (%s)"):format(data.label or itemName, itemName)
            if useOx then
                options[#options + 1] = { value = itemName, label = display }
            else
                options[#options + 1] = { value = itemName, text = display }
            end
        end
    end
    return options
end

function PugItemCreator_FindCraftedItemLabel(items, itemName)
    itemName = tostring(itemName or ""):lower()
    for _, data in ipairs(items or {}) do
        if tostring(data.item or ""):lower() == itemName then
            return data.label or itemName
        end
    end
    return itemName
end

function PugItemCreator_SelectMysteryRewards(job, useOx, fallbackCookstations)
    local cfg = PugItemCreator_GetConfig()
    local minimumRewardCount = tonumber(cfg.mysteryBox.rewardItems) or 3
    local rareChance = tonumber(cfg.mysteryBox.requireRareChance) or 0.5
    local craftedItems, err = PugItemCreator_GetCraftedItemsForBusiness(job, fallbackCookstations)
    if not craftedItems then
        return nil, err or "Failed to load crafting station items."
    end

    local itemOptions = PugItemCreator_BuildCraftedItemOptions(craftedItems, nil, true)
    local maxRewardCount = math.max(minimumRewardCount, #itemOptions)
    local chanceOptions = PugItemCreator_BuildChanceOptions(true)
    if #chanceOptions == 0 then
        return nil, "Mystery box chance presets are not configured."
    end

    local result = PugOpenBusinessItemIngredients({
        type = "showItemIngredients",
        action = "open",
        mode = "mysteryRewards",
        title = "Choose Mystery Rewards",
        business = job,
        itemName = "mystery_box",
        itemLabel = ("Pick at least %d crafted items - one %s required"):format(minimumRewardCount, PugItemCreator_FormatChance(rareChance)),
        ingredients = itemOptions,
        minIngredients = minimumRewardCount,
        maxIngredients = maxRewardCount,
        chanceOptions = chanceOptions,
        requiredChance = rareChance,
    })

    if not result then
        return nil, "cancelled"
    end

    local rewards, used = {}, {}
    local hasRare = false
    local totalChance = 0.0
    for _, reward in ipairs(result.rewards or result.ingredients or {}) do
        if type(reward) == "table" then
            local itemName = tostring(reward.item or reward.Item or ""):lower()
            local chance = tonumber(reward.chance or reward.Chance)
            if itemName ~= "" and chance and not used[itemName] then
                if not PugItemCreator_ChanceAllowed(chance, cfg.mysteryBox.chancePresets) then
                    return nil, "Mystery reward chance must use a configured preset."
                end
                used[itemName] = true
                if math.abs(chance - rareChance) < 0.001 then
                    hasRare = true
                end
                totalChance = totalChance + chance
                rewards[#rewards + 1] = {
                    item = itemName,
                    label = PugItemCreator_FindCraftedItemLabel(craftedItems, itemName),
                    chance = chance,
                }
            end
        end
    end

    if #rewards < minimumRewardCount then
        return nil, ("Mystery boxes require at least %d reward items."):format(minimumRewardCount)
    end

    if not hasRare then
        return nil, ("One mystery reward must use the %s chance."):format(PugItemCreator_FormatChance(rareChance))
    end
    if totalChance > 100.0 then
        return nil, "Mystery reward chances cannot total over 100%."
    end

    return rewards, nil
end

function PugItemCreator_SelectMysteryGuaranteedItems(job, useOx, fallbackCookstations)
    local cfg = PugItemCreator_GetConfig()
    local requiredCount = tonumber(cfg.mysteryBox.requiredIngredients) or 3
    local craftedItems, err = PugItemCreator_GetCraftedItemsForBusiness(job, fallbackCookstations)
    if not craftedItems then
        return nil, err or "Failed to load crafting station items."
    end

    local itemOptions = PugItemCreator_BuildCraftedItemOptions(craftedItems, nil, true)
    local result = PugOpenBusinessItemIngredients({
        type = "showItemIngredients",
        action = "open",
        mode = "mysteryGuaranteed",
        title = "Choose Guaranteed Items",
        business = job,
        itemName = "mystery_box",
        itemLabel = ("Pick %d always included"):format(requiredCount),
        ingredients = itemOptions,
        minIngredients = requiredCount,
        maxIngredients = requiredCount,
    })

    if not result then
        return nil, "cancelled"
    end

    local guaranteed, used = {}, {}
    for _, entry in ipairs(result.items or result.ingredients or {}) do
        if type(entry) == "table" then
            local itemName = tostring(entry.item or entry.Item or ""):lower()
            if itemName ~= "" and not used[itemName] then
                used[itemName] = true
                guaranteed[#guaranteed + 1] = {
                    item = itemName,
                    label = PugItemCreator_FindCraftedItemLabel(craftedItems, itemName),
                    amount = 1,
                }
            end
        end
    end

    if #guaranteed ~= requiredCount then
        return nil, ("Mystery boxes require exactly %d guaranteed items."):format(requiredCount)
    end

    return guaranteed, nil
end

RegisterNetEvent("Pug:client:CreateAllTargetsitems", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "items",
        data = Data,
        store = ItemsTargets,
        event = "Pug:Client:DoBusinessItemsLogic",
        icon = "fa-solid fa-folder-plus",
        label = Config.LangT["CreateItem"],
    })
end)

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

function PugItemCreator_AnimationLabel(key, option)
    if type(option) == "table" and option.Label and tostring(option.Label) ~= "" then
        return tostring(option.Label)
    end

    local label = tostring(key or ""):gsub("[_%-%s]+", " ")
    label = label:gsub("(%S+)", function(word)
        return word:sub(1, 1):upper() .. word:sub(2):lower()
    end)
    return label ~= "" and label or tostring(key or "")
end

RegisterNetEvent("Pug:Client:DoBusinessItemsLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
    local Info = Data.args.Info

    if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
        if Config.HavePlayersWalkToTarget then
            TaskGoStraightToCoord(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 20000, 40000.0, 0.5)
            local Count = 0
            while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do
                Count = Count + 1
                Wait(500)
                if Count >= 4 then
                    return
                end
            end
            PugTargets_ApplyHeading(Info)
        else
            SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
            SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
        end
    end

    if Info.Animation ~= nil then
        if not Info.Animation.IsScenario then
            loadAnimDict(Info.Animation.AnimDict)
            PlayAnimation(Info.Animation.AnimDict, Info.Animation.AnimAction)
        else
            ClearPedTasksImmediately(PlayerPedId())
            DestroyAllProps()
            TaskStartScenarioInPlace(PlayerPedId(), Info.Animation.AnimDict, 0, false)
        end
    end

    local cfg = PugItemCreator_GetConfig()
    if not cfg.ingredients or next(cfg.ingredients) == nil then
        BusinessNotify("Item creator ingredients are not configured. Please set Config.ItemCreator.Ingredients.", "error")
        ClearPedTasksImmediately(PlayerPedId())
        DestroyAllProps()
        return
    end

    local animationOptions = {}
    for key, option in pairs(Config.ItemconsumerAnimation) do
        local nice = PugItemCreator_AnimationLabel(key, option)
        if Config.Input == "ox_lib" then
            table.insert(animationOptions, { value = key, label = nice })
        else
            table.insert(animationOptions, { value = key, text = nice })
        end
    end

    local itemTypeOptions
    if Config.Input == "ox_lib" then
        itemTypeOptions = {
            { value = "food", label = "Food / Drink" },
            { value = "nonfood", label = "Non-Food" },
            { value = "mysterybox", label = "Mystery Box" },
        }
    else
        itemTypeOptions = {
            { value = "food", text = "Food / Drink" },
            { value = "nonfood", text = "Non-Food" },
            { value = "mysterybox", text = "Mystery Box" },
        }
    end

    local function cleanup()
        ClearPedTasksImmediately(PlayerPedId())
        DestroyAllProps()
    end

    if Config.Input == "ox_lib" then
        local benchOptions, benchMap, benchErr = PugItemCreator_BuildCookstationOptions(Info.Business, true)
        if not benchOptions or #benchOptions == 0 then
            cleanup()
            BusinessNotify("No crafting benches found for this business. Create a crafting bench first.", "error")
            return
        end

        local input = PugOpenBusinessItemCreator({
            type = "showItemCreator",
            action = "open",
            business = Info.Business,
            title = Config.LangT["CreateNewItem"],
            requireImage = not Config.DontRequireURLImages,
            itemTypes = itemTypeOptions,
            benches = benchOptions,
            animations = animationOptions,
            labels = {
                name = Config.LangT["ItemName"],
                label = Config.LangT["ItemLabel"],
                description = Config.LangT["ItemDescription"],
                itemType = "Item Type",
                bench = "Crafting Bench",
                url = Config.LangT["ItemPNG"],
                animation = Config.LangT["ItemAnimation"],
                weight = Config.LangT["ItemWeight"],
                unique = Config.LangT["Unique"],
                confirm = "Continue",
                cancel = "Cancel",
            },
        })
        if not input then
            cleanup()
            return
        end

        local itemNameRaw = input.name
        local ItemName = tostring(string.lower(itemNameRaw or ""))
        if ItemName == "" then
            cleanup()
            BusinessNotify(Config.LangT["MissingItemName"], "error")
            return
        end
        if string.match(ItemName, "%s") then
            cleanup()
            BusinessNotify(Config.LangT["NoSpaces"], "error")
            return
        end
        ItemName = PugItemCreator_ApplyBusinessSuffix(ItemName, Info.Business)
        if ItemName == "" then
            cleanup()
            BusinessNotify(Config.LangT["MissingItemName"], "error")
            return
        end

        local ItemLabel = tostring(input.label or "")
        if ItemLabel == "" then
            cleanup()
            BusinessNotify(Config.LangT["MissingItemLabel"], "error")
            return
        end

        local Description = tostring(input.description or "")
        if Description == "" then
            cleanup()
            BusinessNotify(Config.LangT["MissingDescription"], "error")
            return
        end

        local ItemType = tostring(input.itemType or "food"):lower()
        if ItemType == "non-food" then
            ItemType = "nonfood"
        end
        if ItemType ~= "food" and ItemType ~= "nonfood" and ItemType ~= "mysterybox" then
            ItemType = "food"
        end

        local benchKey = tostring(input.bench or "")
        local bench = benchMap[benchKey]
        if not bench or type(bench.Target) ~= "table" or bench.Target.x == nil or bench.Target.y == nil or bench.Target.z == nil then
            cleanup()
            BusinessNotify("Invalid crafting bench selected.", "error")
            return
        end
        local BenchTarget = bench.Target

        local UrlLink = " "
        if not Config.DontRequireURLImages then
            UrlLink = tostring(input.url or "")
            local okUrl, urlErr = PugItemCreator_ValidateImageUrl(UrlLink)
            if not okUrl then
                cleanup()
                BusinessNotify(urlErr or Config.LangT["NeedsToBePNG"], "error")
                return
            end
        end

        local Animation = tostring(input.animation or "")
        if Animation == "" and ItemType == "food" then
            cleanup()
            BusinessNotify(Config.LangT["MissingAnimationInput"], "error")
            return
        end
        if Animation == "" then
            Animation = "none"
        end

        local Weight = tonumber(input.weight) or 0
        local Unique = input.unique == true

        local mysteryRewards = nil
        local mysteryGuaranteed = nil
        if ItemType == "mysterybox" then
            local rewardErr
            mysteryRewards, rewardErr = PugItemCreator_SelectMysteryRewards(Info.Business, true, bench)
            if not mysteryRewards then
                cleanup()
                if rewardErr and rewardErr ~= "cancelled" then
                    BusinessNotify(rewardErr, "error")
                end
                return
            end

            local guaranteedErr
            mysteryGuaranteed, guaranteedErr = PugItemCreator_SelectMysteryGuaranteedItems(Info.Business, true, bench)
            if not mysteryGuaranteed then
                cleanup()
                if guaranteedErr and guaranteedErr ~= "cancelled" then
                    BusinessNotify(guaranteedErr, "error")
                end
                return
            end
        end

        local ingredientOpts = nil
        if ItemType == "nonfood" then
            ingredientOpts = {
                minIngredients = cfg.nonFood.minIngredients,
                maxIngredients = cfg.nonFood.maxIngredients,
            }
        end
        ingredientOpts = ingredientOpts or {}
        ingredientOpts.business = Info.Business
        ingredientOpts.itemName = ItemName
        ingredientOpts.itemLabel = ItemLabel

        local ingredients = mysteryGuaranteed
        if ItemType ~= "mysterybox" then
            local err
            ingredients, err = PugItemCreator_SelectIngredients(true, ingredientOpts)
            if not ingredients then
                cleanup()
                if err and err ~= "cancelled" then
                    BusinessNotify(err, "error")
                end
                return
            end
        end

        local totals = PugItemCreator_CalcTotals(ingredients)
        if ItemType == "food" then
            BusinessNotify(("Totals: Hunger +%d | Water +%d | Health +%d | Armor +%d | Stress -%d"):format(
                totals.hunger, totals.water, totals.health, totals.armor, totals.stress
            ), "primary")
        elseif ItemType == "mysterybox" then
            BusinessNotify("Mystery box rewards and recipe selected.", "primary")
        else
            BusinessNotify("Non-food recipe selected.", "primary")
        end

        local ItemInfo = {
            Item = ItemName,
            Label = ItemLabel,
            Description = Description,
            Image = UrlLink,
            Type = ItemType == "nonfood" and "neither" or ItemType,
            Job = Info.Business,
            CookStationTarget = BenchTarget,
            CookStationEntryIndex = PugTargets_EntryIndex(bench),
            Ingredients = ingredients,
            MysteryBox = mysteryRewards and { Rewards = mysteryRewards, Guaranteed = mysteryGuaranteed } or nil,
            IncreaseStress = totals.stress,
            Animation = Animation,
            Weight = Weight,
            Unique = Unique,
        }

        TriggerServerEvent("Pug:server:CreateNewServerItem", ItemInfo)
        cleanup()
        return
    end

    local benchOptions, benchMap, benchErr = PugItemCreator_BuildCookstationOptions(Info.Business, false)
    if not benchOptions or #benchOptions == 0 then
        cleanup()
        BusinessNotify("No crafting benches found for this business. Create a crafting bench first.", "error")
        return
    end

    local inputCfg = { inputs = {} }

    inputCfg.inputs[#inputCfg.inputs + 1] = { text = Config.LangT["ItemName"], name = "name", type = "text", isRequired = true }
    inputCfg.inputs[#inputCfg.inputs + 1] = { text = Config.LangT["ItemLabel"], name = "label", type = "text", isRequired = true }
    inputCfg.inputs[#inputCfg.inputs + 1] = { text = Config.LangT["ItemDescription"], name = "description", type = "text", isRequired = true }
    inputCfg.inputs[#inputCfg.inputs + 1] = { text = "Item Type", name = "itemType", type = "select", options = itemTypeOptions, isRequired = true }

    inputCfg.inputs[#inputCfg.inputs + 1] = { text = "Crafting Bench", name = "bench", type = "select", options = benchOptions, isRequired = true }

    if not Config.DontRequireURLImages then
        inputCfg.inputs[#inputCfg.inputs + 1] = { text = Config.LangT["ItemPNG"], name = "url", type = "text", isRequired = true }
    end

    inputCfg.inputs[#inputCfg.inputs + 1] = {
        text = Config.LangT["ItemAnimation"],
        name = "animation",
        type = "select",
        options = animationOptions,
        isRequired = false
    }

    inputCfg.inputs[#inputCfg.inputs + 1] = { text = Config.LangT["ItemWeight"], name = "weight", type = "number", isRequired = true }
    inputCfg.inputs[#inputCfg.inputs + 1] = {
        text = Config.LangT["Unique"],
        name = "unique",
        type = "checkbox",
        options = { { value = "unique", text = "Unique" } },
        isRequired = true
    }

    local input = PugTargets_ShowInput({
        header = Config.LangT["CreateNewItem"],
        submitText = "Submit",
        inputs = inputCfg.inputs
    })

    Wait(200)

    if not input then
        cleanup()
        return
    end

    local ItemName = tostring(string.lower(input.name or ""))
    if ItemName == "" then
        cleanup()
        BusinessNotify(Config.LangT["MissingItemName"], "error")
        return
    end
    if string.match(ItemName, " ") then
        cleanup()
        BusinessNotify(Config.LangT["NoSpaces"], "error")
        return
    end
    ItemName = PugItemCreator_ApplyBusinessSuffix(ItemName, Info.Business)
    if ItemName == "" then
        cleanup()
        BusinessNotify(Config.LangT["MissingItemName"], "error")
        return
    end

    local ItemLabel = tostring(input.label or "")
    if ItemLabel == "" then
        cleanup()
        BusinessNotify(Config.LangT["MissingItemLabel"], "error")
        return
    end

    local Description = tostring(input.description or "")
    if Description == "" then
        cleanup()
        BusinessNotify(Config.LangT["MissingDescription"], "error")
        return
    end

    local ItemType = tostring(input.itemType or "food"):lower()
    if ItemType == "non-food" then
        ItemType = "nonfood"
    end
    if ItemType ~= "food" and ItemType ~= "nonfood" and ItemType ~= "mysterybox" then
        ItemType = "food"
    end

    local benchKey = tostring(input.bench or "")
    local bench = benchMap[benchKey]
    if not bench or type(bench.Target) ~= "table" or bench.Target.x == nil or bench.Target.y == nil or bench.Target.z == nil then
        cleanup()
        BusinessNotify("Invalid crafting bench selected.", "error")
        return
    end
    local BenchTarget = bench.Target

    local UrlLink = " "
    if not Config.DontRequireURLImages then
        UrlLink = tostring(input.url or "")
        local okUrl, urlErr = PugItemCreator_ValidateImageUrl(UrlLink)
        if not okUrl then
            cleanup()
            BusinessNotify(urlErr or Config.LangT["NeedsToBePNG"], "error")
            return
        end
    end

    local Animation = input.animation
    if not Animation and ItemType == "food" then
        cleanup()
        BusinessNotify(Config.LangT["MissingAnimationInput"], "error")
        return
    end
    Animation = Animation or "none"

    local Weight = tonumber(input.weight) or 0
    local Unique = input.unique

    local useOxIngredients = tostring(Config.Input or ""):lower() == "ox_lib" and (lib and lib.inputDialog)
    local mysteryRewards = nil
    local mysteryGuaranteed = nil
    if ItemType == "mysterybox" then
        local rewardErr
        mysteryRewards, rewardErr = PugItemCreator_SelectMysteryRewards(Info.Business, useOxIngredients, bench)
        if not mysteryRewards then
            cleanup()
            if rewardErr and rewardErr ~= "cancelled" then
                BusinessNotify(rewardErr, "error")
            end
            return
        end

        local guaranteedErr
        mysteryGuaranteed, guaranteedErr = PugItemCreator_SelectMysteryGuaranteedItems(Info.Business, useOxIngredients, bench)
        if not mysteryGuaranteed then
            cleanup()
            if guaranteedErr and guaranteedErr ~= "cancelled" then
                BusinessNotify(guaranteedErr, "error")
            end
            return
        end
    end

    local ingredientOpts = nil
    if ItemType == "nonfood" then
        ingredientOpts = {
            minIngredients = cfg.nonFood.minIngredients,
            maxIngredients = cfg.nonFood.maxIngredients,
        }
    end
    ingredientOpts = ingredientOpts or {}
    ingredientOpts.business = Info.Business
    ingredientOpts.itemName = ItemName
    ingredientOpts.itemLabel = ItemLabel

    local ingredients = mysteryGuaranteed
    if ItemType ~= "mysterybox" then
        local err
        ingredients, err = PugItemCreator_SelectIngredients(useOxIngredients, ingredientOpts)
        if not ingredients then
            cleanup()
            if err and err ~= "cancelled" then
                BusinessNotify(err, "error")
            end
            return
        end
    end

    local totals = PugItemCreator_CalcTotals(ingredients)
    if ItemType == "food" then
        BusinessNotify(("Totals: Hunger +%d | Water +%d | Health +%d | Armor +%d | Stress -%d"):format(
            totals.hunger, totals.water, totals.health, totals.armor, totals.stress
        ), "primary")
    elseif ItemType == "mysterybox" then
        BusinessNotify("Mystery box rewards and recipe selected.", "primary")
    else
        BusinessNotify("Non-food recipe selected.", "primary")
    end

    local ItemInfo = {
        Item = ItemName,
        Label = ItemLabel,
        Description = Description,
        Image = UrlLink,
        Type = ItemType == "nonfood" and "neither" or ItemType,
        Job = Info.Business,
        CookStationTarget = BenchTarget,
        CookStationEntryIndex = PugTargets_EntryIndex(bench),
        Ingredients = ingredients,
        MysteryBox = mysteryRewards and { Rewards = mysteryRewards, Guaranteed = mysteryGuaranteed } or nil,
        IncreaseStress = totals.stress,
        Animation = Animation,
        Weight = Weight,
        Unique = Unique,
    }

    TriggerServerEvent("Pug:server:CreateNewServerItem", ItemInfo)
    cleanup()
end)


------------------------------

---------- [CAR GARAGES] ----------
local function CloseMenuFull()
    if Framework == "QBCore" and Config.Menu == "qb-menu" then
        exports[Config.Menu]:closeMenu()
    end
end

local function EnumerateEntitiesWithinDistance(entities, isPlayerEntities, coords, maxDistance)
	local nearbyEntities = {}
	if coords then
		coords = vector3(coords.x, coords.y, coords.z)
	else
		local playerPed = PlayerPedId()
		coords = GetEntityCoords(playerPed)
	end
	for k, entity in pairs(entities) do
		local distance = #(coords - GetEntityCoords(entity))
		if distance <= maxDistance then
			nearbyEntities[#nearbyEntities+1] = isPlayerEntities and k or entity
		end
	end
	return nearbyEntities
end

local function GetVehiclesInArea(coords, maxDistance)
	return EnumerateEntitiesWithinDistance(GetGamePool('CVehicle'), false, coords, maxDistance) 
end

local function IsSpawnPointClear(coords, maxDistance)
	return #GetVehiclesInArea(coords, maxDistance) == 0 
end
local function SetVehicleFuel(Veh, Amount)
	if GetResourceState("ox_fuel") == 'started' then
		Entity(Veh).state.fuel = Amount
	elseif GetResourceState("LegacyFuel") == 'started' then
		exports["LegacyFuel"]:SetFuel(Veh, Amount)
	elseif GetResourceState("cdn-fuel") == 'started' then
		exports["cdn-fuel"]:SetFuel(Veh, Amount)
	elseif GetResourceState("ps-fuel") == 'started' then
		exports["ps-fuel"]:SetFuel(Veh, Amount)
	elseif GetResourceState("lj-fuel") == 'started' then
		exports["lj-fuel"]:SetFuel(Veh, Amount)
	elseif GetResourceState("ox_fuel") == 'started' then
		Entity(Veh).state.fuel = Amount
	elseif GetResourceState("okokGasStation") == 'started' then
		exports['okokGasStation']:SetFuel(Veh, Amount)
	else
		SetVehicleFuelLevel(Veh, Amount or 100.0)
	end
end

local function PugGarageBool(value)
	if value == true then return true end
	local str = tostring(value or ""):lower()
	return str == "true" or str == "1" or str == "yes" or str == "on"
end

local function PugGarageVehicleList(menuOption)
	if type(menuOption) == "table" then
		return menuOption
	end
	if menuOption == nil or tostring(menuOption) == "" then
		return {}
	end
	return { menuOption }
end

local function PugGarageSettings(info)
	info = type(info) == "table" and info or {}
	local raw = type(info.GarageSettings) == "table" and info.GarageSettings or {}
	local livery = tonumber(raw.Livery or raw.livery or info.Livery)
	return {
		MaxPerformance = PugGarageBool(raw.MaxPerformance or raw.maxPerformance or info.MaxPerformance),
		MaxCosmetics = PugGarageBool(raw.MaxCosmetics or raw.maxCosmetics or raw.MaxCosmetic or raw.maxCosmetic or info.MaxCosmetics or info.MaxCosmetic),
		BulletproofTires = PugGarageBool(raw.BulletproofTires or raw.bulletproofTires or info.BulletproofTires),
		AllExtras = PugGarageBool(raw.AllExtras or raw.allExtras or info.AllExtras),
		WarpToVehicle = PugGarageBool(raw.WarpToVehicle or raw.warpToVehicle or info.WarpToVehicle),
		Livery = livery and livery >= 0 and math.floor(livery) or nil,
	}
end

local function PugSetMaxVehicleMod(veh, modType)
	local count = GetNumVehicleMods(veh, modType)
	if count and count > 0 then
		SetVehicleMod(veh, modType, count - 1, false)
	end
end

function PugApplyMaxGarageCosmetics(veh)
	local cosmeticMods = {
		0,  -- spoiler
		1,  -- front bumper
		2,  -- rear bumper
		3,  -- side skirt
		4,  -- exhaust
		5,  -- frame
		6,  -- grille
		7,  -- hood
		8,  -- fender
		9,  -- right fender
		10, -- roof
		23, -- front wheels
		24, -- rear wheels / bike back wheel
		25, -- plate holder
		26, -- vanity plates
		27, -- trim
		28, -- ornaments
		29, -- dashboard
		30, -- dial
		31, -- door speakers
		32, -- seats
		33, -- steering wheel
		34, -- shifter
		35, -- plaques
		36, -- speakers
		37, -- trunk
		38, -- hydraulics
		39, -- engine block
		40, -- air filter
		41, -- struts
		42, -- arch cover
		43, -- aerials
		44, -- trim
		45, -- tank
		46, -- windows
	}

	for _, modType in ipairs(cosmeticMods) do
		PugSetMaxVehicleMod(veh, modType)
	end

	ToggleVehicleMod(veh, 22, true) -- xenon lights

	local liveryCount = GetVehicleLiveryCount(veh)
	if liveryCount and liveryCount > 0 then
		SetVehicleLivery(veh, liveryCount - 1)
	end

	local modLiveryCount = GetNumVehicleMods(veh, 48)
	if modLiveryCount and modLiveryCount > 0 then
		SetVehicleMod(veh, 48, modLiveryCount - 1, false)
	end
end

local function PugApplyGarageVehicleSettings(veh, info)
	if not veh or veh == 0 or not DoesEntityExist(veh) then return end
	local settings = PugGarageSettings(info or {})

	SetVehicleModKit(veh, 0)

	if settings.MaxPerformance then
		PugSetMaxVehicleMod(veh, 11) -- engine
		PugSetMaxVehicleMod(veh, 12) -- brakes
		PugSetMaxVehicleMod(veh, 13) -- transmission
		PugSetMaxVehicleMod(veh, 15) -- suspension
		PugSetMaxVehicleMod(veh, 16) -- armor
		ToggleVehicleMod(veh, 18, true) -- turbo
	end

	if settings.MaxCosmetics then
		PugApplyMaxGarageCosmetics(veh)
	end

	if settings.BulletproofTires then
		SetVehicleTyresCanBurst(veh, false)
	end

	if settings.AllExtras then
		for extra = 0, 20 do
			if DoesExtraExist(veh, extra) then
				SetVehicleExtra(veh, extra, false)
			end
		end
	end

	if settings.Livery ~= nil then
		local liveryCount = GetVehicleLiveryCount(veh)
		if liveryCount and liveryCount > 0 and settings.Livery < liveryCount then
			SetVehicleLivery(veh, settings.Livery)
		end
		local modLiveryCount = GetNumVehicleMods(veh, 48)
		if modLiveryCount and modLiveryCount > 0 and settings.Livery < modLiveryCount then
			SetVehicleMod(veh, 48, settings.Livery, false)
		end
	end
end

local function PugWarpIntoGarageVehicle(veh, info)
	if not veh or veh == 0 or not DoesEntityExist(veh) then return end
	local settings = PugGarageSettings(info or {})
	if settings.WarpToVehicle then
		TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)
	end
end

local function PugSpawnVehicle(model, cb, coords, isnetworked, teleportInto)
	ClearPedTasksImmediately(PlayerPedId())
	DestroyAllProps()
    local ped = PlayerPedId()
    model = type(model) == 'string' and GetHashKey(model) or model
    if not IsModelInCdimage(model) then return end
    if coords then
        coords = type(coords) == 'table' and vec3(coords.x, coords.y, coords.z) or coords
    else
        coords = GetEntityCoords(ped)
    end
    isnetworked = true
    LoadModel(model)
    local veh = CreateVehicle(model, coords.x, coords.y, coords.z, coords.w, isnetworked, false)
    local netid = NetworkGetNetworkIdFromEntity(veh)
    SetVehicleHasBeenOwnedByPlayer(veh, true)
    SetNetworkIdCanMigrate(netid, true)
    SetVehicleNeedsToBeHotwired(veh, false)
    SetVehRadioStation(veh, 'OFF')
	SetVehicleFuel(veh, 100.0)
    SetModelAsNoLongerNeeded(model)
    if cb then cb(veh) end
end
RegisterNetEvent("Pug:client:RemoveAllJobFeatures", function(Job, Silent)
	local jobKey = tostring(Job or ""):lower()
	local targets = {
		RegisterTargets,
		TrashCanTargets,
		TrayTargets,
		StorageTargets,
		SeatsTargets,
		DutyTargets,
		BossMenuTargets,
		LockerTargets,
		CookStationTargets,
		AnimationTargets,
		SupplyTargets,
		ItemsTargets,
		GarageTargets,
		ClothingTargets,
		BuyBusinessTargets,
		StockingTargets,
		OrderTargets,
		CustomerOrderTargets,
		NPCOrderTargets,
		ElevatorTargets,
		ApplicationTargets,
		MenuimageTargets,
		AdvertiseBoardTargets,
	}
	
	for _, targetTable in ipairs(targets) do
		PugTargets_ClearByJob(targetTable, Job)
		PugTargets_Yield(1)
	end

	PugCookStation_ClearPresetPropsByJob(Job)

	if ElevatorCacheByJob[jobKey] then ElevatorCacheByJob[jobKey] = nil end

	for orderId, pickup in pairs(BusinessOrderPickups) do
		if type(pickup) == "table" and tostring(pickup.business or ""):lower() == jobKey then
			PugOrdersCleanupPickup(orderId)
			PugTargets_Yield(1)
		end
	end
	
	
	for blipJob, blip in pairs(BusinesBlips) do
		if tostring(blipJob):lower() == jobKey then
			if DoesBlipExist(blip) then RemoveBlip(blip) end
			BusinesBlips[blipJob] = nil
			PugTargets_Yield(1)
		end
	end

	for k, v in pairs(PropPlacements) do
		if type(v) == "string" then
			local success, Decoded = pcall(function() return json.decode(v) end)
			if success and Decoded then
				if tostring(Decoded.Business or ""):lower() == jobKey then
					PugTargets_DeleteEntity(Decoded.Spawned)
					PropPlacements[k] = nil
				end
				PugTargets_Yield(3)
			end
		elseif tostring(v.Business or ""):lower() == jobKey then
			PugTargets_DeleteEntity(v.Spawned)
			PropPlacements[k] = nil
			PugTargets_Yield(1)
		end
	end

	for k, v in pairs(PedPlacements) do
		if type(v) == "string" then
			local success, Decoded = pcall(function() return json.decode(v) end)
			if success and Decoded then
				if tostring(Decoded.job or Decoded.Business or ""):lower() == jobKey then
					PugTargets_DeleteEntity(Decoded.ped)
					PedPlacements[k] = nil
				end
				PugTargets_Yield(3)
			end
		elseif tostring(v.job or v.Business or ""):lower() == jobKey then
			PugTargets_DeleteEntity(v.ped)
			PedPlacements[k] = nil
			PugTargets_Yield(1)
		end
	end

	for k, v in pairs(ZoneLocations) do
		if type(v) == "string" then
			local success, Decoded = pcall(function() return json.decode(v) end)
			if success and Decoded then
				if tostring(k):lower() == jobKey then
					PugTargets_RemoveBusinessZone(k)
				end
			end
		elseif tostring(k):lower() == jobKey then
			PugTargets_RemoveBusinessZone(k)
		end
	end

	for k, v in pairs(WhiteboardTexture) do
		if type(v) == "string" then
			local success, Decoded = pcall(function() return json.decode(v) end)
			if success and Decoded then
				if Decoded.Prop == Job then
					WhiteboardTexture[k] = nil
				end
				PugTargets_Yield(6)
			end
		elseif v.Prop == Job then
			WhiteboardTexture[k] = nil
			PugTargets_Yield(6)
		end
	end
	if not Silent then
		BusinessNotify("All job features for "..Job.." have been removed.", "success")
	end
end)

local SpawnedCar

function PugGarageHasActiveVehicle()
	if SpawnedCar and SpawnedCar ~= 0 and DoesEntityExist(SpawnedCar) then
		return true
	end

	SpawnedCar = false
	PugBusinessGarageSpawnedName = nil
	return false
end

function PugGarageTargetName(job, key)
	return tostring(job or "") .. tostring(key or "") .. "garage"
end

function PugGarageTargetHasActiveVehicle(job, key)
	return PugGarageHasActiveVehicle() and PugBusinessGarageSpawnedName == PugGarageTargetName(job, key)
end

function PugGarageCanSpawnVehicle(_, job, info, key)
	return not PugGarageTargetHasActiveVehicle(job, key)
end

function PugGarageCanReturnVehicle(_, job, info, key)
	return PugGarageTargetHasActiveVehicle(job, key)
end

RegisterNetEvent("Pug:client:CreateAllTargetsgarage", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "garage",
        data = Data,
        store = GarageTargets,
        event = "Pug:Client:DoBusinessGarageLogic",
        icon = "fa-solid fa-car",
        label = Config.LangT["BusinessGarage"],
		options = {
			{
				event = "Pug:Client:DoBusinessGarageLogic",
				icon = "fa-solid fa-car",
				label = Config.LangT["BusinessGarage"],
				canInteract = PugGarageCanSpawnVehicle,
			},
			{
				event = "Pug:Client:DoBusinessGarageReturnVehicle",
				icon = "fa-solid fa-warehouse",
				label = Config.LangT["PutVehicleAway"] or "Return Vehicle",
				canInteract = PugGarageCanReturnVehicle,
			},
		},
    })
end)
function GiveVehicleKeys(veh, Plate, VehicleSelected)
	if GetResourceState("MrNewbVehicleKeys") == 'started' then
		TriggerEvent(Config.VehilceKeysGivenToPlayerEvent, Plate)
	elseif GetResourceState("qs-vehiclekeys") == 'started' then
		exports['qs-vehiclekeys']:GiveKeys(Plate, VehicleSelected, true)
	elseif GetResourceState("ak47_vehiclekeys") == 'started' then
		exports['ak47_vehiclekeys']:GiveKey(Plate)
	else
		TriggerEvent(Config.VehilceKeysGivenToPlayerEvent, Plate)
	end
end

function PugGarageRemoveSpawnedVehicleKeys(veh)
	if not veh or veh == 0 or not DoesEntityExist(veh) then return end

	if GetResourceState("MrNewbVehicleKeys") == 'started' then
		-- vehicle: This would be the vehicle entity
		exports.MrNewbVehicleKeys:RemoveKeys(veh)
	elseif GetResourceState("ak47_vehiclekeys") == 'started' then
		local Plate = tostring(GetVehicleNumberPlateText(veh))
		exports['ak47_vehiclekeys']:RemoveKey(Plate)
	elseif GetResourceState("qs-vehiclekeys") == 'started' then
		local Plate = tostring(GetVehicleNumberPlateText(veh))
		local Model = GetDisplayNameFromVehicleModel(GetEntityModel(veh))
		exports['qs-vehiclekeys']:RemoveKeys(Plate, Model)
	end
end

function PugGarageDeleteSpawnedVehicle()
	if not PugGarageHasActiveVehicle() then return false end

	local veh = SpawnedCar
	local ped = PlayerPedId()
	if GetVehiclePedIsIn(ped, false) == veh then
		TaskLeaveVehicle(ped, veh, 16)
		Wait(750)
	end

	PugGarageRemoveSpawnedVehicleKeys(veh)
	TriggerEvent("Pug:client:PutFlatbedAwayCustomEvent")
	TriggerEvent("FullyDeleteBusinessEntity", veh)
	SpawnedCar = false
	PugBusinessGarageSpawnedName = nil
	return true
end

RegisterNetEvent("Pug:Client:DoBusinessDeleteVehicle", function()
	PugGarageDeleteSpawnedVehicle()
end)

RegisterNetEvent("Pug:Client:DoBusinessGarageReturnVehicle", function(Data)
	Data = PugTargets_NormalizeEventData(Data)
	local args = Data and Data.args or {}

	if not PugGarageHasActiveVehicle() or (PugBusinessGarageSpawnedName and args.Name and PugBusinessGarageSpawnedName ~= args.Name) then
		BusinessNotify("No active vehicle to return.", "error")
		return
	end

	if PugGarageDeleteSpawnedVehicle() then
		ClearPedTasksImmediately(PlayerPedId())
		DestroyAllProps()
		BusinessNotify("Vehicle returned.", "success")
	else
		BusinessNotify("No active vehicle to return.", "error")
	end
end)
RegisterNetEvent("Pug:Client:DoBusinessGarageLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
		if Config.HavePlayersWalkToTarget then
			TaskGoStraightToCoord(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 20000, 40000.0, 0.5)
			local Count = 0 
			while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do Count = Count + 1 Wait(500) if Count >= 4 then return end end
			PugTargets_ApplyHeading(Info)
		else
			SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
			SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
		end
	end
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			loadAnimDict(Info.Animation.AnimDict)
			PlayAnimation(Info.Animation.AnimDict, Info.Animation.AnimAction)
		else
			ClearPedTasksImmediately(PlayerPedId())
			DestroyAllProps()
			TaskStartScenarioInPlace(PlayerPedId(), Info.Animation.AnimDict, 0, false)
		end
	end
	local ItemOptions = {}
	local garageVehicles = PugGarageVehicleList(Info.MenuOption)
	if #garageVehicles < 1 then
		BusinessNotify(Config.LangT["HaveNotChosesVehicle"], "error")
		return
	end
	if Config.Input == "ox_lib" or Config.Input == "kl_lib" then
		for _, v in ipairs(garageVehicles) do
			table.insert(ItemOptions, { value = v, label = v })
		end
	else
		for _, v in ipairs(garageVehicles) do
			table.insert(ItemOptions, { value = v, text = v })
		end
	end
	if Config.Input == "ox_lib" then
		local Input = lib.inputDialog(Config.LangT["ChooseBusinessVehicle"], {
			{
				label = Config.LangT["SelectVehicle"],
				name = "vehicle",
				options = ItemOptions,
				type = "select",
			},
		})
		if Input then
			ClearPedTasksImmediately(PlayerPedId())
			DestroyAllProps()
			local VehicleSelected = tostring(Input[1])
			if not Input[1] then
				ClearPedTasksImmediately(PlayerPedId())
				DestroyAllProps()
				BusinessNotify(Config.LangT["HaveNotChosesVehicle"], "error")
				return
			end
			if IsSpawnPointClear(Info.CarCoods, 5.0) then
				if SpawnedCar then
					PugGarageDeleteSpawnedVehicle()
				end
				PugSpawnVehicle(VehicleSelected, function(veh)
					SpawnedCar = veh
					PugBusinessGarageSpawnedName = Data.args.Name
					SetEntityHeading(veh, Info.CarHeading)
					SetVehicleEngineOn(veh, false, false)
					SetVehicleOnGroundProperly(veh)
					SetVehicleNeedsToBeHotwired(veh, false)
					SetVehicleColours(veh, 0, 0)
					PugApplyGarageVehicleSettings(veh, Info)
					SetVehicleNumberPlateText(veh, Info.Business)
					SetVehicleFuelLevel(veh, 100.0)
					SetVehicleDoorsLocked(veh, 0)
					local plate = GetVehicleNumberPlateText(veh)
					if plate then
						GiveVehicleKeys(veh, string.gsub(plate, '^%s*(.-)%s*$', '%1'), VehicleSelected)
					else
						print("^1[ERROR]^0 Failed to get vehicle plate for vehicle:", veh)
					end
					PugWarpIntoGarageVehicle(veh, Info)
					
				end, Info.CarCoods, true)
			else
				ClearPedTasksImmediately(PlayerPedId())
				DestroyAllProps()
				BusinessNotify(Config.LangT["TheAreaIsNotClear"], "error")
			end
		else
			ClearPedTasksImmediately(PlayerPedId())
			DestroyAllProps()
			BusinessNotify(Config.LangT["MissingInput"], "error")
		end
	else
		local Input = PugTargets_ShowInput({
			header = Config.LangT["ChooseBusinessVehicle"],
			submitText = "Submit",
			inputs = { 
				{
					text = Config.LangT["SelectVehicle"],
					name = "vehicle",
					type = "select",
					options = ItemOptions,
					isRequired = true
				},
			}
		})
		if Input then
			ClearPedTasksImmediately(PlayerPedId())
			DestroyAllProps()
			local VehicleSelected = tostring(Input.vehicle)
			if not VehicleSelected then
				ClearPedTasksImmediately(PlayerPedId())
				DestroyAllProps()
				BusinessNotify(Config.LangT["HaveNotChosesVehicle"], "error")
				return
			end
			if IsSpawnPointClear(Info.CarCoods, 5.0) then
				if SpawnedCar then
					PugGarageDeleteSpawnedVehicle()
				end
				PugSpawnVehicle(VehicleSelected, function(veh)
					SpawnedCar = veh
					PugBusinessGarageSpawnedName = Data.args.Name
					SetEntityHeading(veh, Info.CarHeading)
					SetVehicleEngineOn(veh, false, false)
					SetVehicleOnGroundProperly(veh)
					SetVehicleNeedsToBeHotwired(veh, false)
					SetVehicleColours(veh, 0, 0)
					PugApplyGarageVehicleSettings(veh, Info)
					SetVehicleNumberPlateText(veh, Info.Business)
					SetVehicleFuelLevel(veh, 100.0)
					SetVehicleDoorsLocked(veh, 0)
					GiveVehicleKeys(veh, string.gsub(GetVehicleNumberPlateText(veh), '^%s*(.-)%s*$', '%1'), VehicleSelected)
					PugWarpIntoGarageVehicle(veh, Info)
				end, Info.CarCoods, true)
			else
				ClearPedTasksImmediately(PlayerPedId())
				DestroyAllProps()
				BusinessNotify(Config.LangT["TheAreaIsNotClear"], "error")
			end
		else
			ClearPedTasksImmediately(PlayerPedId())
			DestroyAllProps()
			BusinessNotify(Config.LangT["MissingInput"], "error")
		end
	end
	Wait(3000)
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			StopAnimTask(PlayerPedId(), Info.Animation.AnimDict, Info.Animation.AnimAction, 1.0)
		else
			ClearPedTasksImmediately(PlayerPedId())
		end
	end
	DestroyAllProps()
end)
------------------------------


local InAnimation
RegisterNetEvent("Pug:client:ClearPedTaskLoopCheck", function()
	if not InAnimation then
		BusinessNotify("[C] TO CANCEL EMOTE", 'success')
		InAnimation = true
		while InAnimation do
			Wait(1)
			if InAnimation then
									-- Z keys						-- C Key						-- X Key
				if IsControlJustPressed(0, 48) or IsControlJustPressed(0, 26) or IsControlJustPressed(0, 73) then
					if Config.InventoryType == "qs-inventory" then
						ClearPedTasksImmediately(PlayerPedId())
					else
						ClearPedTasks(PlayerPedId())
					end
					DestroyAllProps()
					PugSeat_Release(true)
					InAnimation = false
					break
				end
			else
				break
			end
		end
	else
		InAnimation = false
	end
end)


-- 2.0 UPDATE
---------- [CLOTHING] ----------
RegisterNetEvent("Pug:client:CreateAllTargetsclothing", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "clothing",
        data = Data,
        store = ClothingTargets,
        event = "Pug:Client:DoBusinessClothingLogic",
        icon = "fa-solid fa-clipboard",
        label = Config.LangT["ChangeClothes"],
    })
end)
RegisterNetEvent("Pug:Client:DoBusinessClothingLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	local TargetName = Data.args.Name
	if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
	if Config.HavePlayersWalkToTarget then
		TaskGoToCoordAnyMeans(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 0, 0, 786603, 0xbf800000)
		local Count = 0 
		while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do Count = Count + 1 Wait(500) if Count >= 4 then return end end
		PugTargets_ApplyHeading(Info)
	else
		SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
		SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
	end
	end
	ClearPedTasksImmediately(PlayerPedId())
	DestroyAllProps()
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			loadAnimDict(Info.Animation.AnimDict)
			PlayAnimation(Info.Animation.AnimDict, Info.Animation.AnimAction)
		else
			ClearPedTasksImmediately(PlayerPedId())
			TaskStartScenarioInPlace(PlayerPedId(), Info.Animation.AnimDict, 0, false)
		end
	end
    if GetResourceState("ak47_clothingshop") == 'started' then
        TriggerEvent("ak47_clothingshop:OpenWardrobe")
    elseif GetResourceState("ak47_qb_clothingshop") == 'started' then
        TriggerEvent("ak47_qb_clothingshop:OpenWardrobe")
    elseif GetResourceState("ak47_clothing") == 'started' then
        TriggerEvent('ak47_clothing:openOutfit')
    elseif GetResourceState("ak47_qb_clothing") == 'started' then
        TriggerEvent('ak47_qb_clothing:openOutfit')
	elseif GetResourceState("0r-clothingv2") == 'started' or GetResourceState("prime-clothing") == 'started' then
		local ClothingExport
		if GetResourceState("prime-clothing") == 'started' then
			ClothingExport = exports["prime-clothing"]:openClothStore("clothing")
		else
			ClothingExport = exports["0r-clothingv2"]:openClothStore("clothing")
		end
		return ClothingExport
	elseif GetResourceState("fivem-appearance") == 'started' then
		local Appearance = {
			-- ped = true,
			-- headBlend = true,
			-- faceFeatures = true,
			-- headOverlays = true,
			components = true,
			props = true,
			-- tattoos = true
		}
	
		exports['fivem-appearance']:startPlayerCustomization(function (appearance)
			if (appearance) then
				print('Saved')
			else
				print('Canceled')
			end
		end, Appearance)
	elseif GetResourceState("illenium-appearance") == 'started' then
		TriggerEvent('illenium-appearance:client:openOutfitMenu')
	else
		TriggerEvent("qb-clothing:client:openMenu")
	end
	Wait(5500)
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			StopAnimTask(PlayerPedId(), Info.Animation.AnimDict, Info.Animation.AnimAction, 1.0)
		else
			ClearPedTasksImmediately(PlayerPedId())
		end
	end
	DestroyAllProps()
end)

---------- [STOCK SYSTEM] ----------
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

RegisterNetEvent("Pug:client:CreateAllTargetsstocking", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "stocking",
        data = Data,
        store = StockingTargets,
        event = "Pug:Client:DoBusinessStockingLogic",
        icon = "fa-solid fa-shop",
        label = Config.LangT["ViewShop"],
        defaultLocked = false,
    })
end)
RegisterNetEvent("Pug:Client:DoBusinessStockingLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	local TargetName = Data.args.Name
	if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
	if Config.HavePlayersWalkToTarget then
		TaskGoToCoordAnyMeans(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 0, 0, 786603, 0xbf800000)
		local Count = 0 
		while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do Count = Count + 1 Wait(500) if Count >= 4 then return end end
		PugTargets_ApplyHeading(Info)
	else
		SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
		SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
	end
	end
	ClearPedTasksImmediately(PlayerPedId())
	DestroyAllProps()
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			loadAnimDict(Info.Animation.AnimDict)
			PlayAnimation(Info.Animation.AnimDict, Info.Animation.AnimAction)
		else
			ClearPedTasksImmediately(PlayerPedId())
			TaskStartScenarioInPlace(PlayerPedId(), Info.Animation.AnimDict, 0, false)
		end
	end
	TriggerEvent("Pug:client:OpenTocingMenu", Data)
	Wait(5500)
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			StopAnimTask(PlayerPedId(), Info.Animation.AnimDict, Info.Animation.AnimAction, 1.0)
		else
			ClearPedTasksImmediately(PlayerPedId())
		end
	end
	DestroyAllProps()
end)

function PugTargets_GetServerTime()
	local Time
    Config.FrameworkFunctions.TriggerCallback('getServerTime', function(serverTime)
		if serverTime then
			Time = serverTime
		end
    end)
	while not Time do Wait(1000) end
	return Time
end

RegisterNetEvent('Pug:client:OpenTocingMenu', function(Data)
	local ostime = PugTargets_GetServerTime()
	while not ostime do Wait(1000) end
if type(Data) == "table" then
    if Data.args == nil and (Data.Info ~= nil or Data.Name ~= nil) then
        Data = { args = Data }
    elseif Data.args ~= nil and Data.args.Info == nil and Data.Info ~= nil then
        Data.args.Info = Data.Info
    end
end

local ThisJob = nil
if type(Data) == "table" then
    ThisJob = Data.job or Data["job"]
    if not ThisJob and Data.args and Data.args.Info then
        ThisJob = Data.args.job or Data.args.Info.Business or Data.args.Info.job or Data.args.Info.Job
    end
    if not ThisJob and Data.Info then
        ThisJob = Data.Info.Business or Data.Info.job or Data.Info.Job
    end
end
if not ThisJob then
    print("^1[Pug Business Creator]^0 Stocking menu missing job; refusing to open.")
    return
end
ThisJob = tostring(ThisJob)

local StockedData = (Data.args and Data.args.Info and Data.args.Info.StockedData) or nil
    if Config.Menu == "ox_lib" then
        local menu = {}
		if IsPlayerJob(ThisJob) then
			menu[#menu + 1] = {
				title = PugLang("AddItemsToBusinessShop", ThisJob),
				description = PugLang("AddItemsToShopDescription"),
				icon = "fa-solid fa-plus",
				iconColor = "teal",
				iconAnimation = "beat",
				event = "Pug:client:AddItemsToShop",
				arrow = true,
				args = Data 
			}
			if Data.args.Info.money ~= nil then
				menu[#menu + 1] = {
					title = PugLang("CollectShopMoney", ThisJob),
					description = "$"..Data.args.Info.money,
					icon = "fa-solid fa-money-bill-transfer",
					iconColor = "green",
					-- iconAnimation = "pulse",
					event = "Pug:client:CollectShopMoney",
					arrow = true,
					args = Data 
				}
			end
		end
		if StockedData then
			for k, v in pairs(StockedData) do
				local rawImage = GetItemsInformation(v.item, true)
				local Image = PugResolveItemImageSrc(rawImage)
				local Icon = Image

				local Durability = ""
				local MainMetaData
				if v.MetaData ~= nil then
					if v.MetaData then
						if v.MetaData.durability ~= nil or v.MetaData.quality ~= nil then
							MainMetaData = v.MetaData
							if Config.InventoryType == "ox_inventory" then
								Durability = " | "..v.MetaData.durability.."% "..PugLang("Durability")
								if v.MetaData.degrade ~= nil then
									local degrade = (v.MetaData.degrade * 60)
									local percentage = ((v.MetaData.durability - ostime) * 100) / degrade
									Durability = " | "..math.ceil(percentage).."% "..PugLang("Durability")
									
								end
							else 
								if v.MetaData.quality ~= nil then
									Durability = " | "..v.MetaData.quality.."% "..PugLang("Durability")
								end
							end
						end
					end
				end
				local progress = (v.quantity / 10.0) * 100 
				menu[#menu + 1] = {
					title =  GetItemsInformation(v.item),
					description = PugLang("InStock", tostring(v.cost), tostring(v.quantity), Durability),
					image = Image,
					icon = Icon,
					-- iconAnimation = "fade",
					-- arrow = true,
					iconColor = "orange",
					progress = progress,
					event = "Pug:client:BuyShopItems",
					args = {
						item = v.item,
						cost = v.cost,
						quantity = v.quantity,
						MainData = Data.args.Info,
						MetaData = MainMetaData,
					}
				}
			end
		else
			menu[#menu + 1] = {
				title = PugLang("NoItemsAvailable"),
				description = PugLang("NoStockedItems"),
			}
		end
        lib.registerContext({
            id = 'shop_menu',
            title = PugLang("ShopMenu"),
            options = menu
        })
        lib.showContext('shop_menu')
    else
        local menu = {}

        if IsPlayerJob(ThisJob) then
            menu[#menu + 1] = {
                header = PugLang("AddItemsToShop"),
                txt = PugLang("AddItemsToShopDescription"),
				icon = "fa-solid fa-plus",
                params = {
                    event = "Pug:client:AddItemsToShop",
                    args = Data
                }
            }
            if StockedData then
				if Data.args.Info.money ~= nil then
					menu[#menu + 1] = {
						header = PugLang("CollectShopMoney", ThisJob),
						txt = "$"..Data.args.Info.money,
						icon = "fa-solid fa-money-bill-transfer",
						iconColor = "green",
						params = {
							event = "Pug:client:CollectShopMoney",
							args = Data 
						}
					}
				end
            end
        end
		if StockedData then
			for k, v in pairs(StockedData) do
				local itemImage = GetItemsInformation(v.item, true)
				local Image = PugResolveItemImageSrc(itemImage)
				local Icon = Image
				
				local MainMetaData
				local Durability = ""
				if v.MetaData ~= nil then
					if v.MetaData then
						if v.MetaData.durability ~= nil or v.MetaData.quality ~= nil then
							MainMetaData = v.MetaData
							if Config.InventoryType == "ox_inventory" then
								Durability = " | "..v.MetaData.durability.."% "..PugLang("Durability")
								if v.MetaData.degrade ~= nil then
									local degrade = (v.MetaData.degrade * 60)
									local percentage = ((v.MetaData.durability - ostime) * 100) / degrade
									Durability = " | "..math.ceil(percentage).."% "..PugLang("Durability")
								end
							else 
								if v.MetaData.quality ~= nil then
									Durability = " | "..v.MetaData.quality.."% "..PugLang("Durability")
								end
							end
						end
					end
				end
				menu[#menu + 1] = {
					header = "<img src='"..Image.."' width=30px onerror='this.onerror=null; this.remove();'>"..GetItemsInformation(v.item),
					txt = PugLang("InStock", tostring(v.cost), tostring(v.quantity), Durability),
					image = Icon,
					icon = "fa-solid fa-cart-shopping",
					params = {
						event = "Pug:client:BuyShopItems",
						args = {
							item = v.item,
							cost = v.cost,
							quantity = v.quantity,
							MainData = Data.args.Info,
							MetaData = MainMetaData,
						}
					}
				}
			end
		else
			menu[#menu + 1] = {
				header = PugLang("NoItemsAvailable"),
				txt = PugLang("NoStockedItems"),
			}
		end
		exports[Config.Menu]:openMenu(menu)
    end
end)

RegisterNetEvent('Pug:client:AddItemsToShop', function(Data)
    local src = source
    local ThisJob = Data.args.job
    local Stored = Data.args.Info.StockedData
    local SharedItem
    if Config.InventoryType == "ox_inventory" then
        SharedItem = exports.ox_inventory:GetPlayerItems()
    elseif Config.InventoryType == "qs-inventory" then
        SharedItem = exports['qs-inventory']:getUserInventory()
    elseif Config.InventoryType == "codem-inventory" then
        SharedItem = exports['codem-inventory']:getUserInventory()
    elseif Framework == "QBCore" then
        SharedItem = FWork.Functions.GetPlayerData().items
    end
    while not SharedItem do Wait(100) end
    local Info = Data.args.Info

	function GetPlayerItemCount(itemName)
        local currentInventoryCount = PugCountInventoryItemInList(SharedItem, itemName)
        if currentInventoryCount > 0 then
            return currentInventoryCount
        end
		return PugGetPlayerItemCount(itemName)
	end

	local function ItemMetaData(selectedItem)
		if Config.InventoryType == "ox_inventory" then
			local items = exports.ox_inventory:Search('slots', selectedItem)
			if items and #items > 0 then
				return items[1].metadata
			end
		elseif Config.InventoryType == "qs-inventory" then
			local items = exports['qs-inventory']:Search(selectedItem)
			if items then
				if type(items) == "number" then
					return false
				else
					if #items > 0 then
						if items[1].metadata ~= nil then
							return items[1].metadata
						end
					end
				end
			end
		elseif Config.InventoryType == "codem-inventory" then
			for _, item in pairs(SharedItem) do
				if item.name == selectedItem then
					return item.info
				end
			end
		elseif Framework == "QBCore" then
			for _, item in pairs(SharedItem) do
				if item.name == selectedItem then
					return item.info
				end
			end
		end
		return false
	end
	

    if Config.Input == "ox_lib" then
        local items = {}
        for _, item in pairs(SharedItem) do
            table.insert(items, {
                label = item.label,
                value = item.name
            })
        end
        local input = lib.inputDialog('Add Item to Shop', {
            {
                label = 'Select Item',
                name = 'selectedItem',
                type = 'select',
                options = items,
            },
            {
                label = 'Enter Amount',
                name = 'amount',
                type = 'number',
                min = 1,
            },
            {
                label = 'Enter Cost',
                name = 'cost',
                type = 'number',
                min = 0,
            }
        })
        
        if input then
            local selectedItem = input[1]
            local amount = tonumber(input[2])
            local cost = tonumber(input[3])

            if selectedItem and amount and cost then
                if GetPlayerItemCount(selectedItem) >= amount then
                    if Stored then
                        table.insert(Stored, { item = selectedItem, quantity = amount, cost = cost, MetaData = ItemMetaData(selectedItem) })
                    else
                        Stored = { { item = selectedItem, quantity = amount, cost = cost, MetaData = ItemMetaData(selectedItem) } }
                    end

                    local NewInfo = {
                        Business = Info.Business,
                        Feature = "stocking",
                        Target = Info.Target,
                        PedCoords = Info.PedCoords,
                        Animation = Info.Animation,
                        Heading = Info.Heading,
                        StockedData = Stored,
						money = Info.money or 0,
						EntryIndex = Data.args.EntryIndex or PugTargets_EntryIndex(Info),
                    }
					PugStockingCopyTargetMetadata(NewInfo, Info)
					BusinessToggleItem(false, tostring(selectedItem), tonumber(amount))
                    TriggerServerEvent("Pug:server:AttemptToRemoveZone", NewInfo)
                    Wait(1000)
                    TriggerServerEvent("Pug:server:AddNewFeatureLocation", NewInfo)
                else
                    BusinessNotify(Config.LangT["NotEnoughItems"], "error")
                end
            else
                BusinessNotify(Config.LangT["NeedToEnterAllFields"], "error")
            end
        else
            BusinessNotify(Config.LangT["Canceled"], "error")
        end
    else
        local items = {}
        for _, item in pairs(SharedItem) do
            table.insert(items, {
                value = item.name,
                text = item.label
            })
        end
        local input = PugTargets_ShowInput({
            header = 'Add Item to Shop',
            submitText = 'Submit',
            inputs = {
                {
                    text = 'Select Item',
                    name = 'selectedItem',
                    type = 'select',
                    options = items,
                    isRequired = true,
                },
                {
                    text = 'Enter Amount',
                    name = 'amount',
                    type = 'number',
                    min = 1,
                    isRequired = true,
                },
                {
                    text = 'Enter Cost',
                    name = 'cost',
                    type = 'number',
                    min = 0,
                    isRequired = true,
                }
            }
        })
        if input then
            local selectedItem = input.selectedItem
            local amount = tonumber(input.amount)
            local cost = tonumber(input.cost)
            if selectedItem and amount and cost then
                if GetPlayerItemCount(selectedItem) >= amount then
                    if Stored then
                        table.insert(Stored, { item = selectedItem, quantity = amount, cost = cost })
                    else
                        Stored = { { item = selectedItem, quantity = amount, cost = cost } }
                    end

                    local NewInfo = {
                        Business = Info.Business,
                        Feature = "stocking",
                        Target = Info.Target,
                        PedCoords = Info.PedCoords,
                        Animation = Info.Animation,
                        Heading = Info.Heading,
                        StockedData = Stored,
						money = Info.money or 0,
						EntryIndex = Data.args.EntryIndex or PugTargets_EntryIndex(Info),
                    }
					PugStockingCopyTargetMetadata(NewInfo, Info)
					BusinessToggleItem(false, tostring(selectedItem), tonumber(amount))
                    TriggerServerEvent("Pug:server:AttemptToRemoveZone", NewInfo)
                    Wait(1000)
                    TriggerServerEvent("Pug:server:AddNewFeatureLocation", NewInfo)
                else
                    BusinessNotify(Config.LangT["NotEnoughItems"], "error")
                end
            else
                BusinessNotify(Config.LangT["NeedToEnterAllFields"], "error")
            end
        else
			BusinessNotify(Config.LangT["Canceled"], "error")
        end
    end
end)
RegisterNetEvent('Pug:client:CollectShopMoney', function(Data)
	TriggerServerEvent("Pug:server:CollectShopMoney", Data)
end)

RegisterNetEvent('Pug:client:BuyShopItems', function(Data)
    local item = Data.item
    local cost = Data.cost
    local quantity = Data.quantity

    if Config.Input == "ox_lib" then
        local input = lib.inputDialog('Buy Item', {
            {
                label = 'Enter Quantity',
                name = 'quantity',
                type = 'number',
                min = 1,
                max = quantity,
            }
        })

        if input then
            local selectedQuantity = tonumber(input[1])

            if selectedQuantity and selectedQuantity <= quantity then
                Data.selectedQuantity = selectedQuantity
                TriggerServerEvent('Pug:server:BuyShopItems', Data)
            else
                BusinessNotify('Invalid quantity selected', 'error')
            end
        else
            BusinessNotify('Purchase cancelled', 'error')
        end
    else
        local input = PugTargets_ShowInput({
            header = 'Buy Item',
            submitText = 'Submit',
            inputs = {
                {
                    text = 'Enter Quantity',
                    name = 'quantity',
                    type = 'number',
                    min = 1,
                    max = quantity,
                    isRequired = true,
                }
            }
        })

        if input then
            local selectedQuantity = tonumber(input.quantity)

            if selectedQuantity and selectedQuantity <= quantity then
                Data.selectedQuantity = selectedQuantity
                TriggerServerEvent('Pug:server:BuyShopItems', Data)
            else
                BusinessNotify('Invalid quantity selected', 'error')
            end
        else
            BusinessNotify('Purchase cancelled', 'error')
        end
    end
end)


RegisterNetEvent('Pug:client:UpdateBusinessStock', function(NewInfo)
	TriggerServerEvent("Pug:server:AttemptToRemoveZone", NewInfo)
	Wait(100)
	TriggerServerEvent("Pug:server:AddNewFeatureLocation", NewInfo)
end)

------------------------------

---------- [ELEVATORS] ----------

function PugElevator_Vec3(v)
    if type(v) == "vector3" then
        return vector3(v.x + 0.0, v.y + 0.0, v.z + 0.0)
    end
    if type(v) ~= "table" then return nil end
    local x = v.x or v[1]
    local y = v.y or v[2]
    local z = v.z or v[3]
    if x == nil or y == nil or z == nil then return nil end
    return vector3((tonumber(x) or 0.0) + 0.0, (tonumber(y) or 0.0) + 0.0, (tonumber(z) or 0.0) + 0.0)
end

function PugElevator_Trim(value)
    if type(value) ~= "string" then return nil end
    value = value:gsub("^%s+", ""):gsub("%s+$", "")
    if value == "" then return nil end
    return value
end

function PugElevator_CoordTable(value)
    local vec = PugElevator_Vec3(value)
    if not vec then return nil end
    return { x = vec.x + 0.0, y = vec.y + 0.0, z = vec.z + 0.0 }
end

function PugElevator_Distance(a, b)
    local av = PugElevator_Vec3(a)
    local bv = PugElevator_Vec3(b)
    if not av or not bv then return 999999.0 end
    return #(av - bv)
end

function PugElevator_GroupRadius()
    local radius = tonumber(Config.ElevatorGroupRadius) or tonumber(Config.ElevatorMenuRadius) or 4.0
    if radius < 0.5 then radius = 0.5 end
    return radius
end

function PugElevator_FloorMergeDistance()
    local radius = tonumber(Config.ElevatorFloorMergeDistance) or 1.0
    if radius < 0.1 then radius = 0.1 end
    return radius
end

function PugElevator_DefaultFloorLabel(coords, idx)
    local vec = PugElevator_Vec3(coords)
    if vec then
        return ("Floor %.1f"):format(vec.z)
    end
    return ("Floor %d"):format(tonumber(idx) or 1)
end

function PugElevator_InfoGroupName(info, job)
    return PugElevator_Trim(type(info) == "table" and (info.ElevatorName or info.TargetLabel))
        or ((tostring(job or "Business"):upper()) .. " Elevator")
end

function PugElevator_CopyBaseInfo(info)
    local out = {}
    if type(info) == "table" then
        for key, value in pairs(info) do
            if key ~= "ElevatorFloors" and key ~= "CurrentFloor" then
                out[key] = value
            end
        end
    end
    return out
end

function PugElevator_AddFloor(group, floor)
    if type(group) ~= "table" or type(floor) ~= "table" then return nil end
    local coords = PugElevator_CoordTable(floor.coords or floor.Coords or floor.Target)
    if not coords then return nil end

    local mergeDistance = PugElevator_FloorMergeDistance()
    for _, existing in ipairs(group.floors or {}) do
        if PugElevator_Distance(existing.coords, coords) <= mergeDistance then
            if not existing.label and floor.label then existing.label = floor.label end
            if existing.heading == nil and floor.heading ~= nil then existing.heading = floor.heading end
            existing.entries = existing.entries or {}
            if floor.info then existing.entries[#existing.entries + 1] = floor.info end
            return existing
        end
    end

    group.floors = group.floors or {}
    local newFloor = {
        coords = coords,
        heading = tonumber(floor.heading),
        label = PugElevator_Trim(floor.label),
        entries = {},
    }
    if floor.info then newFloor.entries[#newFloor.entries + 1] = floor.info end
    group.floors[#group.floors + 1] = newFloor
    return newFloor
end

function PugElevator_FindOrCreateGroup(groups, info, job)
    local target = PugElevator_CoordTable(type(info) == "table" and info.Target or nil)
    if not target then return nil end
    local destination = PugElevator_CoordTable(type(info) == "table" and info.SecondCoords or nil)

    local explicit = PugElevator_Trim(info.ElevatorGroup or info.GroupId or info.Group)
    if explicit then
        for _, group in ipairs(groups) do
            if group.explicitKey == explicit then return group end
        end

        local group = {
            key = explicit,
            explicitKey = explicit,
            origin = target,
            name = PugElevator_InfoGroupName(info, job),
            baseInfo = info,
            entries = {},
            floors = {},
        }
        groups[#groups + 1] = group
        return group
    end

    local groupRadius = PugElevator_GroupRadius()
    local floorMergeDistance = PugElevator_FloorMergeDistance()
    for _, group in ipairs(groups) do
        if not group.explicitKey and PugElevator_Distance(group.origin, target) <= groupRadius then
            return group
        end
        if not group.explicitKey then
            for _, floor in ipairs(group.floors or {}) do
                if PugElevator_Distance(floor.coords, target) <= groupRadius then
                    return group
                end
                if destination and PugElevator_Distance(floor.coords, destination) <= floorMergeDistance then
                    return group
                end
            end
        end
    end

    local group = {
        key = ("auto_%d"):format(#groups + 1),
        origin = target,
        name = PugElevator_InfoGroupName(info, job),
        baseInfo = info,
        entries = {},
        floors = {},
    }
    groups[#groups + 1] = group
    return group
end

function PugElevator_BuildGroups(job, entries)
    local groups = {}

    for _, info in ipairs(entries or {}) do
        if type(info) == "table" then
            local group = PugElevator_FindOrCreateGroup(groups, info, job)
            if group then
                group.entries[#group.entries + 1] = info
                group.name = PugElevator_Trim(info.ElevatorName or info.TargetLabel) or group.name

                PugElevator_AddFloor(group, {
                    coords = info.Target,
                    heading = tonumber(info.TargetHeading) or tonumber(info.Heading),
                    label = info.SourceDisplayName or info.TargetDisplayName or info.SourceName,
                    info = info,
                })

                if info.SecondCoords then
                    PugElevator_AddFloor(group, {
                        coords = info.SecondCoords,
                        heading = tonumber(info.SecondHeading),
                        label = info.DisplayName or info.DestinationLabel or info.FloorLabel,
                        info = info,
                    })
                end
            end
        end
    end

    for _, group in ipairs(groups) do
        table.sort(group.floors, function(a, b)
            local az = (a.coords and a.coords.z) or 0.0
            local bz = (b.coords and b.coords.z) or 0.0
            return (tonumber(az) or 0.0) < (tonumber(bz) or 0.0)
        end)

        for index, floor in ipairs(group.floors) do
            floor.index = index
            floor.label = PugElevator_Trim(floor.label) or PugElevator_DefaultFloorLabel(floor.coords, index)
        end
    end

    return groups
end

function PugElevator_DestinationLabel(info, idx)
    if type(info) == "table" then
        local dn = info.DisplayName
        if type(dn) == "string" and dn ~= "" then
            return dn
        end

        local sc = info.SecondCoords
        if type(sc) == "table" then
            local z = sc.z or sc[3]
            if z ~= nil then
                return ("Destination #%d (Z %.1f)"):format(idx, tonumber(z) or 0.0)
            end
        end
    end
    return ("Destination #%d"):format(idx)
end

function PugElevator_DestinationDesc(info)
    local v = PugElevator_Vec3(type(info) == "table" and info.SecondCoords or nil)
    if v then
        return ("Teleport to: %.2f, %.2f, %.2f"):format(v.x, v.y, v.z)
    end
    return "Teleport"
end

function PugElevator_SafeFadeIn(ms)
    if IsScreenFadedOut() or IsScreenFadingOut() then
        DoScreenFadeIn(ms or 0)
    end
end

function PugElevator_TextDirection(info)
    if type(info) ~= "table" then return nil end

    local function matchText(value)
        local text = tostring(value or ""):lower()
        if text == "" then return nil end
        if text:find("%f[%a]down%f[%A]") or text:find("down", 1, true) then return "down" end
        if text:find("%f[%a]up%f[%A]") or text:find("up", 1, true) then return "up" end
        return nil
    end

    return matchText(info.DisplayName)
        or matchText(info.ElevatorName)
        or matchText(info.TargetLabel)
        or matchText(info.SourceDisplayName)
        or (type(info.CurrentFloor) == "table" and matchText(info.CurrentFloor.label) or nil)
end

function PugElevator_ZDirection(info)
    if type(info) ~= "table" then return nil end

    local destination = PugElevator_Vec3(info.SecondCoords)
    local source = PugElevator_Vec3(info.Target)
    if not source and type(info.CurrentFloor) == "table" then
        source = PugElevator_Vec3(info.CurrentFloor.coords or info.CurrentFloor.Coords)
    end
    if not source then
        source = GetEntityCoords(PlayerPedId())
    end
    if not destination or not source then return nil end

    local diff = (destination.z or 0.0) - (source.z or 0.0)
    if diff > 0.35 then return "up" end
    if diff < -0.35 then return "down" end
    return nil
end

function PugElevator_MenuVisual(idx, info)
    local direction = PugElevator_TextDirection(info) or PugElevator_ZDirection(info)
    if direction == "up" then
        return Config.ElevatorUpIcon or "fa-solid fa-arrow-up", Config.ElevatorUpIconColor or "#22c55e"
    elseif direction == "down" then
        return Config.ElevatorDownIcon or "fa-solid fa-arrow-down", Config.ElevatorDownIconColor or "#f97316"
    end

    local icons = (type(Config.ElevatorMenuIcons) == "table" and #Config.ElevatorMenuIcons > 0) and Config.ElevatorMenuIcons or {
        "fa-solid fa-elevator",
        "fa-solid fa-up-down",
    }
    local colors = (type(Config.ElevatorMenuIconColors) == "table" and #Config.ElevatorMenuIconColors > 0) and Config.ElevatorMenuIconColors or {
        "#22d3ee",
        "#60a5fa",
        "#22c55e",
        "#f59e0b",
    }
    local z = 0
    local coords = PugElevator_Vec3(type(info) == "table" and info.SecondCoords or nil)
    if coords then z = math.floor(math.abs(coords.z or 0.0) * 10.0) end
    local tick = math.floor((GetGameTimer() or 0) / 250)
    local icon = icons[((idx + z + tick) % #icons) + 1]
    local color = colors[((idx * 3 + z + tick) % #colors) + 1]
    return icon, color
end

function PugElevator_LoadAnimDict(dict)
    if type(dict) ~= "string" or dict == "" then return false end
    if HasAnimDictLoaded(dict) then return true end
    RequestAnimDict(dict)
    local timeout = GetGameTimer() + 2500
    while not HasAnimDictLoaded(dict) and GetGameTimer() < timeout do
        Wait(0)
    end
    return HasAnimDictLoaded(dict)
end

function PugElevator_PointAnimation()
    local configured = Config.ElevatorPointAnimation
    if type(configured) == "table" and configured.AnimDict and configured.AnimAction then
        return configured.AnimDict, configured.AnimAction, tonumber(configured.Duration) or 1000
    end

    for _, anim in pairs(Config.Animations or {}) do
        if type(anim) == "table" and tostring(anim.AnimAction or ""):lower() == "gesture_point" and anim.AnimDict then
            return anim.AnimDict, anim.AnimAction, 1000
        end
    end

    return "gestures@f@standing@casual", "gesture_point", 1000
end

function PugElevator_PlayElevatorSound()
    local nativeSound = type(Config.ElevatorNativeSound) == "table" and Config.ElevatorNativeSound or {}
    local nativeName = nativeSound.Name
    if nativeName == nil then nativeName = "Lose_1st" end
    if nativeName ~= false and tostring(nativeName) ~= "" then
        PlaySound(-1, tostring(nativeName), tostring(nativeSound.Set or "GTAO_FM_Events_Soundset"), 0, 0, 1)
    end

    local interactSound = Config.ElevatorInteractSound
    if interactSound ~= false and GetResourceState('InteractSound') == 'started' then
        local soundName = "Shop"
        local distance = 3.0
        local volume = 0.4
        if type(interactSound) == "table" then
            soundName = tostring(interactSound.Name or soundName)
            distance = tonumber(interactSound.Distance) or distance
            volume = tonumber(interactSound.Volume) or volume
        elseif type(interactSound) == "string" and interactSound ~= "" then
            soundName = interactSound
        end
        TriggerServerEvent('InteractSound_SV:PlayWithinDistance', distance, soundName, volume)
    end
end

function PugElevator_PlayUseSequence(Info)
    if Config.ElevatorUseButtonSequence == false or type(Info) ~= "table" then return false end

    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) then return false end

    local target = PugElevator_Vec3(Info.Target)
    if not target and type(Info.CurrentFloor) == "table" then
        target = PugElevator_Vec3(Info.CurrentFloor.coords or Info.CurrentFloor.Coords)
    end

    if target then
        TaskTurnPedToFaceCoord(ped, target.x, target.y, target.z, 600)
        Wait(600)
    end

    local animDict, animAction, animDuration = PugElevator_PointAnimation()
    if Config.ElevatorPointAnimation ~= false and PugElevator_LoadAnimDict(animDict) then
        TaskPlayAnim(ped, animDict, animAction, 2.0, 2.0, animDuration, 48, 1.0, false, false, false)
        Wait(250)
        PugElevator_PlayElevatorSound()
        Wait(math.max(0, animDuration - 250))
        StopAnimTask(ped, animDict, animAction, 1.0)
    else
        PugElevator_PlayElevatorSound()
        Wait(250)
    end

    return true
end

function PugElevator_DoTeleport(Info)
    if type(Info) ~= "table" then return end
    local ped = PlayerPedId()

    local ok, err = pcall(function()
        local useButtonSequence = Config.ElevatorUseButtonSequence ~= false
        if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false and not useButtonSequence then
            if Config.HavePlayersWalkToTarget then
                TaskGoStraightToCoord(ped, Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 20000, 40000.0, 0.5)
                local Count = 0
                while #(GetEntityCoords(ped) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do
                    Count = Count + 1
                    Wait(500)
                    if Count >= 4 then break end
                end
                PugTargets_ApplyHeading(Info)
            else
                SetEntityCoords(ped, vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
                SetEntityHeading(ped, tonumber(Info.Heading) or 0.0)
            end
        end

        if Info.Animation ~= nil and not useButtonSequence then
            if not Info.Animation.IsScenario then
                if Info.Animation.IsNetWorkedScene and Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
                    loadAnimDict(Info.Animation.AnimDict)
                    local NetworkScene = NetworkCreateSynchronisedScene(
                        vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z + 1),
                        vector3(0.0, 0.0, tonumber(Info.Heading) or GetEntityHeading(ped)),
                        2, false, true, 1065353216, 0, 1.3
                    )
                    NetworkAddPedToSynchronisedScene(ped, NetworkScene, Info.Animation.AnimDict, Info.Animation.AnimAction, 1.5, -4.0, 1, 1, 1148846080, 0)
                    NetworkStartSynchronisedScene(NetworkScene)
                else
                    loadAnimDict(Info.Animation.AnimDict)
                    PlayAnimation(Info.Animation.AnimDict, Info.Animation.AnimAction)
                end
            else
                ClearPedTasksImmediately(ped)
                DestroyAllProps()
                TaskStartScenarioInPlace(ped, Info.Animation.AnimDict, 0, false)
            end
        end

        if not PugElevator_PlayUseSequence(Info) then
            Wait(500)
            PugElevator_PlayElevatorSound()
        end

        if Info.Animation ~= nil and not useButtonSequence then
            if not Info.Animation.IsScenario then
                StopAnimTask(ped, Info.Animation.AnimDict, Info.Animation.AnimAction, 1.0)
            else
                ClearPedTasksImmediately(ped)
            end
        end

        Wait(900)

        DoScreenFadeOut(500)
        local fadeTimeout = GetGameTimer() + 2500
        while not IsScreenFadedOut() and GetGameTimer() < fadeTimeout do
            Wait(0)
        end

        local sc = Info.SecondCoords or {}
        local x, y, z = sc.x or sc[1] or 0.0, sc.y or sc[2] or 0.0, sc.z or sc[3] or 0.0
        local heading = tonumber(Info.SecondHeading) or 0.0

        RequestCollisionAtCoord(x, y, z)
        SetEntityCoordsNoOffset(ped, x, y, z, false, false, false)
        SetEntityHeading(ped, heading)

        local timeout = GetGameTimer() + 3000
        while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() < timeout do
            Wait(0)
        end

        Wait(250)

        DoScreenFadeIn(500)
        ReloadSkin()

        CreateThread(function()
            Wait(2000)
            PugElevator_SafeFadeIn(250)
        end)
    end)

    if not ok then
        print(('[pug-businesscreator] elevator teleport error: %s'):format(tostring(err)))
    end

    PugElevator_SafeFadeIn(0)
end

function PugElevator_BuildRuntimeFloors(group)
    local floors = {}
    for index, floor in ipairs((type(group) == "table" and group.floors) or {}) do
        floors[#floors + 1] = {
            index = index,
            coords = PugElevator_CoordTable(floor.coords),
            heading = tonumber(floor.heading),
            label = floor.label or PugElevator_DefaultFloorLabel(floor.coords, index),
        }
    end
    return floors
end

function PugElevator_BuildRuntimeEntries(group)
    local entries = {}
    for _, entry in ipairs((type(group) == "table" and group.entries) or {}) do
        if type(entry) == "table" and entry.Target and entry.SecondCoords then
            entries[#entries + 1] = {
                Target = PugElevator_CoordTable(entry.Target),
                TargetHeading = tonumber(entry.TargetHeading) or tonumber(entry.Heading),
                SecondCoords = PugElevator_CoordTable(entry.SecondCoords),
                SecondHeading = tonumber(entry.SecondHeading),
                DisplayName = entry.DisplayName,
                SourceDisplayName = entry.SourceDisplayName,
                ElevatorName = entry.ElevatorName,
                TargetLabel = entry.TargetLabel,
                TargetIcon = entry.TargetIcon,
                TargetDistance = entry.TargetDistance,
                TargetRadius = entry.TargetRadius,
                TargetPublic = entry.TargetPublic,
                TargetLockToJob = entry.TargetLockToJob,
                TargetBossOnly = entry.TargetBossOnly,
                TeleportToAnim = entry.TeleportToAnim,
                PedCoords = entry.PedCoords,
                Heading = entry.Heading,
                Animation = entry.Animation,
            }
        end
    end
    return entries
end

function PugElevator_BuildFloorTargetInfo(job, group, floor, floorIndex)
    local baseInfo = PugElevator_CopyBaseInfo((type(group) == "table" and group.baseInfo) or (type(floor) == "table" and floor.entries and floor.entries[1]) or {})
    local coords = PugElevator_CoordTable(floor and floor.coords)

    baseInfo.Business = job
    baseInfo.Feature = "elevator"
    baseInfo.Target = coords
    baseInfo.TargetHeading = tonumber(floor and floor.heading)
    baseInfo.ElevatorName = (type(group) == "table" and group.name) or baseInfo.ElevatorName
    baseInfo.ElevatorGroupKey = type(group) == "table" and group.key or nil
    baseInfo.ElevatorEntries = PugElevator_BuildRuntimeEntries(group)
    baseInfo.CurrentFloor = {
        index = floorIndex,
        coords = coords,
        heading = tonumber(floor and floor.heading),
        label = floor and floor.label or PugElevator_DefaultFloorLabel(coords, floorIndex),
    }

    return baseInfo
end

function PugElevator_CanInteractForInfo(info, job)
    local locked = PugTargets_DefaultLocked("elevator")
    if info.TargetPublic == true then
        locked = false
    elseif info.TargetLockToJob == true then
        locked = true
    elseif info.TargetLockToJob == false then
        locked = false
    end

    local bossOnly = info.TargetBossOnly == true
    if not locked and not bossOnly then return nil end

    return function()
        if bossOnly and not IsPlayerBusinessBoss(job) then return false end
        if locked and not IsPlayerJob(job) then return false end
        return true
    end
end

function PugElevator_BuildTargetStops(group)
    local stops = {}
    local mergeDistance = PugElevator_FloorMergeDistance()

    for _, entry in ipairs((type(group) == "table" and group.entries) or {}) do
        local coords = PugElevator_CoordTable(type(entry) == "table" and entry.Target or nil)
        if coords then
            local stop = nil
            for _, existing in ipairs(stops) do
                if PugElevator_Distance(existing.coords, coords) <= mergeDistance then
                    stop = existing
                    break
                end
            end

            if not stop then
                stop = {
                    coords = coords,
                    heading = tonumber(entry.TargetHeading) or tonumber(entry.Heading),
                    label = PugElevator_Trim(entry.SourceDisplayName or entry.TargetDisplayName or entry.SourceName),
                    entries = {},
                }
                stops[#stops + 1] = stop
            end

            stop.entries[#stop.entries + 1] = entry
            if not stop.label then
                stop.label = PugElevator_Trim(entry.SourceDisplayName or entry.TargetDisplayName or entry.SourceName)
            end
            if stop.heading == nil then
                stop.heading = tonumber(entry.TargetHeading) or tonumber(entry.Heading)
            end
        end
    end

    table.sort(stops, function(a, b)
        local az = (a.coords and a.coords.z) or 0.0
        local bz = (b.coords and b.coords.z) or 0.0
        return (tonumber(az) or 0.0) < (tonumber(bz) or 0.0)
    end)

    for index, stop in ipairs(stops) do
        stop.index = index
        stop.label = stop.label or PugElevator_DefaultFloorLabel(stop.coords, index)
    end

    return stops
end

function PugElevator_RegisterGroupTargets(Data, groups)
    local job = Data and (Data.job or Data["job"])
    if not job then return end

    PugTargets_ClearByJob(ElevatorTargets, job)

    for groupIndex, group in ipairs(groups or {}) do
        if type(group) == "table" and type(group.entries) == "table" then
            local safeGroupKey = tostring(group.key or groupIndex):gsub("[^%w_%-]", "_")
            local stops = PugElevator_BuildTargetStops(group)
            for floorIndex, floor in ipairs(stops) do
                local info = PugElevator_BuildFloorTargetInfo(job, group, floor, floorIndex)
                local coords = PugElevator_Vec3(info.Target)
                if coords then
                    local targetName = ("%s_elevator_%s_%d"):format(tostring(job), safeGroupKey, floorIndex)
                    local effectiveDistance = tonumber(info.TargetDistance) or 2.0
                    if effectiveDistance <= 0 then effectiveDistance = 2.0 end

                    local defaultRadius = tonumber(Config and Config.DefaultTargetRadius) or 0.55
                    local effectiveRadius = PugTargets_NormalizeRadius(info.TargetRadius) or defaultRadius
                    if effectiveRadius <= 0 then effectiveRadius = defaultRadius end

                    local option = {
                        name = targetName .. "_use",
                        type = "client",
                        event = "Pug:Client:DoBusinessElevatorLogic",
                        args = {
                            Info = info,
                            Name = targetName,
                            EntryIndex = floorIndex,
                        },
                        icon = info.TargetIcon or "fa-solid fa-up-down",
                        label = info.TargetLabel or Config.LangT["TakeElevator"],
                        distance = effectiveDistance,
                    }

                    local canInteract = PugElevator_CanInteractForInfo(info, job)
                    if canInteract then option.canInteract = canInteract end

                    local zoneId = PugAddTargetZone(targetName, {
                        shape = "sphere",
                        coords = coords,
                        radius = effectiveRadius,
                        debug = Config.Debug,
                        distance = effectiveDistance,
                        options = { option },
                    })

                    ElevatorTargets[targetName] = {
                        job = job,
                        id = zoneId,
                    }
                end
            end
        end
    end
end

function PugElevator_MenuTitle(baseInfo)
    if type(baseInfo) == "table" then
        local named = PugElevator_Trim(baseInfo.ElevatorName or baseInfo.TargetLabel)
        if named then return named end
        if type(baseInfo.Business) == "string" and baseInfo.Business ~= "" then
            return (tostring(baseInfo.Business):upper() .. " Elevator")
        end
    end
    return "Elevator"
end

function PugElevator_BuildTeleportInfo(baseInfo, floor)
    local info = PugElevator_CopyBaseInfo(baseInfo)
    local coords = PugElevator_CoordTable(floor and (floor.coords or floor.Coords or floor.Target))
    if not coords then return nil end

    info.SecondCoords = coords
    info.SecondHeading = tonumber(floor.heading or floor.Heading) or 0.0
    info.DisplayName = floor.label or floor.Label or info.DisplayName
    if type(baseInfo) == "table" and type(baseInfo.CurrentFloor) == "table" then
        info.Target = PugElevator_CoordTable(baseInfo.CurrentFloor.coords) or info.Target
    end
    return info
end

function PugElevator_ShowDestinationMenu(baseInfo, destinations, job)
    if type(destinations) ~= "table" or #destinations < 1 then return end

    table.sort(destinations, function(a, b)
        local ai = tonumber(a.floor and a.floor.index) or 0
        local bi = tonumber(b.floor and b.floor.index) or 0
        if ai ~= bi then return ai < bi end
        local az = (a.info and a.info.SecondCoords and a.info.SecondCoords.z) or 0.0
        local bz = (b.info and b.info.SecondCoords and b.info.SecondCoords.z) or 0.0
        return (tonumber(az) or 0.0) < (tonumber(bz) or 0.0)
    end)

    if #destinations == 1 and Config.ElevatorAlwaysShowMenu ~= true then
        return PugElevator_DoTeleport(destinations[1].info)
    end

    local menuTitle = PugElevator_MenuTitle(baseInfo)

    if Config.Menu == "ox_lib" and lib and lib.registerContext and lib.showContext then
        local opts = {}
        for i, destination in ipairs(destinations) do
            local teleportInfo = destination.info
            local icon, iconColor = PugElevator_MenuVisual(i, teleportInfo)
            opts[#opts + 1] = {
                title = PugElevator_DestinationLabel(teleportInfo, i),
                description = PugElevator_DestinationDesc(teleportInfo),
                icon = icon,
                iconColor = iconColor,
                onSelect = function()
                    PugElevator_DoTeleport(teleportInfo)
                end,
            }
        end

        local menuId = ("pug_elevator_%s_%d"):format(tostring(job or "global"), GetGameTimer())
        lib.registerContext({
            id = menuId,
            title = menuTitle,
            options = opts,
        })
        lib.showContext(menuId)
        return
    end

    if not Config.Menu or GetResourceState(Config.Menu) ~= "started" then
        return PugElevator_DoTeleport(destinations[1].info)
    end

    local menu = {}
    for i, destination in ipairs(destinations) do
        local icon, iconColor = PugElevator_MenuVisual(i, destination.info)
        menu[#menu + 1] = {
            header = PugElevator_DestinationLabel(destination.info, i),
            txt = PugElevator_DestinationDesc(destination.info),
            icon = icon,
            iconColor = iconColor,
            params = {
                event = "Pug:Client:DoBusinessElevatorTeleport",
                args = { Info = destination.info },
            },
        }
    end

    exports[Config.Menu]:openMenu(menu)
end

RegisterNetEvent("Pug:client:CreateAllTargetselevator", function(Data, Bool)
    local job = Data and (Data.job or Data["job"])
    if not job then return end

    local entries = {}

    local decoded = Data and PugTargets_Decode(Data.elevator)
    if job and type(decoded) == "table" then
        for key, info in pairs(decoded) do
            info = PugTargets_DecorateEntry(info, job, "elevator", key)
            entries[#entries + 1] = info
        end
    end

    local groups = PugElevator_BuildGroups(job, entries)
    ElevatorCacheByJob[job] = {
        entries = entries,
        groups = groups,
    }

    PugElevator_RegisterGroupTargets(Data, groups)
end)

RegisterNetEvent("Pug:Client:DoBusinessElevatorTeleport", function(payload)
    local Info = payload and (payload.Info or payload.args and payload.args.Info) or payload
    PugElevator_DoTeleport(Info)
end)

RegisterNetEvent("Pug:Client:DoBusinessElevatorLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
    local baseInfo = Data and Data.args and Data.args.Info
    if type(baseInfo) ~= "table" then return end

    local job = baseInfo.Business or baseInfo.job or baseInfo.Job
    local elevatorEntries = type(baseInfo.ElevatorEntries) == "table" and baseInfo.ElevatorEntries or nil
    if elevatorEntries and #elevatorEntries > 0 then
        local currentCoords = nil
        if type(baseInfo.CurrentFloor) == "table" then
            currentCoords = PugElevator_Vec3(baseInfo.CurrentFloor.coords or baseInfo.CurrentFloor.Coords)
        end
        currentCoords = currentCoords or PugElevator_Vec3(baseInfo.Target) or GetEntityCoords(PlayerPedId())

        local matchingDestinations = {}
        local allDestinations = {}
        local mergeDistance = PugElevator_FloorMergeDistance()
        for _, entry in ipairs(elevatorEntries) do
            local destinationCoords = PugElevator_Vec3(entry.SecondCoords)
            if destinationCoords and PugElevator_Distance(destinationCoords, currentCoords) > mergeDistance then
                local floor = {
                    index = #allDestinations + 1,
                    coords = entry.SecondCoords,
                    heading = entry.SecondHeading,
                    label = entry.DisplayName,
                }
                local teleportInfo = PugElevator_BuildTeleportInfo(baseInfo, floor)
                if teleportInfo then
                    local destination = {
                        floor = floor,
                        info = teleportInfo,
                    }
                    allDestinations[#allDestinations + 1] = destination

                    local sourceCoords = PugElevator_Vec3(entry.Target)
                    if sourceCoords and PugElevator_Distance(sourceCoords, currentCoords) <= mergeDistance then
                        matchingDestinations[#matchingDestinations + 1] = destination
                    end
                end
            end
        end

        local destinations = #matchingDestinations > 0 and matchingDestinations or allDestinations
        return PugElevator_ShowDestinationMenu(baseInfo, destinations, job)
    end

    local baseTarget = baseInfo.Target
    local basePos = (type(baseTarget) == "table" and baseTarget.x) and vector3(baseTarget.x, baseTarget.y, baseTarget.z) or GetEntityCoords(PlayerPedId())

    local radius = tonumber(Config.ElevatorMenuRadius) or 2.0
    if radius < 0.5 then radius = 2.0 end

    local destinations = {}
    local cache = job and ElevatorCacheByJob[job] or nil
    local entries = (type(cache) == "table" and cache.entries) or cache
    if type(entries) == "table" and #entries > 0 then
        for _, info in ipairs(entries) do
            local t = info.Target
            if type(t) == "table" and t.x and t.y and t.z then
                local d = #(vector3(t.x, t.y, t.z) - basePos)
                if d <= radius then
                    destinations[#destinations + 1] = {
                        floor = {
                            index = #destinations + 1,
                            coords = info.SecondCoords,
                            heading = info.SecondHeading,
                            label = info.DisplayName,
                        },
                        info = info,
                    }
                end
            end
        end
    end

    if #destinations <= 0 then
        destinations[1] = {
            floor = {
                index = 1,
                coords = baseInfo.SecondCoords,
                heading = baseInfo.SecondHeading,
                label = baseInfo.DisplayName,
            },
            info = baseInfo,
        }
    end

    PugElevator_ShowDestinationMenu(baseInfo, destinations, job)
end)
------------------------------

---------- [APPLICATION] ----------
RegisterNetEvent("Pug:client:CreateAllTargetsapplication", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "application",
        data = Data,
        store = ApplicationTargets,
        event = "Pug:Client:DoBusinessApplicationLogic",
        icon = "fa-solid fa-school-circle-check",
        label = function(_, job)
            return string.upper(job) .. " " .. string.upper(Config.LangT["Application"])
        end,
    })
end)


RegisterNetEvent("Pug:client:CreateAllTargetsbuybusiness", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "buybusiness",
        data = Data,
        store = BuyBusinessTargets,
        event = "Pug:Client:DoBusinessBuyBusinessLogic",
        icon = "fa-solid fa-dollar-sign",
        label = function(info)
            local price = tonumber(info.Price or info.price) or 0
            local base = Config.LangT["BuyBusiness"] or "Buy Business"
            if price and price > 0 then
                return ("%s ($%d)"):format(base, price)
            end
            return base
        end,
    })
end)

RegisterNetEvent("Pug:Client:DoBusinessBuyBusinessLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
    local Info = Data and Data.args and Data.args.Info
    if not Info or not Info.Target or not Info.Business then
        return
    end
    TriggerServerEvent("Pug:server:BuyBusiness", { Business = Info.Business, Target = Info.Target })
end)

RegisterNetEvent("Pug:Client:DoBusinessApplicationLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
    if not Data or not Data.args or not Data.args.Info then
        return
    end

    local Info = Data.args.Info
    local ThisJob = Data.args.Info.Business

    if Info.PedCoords ~= nil and Info.TeleportToAnim ~= false then
		if Config.HavePlayersWalkToTarget then
			TaskGoStraightToCoord(PlayerPedId(), Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z, 1.0, 20000, 40000.0, 0.5)
			local Count = 0 
			while #(GetEntityCoords(PlayerPedId()) - vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z)) >= 1.1 do Count = Count + 1 Wait(500) if Count >= 4 then return end end
			PugTargets_ApplyHeading(Info)
		else
			SetEntityCoords(PlayerPedId(), vector3(Info.PedCoords.x, Info.PedCoords.y, Info.PedCoords.z))
        	SetEntityHeading(PlayerPedId(), tonumber(Info.Heading) or 0.0)
		end
    end

    if Info.Animation ~= nil then
        PugTargets_PlayPlacedAnimation(Info)
    end

    local menu = {}

    if IsPlayerJob(ThisJob) then
        if Config.Menu == "ox_lib" then
            menu[#menu + 1] = {
                title = "Edit Application",
                description = "Modify the application details",
                icon = "fa-solid fa-pencil-alt",
                iconColor = "teal",
                arrow = true,
                event = "Pug:Client:EditApplication",
                args = Data
            }
            menu[#menu + 1] = {
                title = "View Applications",
                description = "Accept/Decline Applicants",
                icon = "fa-solid fa-file-alt",
                iconColor = "green",
                arrow = true,
                event = "Pug:Client:ViewApplicationDetails",
                args = Data
            }
        else
            menu[#menu + 1] = {
                header = "Edit Application",
                txt = "Modify the application details",
                icon = "fa-solid fa-pencil-alt",
                params = {
                    event = "Pug:Client:EditApplication",
                    args = Data
                }
            }
            menu[#menu + 1] = {
                header = "View Applications",
                txt = "Accept/Decline Applicants",
                icon = "fa-solid fa-file-alt",
                params = {
                    event = "Pug:Client:ViewApplicationDetails",
                    args = Data
                }
            }
        end
    end

    if Config.Menu == "ox_lib" then
        menu[#menu + 1] = {
            title = "Take Application",
            description = "Start the application process",
			icon = "fa-solid fa-file-signature",
            iconColor = "orange",
            event = "Pug:Client:TakeApplication",
            args = Data
        }

        lib.registerContext({
            id = 'application_menu',
            title = 'Application Menu',
            options = menu
        })
        lib.showContext('application_menu')
    else
        menu[#menu + 1] = {
            header = "Take Application",
            txt = "Start the application process",
            icon = "fa-solid fa-file-signature",
            params = {
                event = "Pug:Client:TakeApplication",
                args = Data
            }
        }

		exports[Config.Menu]:openMenu(menu)
    end
	Wait(3000)
	if Info.Animation ~= nil then
		if not Info.Animation.IsScenario then
			StopAnimTask(PlayerPedId(), Info.Animation.AnimDict, Info.Animation.AnimAction, 1.0)
		else
			ClearPedTasksImmediately(PlayerPedId())
		end
	end
end)

RegisterNetEvent("Pug:Client:EditApplication", function(Data)
    if not Data or not Data.args or not Data.args.Info then
        return
    end

    local job = Data.args.Info.Business
    local applicationData = Data.args.Info.ApplicationData or {}
    local menu = {}

    for i, question in ipairs(applicationData) do
        if Config.Menu == "ox_lib" then
            menu[#menu + 1] = {
                title = PugLang("QuestionNumberType", tostring(i), PugApplicationQuestionTypeLabel(question)),
                description = question.question,
				icon = "fa-solid fa-pen-to-square",
				iconColor = "teal",
                arrow = true,
                event = "Pug:Client:EditQuestion",
                args = { index = i, data = Data }
            }
        else
            menu[#menu + 1] = {
                header = PugLang("QuestionNumberType", tostring(i), PugApplicationQuestionTypeLabel(question)),
				icon = "fa-solid fa-pen-to-square",
				iconColor = "teal",
                txt = question.question,
                params = {
                    event = "Pug:Client:EditQuestion",
                    args = { index = i, data = Data }
                }
            }
        end
    end

    if Config.Menu == "ox_lib" then
        menu[#menu + 1] = {
            title = "Add Question",
            description = "Add a new question to the application",
			iconColor = "green",
			icon = "fa-solid fa-plus",
            event = "Pug:Client:AddQuestion",
            args = Data
        }

        lib.registerContext({
            id = 'edit_application_menu',
            title = 'Edit Application',
            menu = 'application_menu',
            options = menu
        })
        lib.showContext('edit_application_menu')
    else
        menu[#menu + 1] = {
            header = "Add Question",
			icon = "fa-solid fa-plus",
			iconColor = "green",
            txt = "Add a new question to the application",
            params = {
                event = "Pug:Client:AddQuestion",
                args = Data
            }
        }
        menu[#menu + 1] = {
            header = "Back",
            txt = "",
            params = {
                event = "Pug:Client:DoBusinessApplicationLogic",
                args = Data
            }
        }

		exports[Config.Menu]:openMenu(menu)
    end
end)

RegisterNetEvent("Pug:Client:RemoveQuestion", function(Data)
    if not Data or not Data.index or not Data.data then
        print("NO DATA")
        return
    end

    local questionIndex = Data.index
    local applicationData = Data.data.data.args.Info.ApplicationData

    table.remove(applicationData, questionIndex)
    TriggerServerEvent('Pug:server:SaveApplications', Data.data.data.args.Info.Business, applicationData)

    TriggerEvent("Pug:Client:EditApplication", Data.data.data)
end)

RegisterNetEvent("Pug:Client:EditQuestion", function(Data)
    if not Data or not Data.index or not Data.data then
        print("NO DATA")
        return
    end

    local questionIndex = Data.index
    local applicationData = Data.data.args.Info.ApplicationData
    local question = applicationData[questionIndex]
    local questionType = PugGetApplicationQuestionType(question)
    local menu = {}

    if Config.Menu == "ox_lib" then
        menu[#menu + 1] = {
            title = PugLang("EditQuestion"),
			icon = "fa-solid fa-circle-question",
			iconColor = "teal",
            description = question.question,
            event = "Pug:Client:EditCurrentQuestion",
            args = { index = questionIndex, data = Data }
        }
        menu[#menu + 1] = {
            title = PugLang("QuestionType"),
			icon = questionType == "text" and "fa-solid fa-align-left" or "fa-solid fa-list-check",
			iconColor = "blue",
            description = PugApplicationQuestionTypeLabel(question),
            event = "Pug:Client:EditQuestionType",
            args = { index = questionIndex, data = Data }
        }
        if questionType == "choice" then
            menu[#menu + 1] = {
                title = PugLang("EditAnswers"),
                icon = "fa-solid fa-comment-dots",
			    iconColor = "orange",
                description = PugLang("EditAnswersDescription"),
                arrow = true,
                event = "Pug:Client:EditAnswers",
                args = { index = questionIndex, data = Data }
            }
        end
		menu[#menu + 1] = {
			title = PugLang("RemoveQuestionNumber", tostring(questionIndex)),
			icon = "fa-solid fa-trash-arrow-up",
			iconColor = "red",
			description = PugLang("RemoveQuestionDescription"),
			event = "Pug:Client:RemoveQuestion",
			args = { index = questionIndex, data = Data }
		}
        lib.registerContext({
            id = 'edit_question_menu',
            title = PugLang("EditQuestion"),
            menu = 'edit_application_menu',
            options = menu
        })
        lib.showContext('edit_question_menu')
    else
        menu[#menu + 1] = {
            header = PugLang("EditQuestion"),
			icon = "fa-solid fa-circle-question",
            txt = question.question,
            params = {
                event = "Pug:Client:EditCurrentQuestion",
                args = { index = questionIndex, data = Data }
            }
        }
        menu[#menu + 1] = {
            header = PugLang("QuestionType"),
			icon = questionType == "text" and "fa-solid fa-align-left" or "fa-solid fa-list-check",
            txt = PugApplicationQuestionTypeLabel(question),
            params = {
                event = "Pug:Client:EditQuestionType",
                args = { index = questionIndex, data = Data }
            }
        }
        if questionType == "choice" then
            menu[#menu + 1] = {
                header = PugLang("EditAnswers"),
			    icon = "fa-solid fa-comment-dots",
                txt = PugLang("EditAnswersDescription"),
                params = {
                    event = "Pug:Client:EditAnswers",
                    args = { index = questionIndex, data = Data }
                }
            }
        end
		menu[#menu + 1] = {
			header = PugLang("RemoveQuestionNumber", tostring(questionIndex)),
			txt = PugLang("RemoveQuestionDescription"),
			icon = "fa-solid fa-trash-arrow-up",
			params = {
				event = "Pug:Client:RemoveQuestion",
				args = { index = questionIndex, data = Data }
			}
		}
        menu[#menu + 1] = {
            header = PugLang("Back"),
            txt = "",
            params = {
                event = "Pug:Client:EditApplication",
                args = Data.data
            }
        }

	exports[Config.Menu]:openMenu(menu)
    end
end)


RegisterNetEvent("Pug:Client:EditQuestionType", function(Data)
    if not Data or not Data.index or not Data.data then
        print("NO DATA")
        return
    end

    local questionIndex = Data.index
    local applicationData = Data.data.data.args.Info.ApplicationData
    local question = applicationData[questionIndex]
    if not question then return end

    local newType
    if Config.Input == "ox_lib" then
        local input = lib.inputDialog(PugLang("QuestionType"), {
            {
                label = PugLang("Type"),
                name = 'questionType',
                type = 'select',
                default = PugGetApplicationQuestionType(question),
                options = {
                    { value = 'choice', label = PugLang("MultipleChoice") },
                    { value = 'text', label = PugLang("WrittenResponse") },
                }
            }
        })
        if input then newType = input[1] end
    else
        local input = PugTargets_ShowInput({
            header = PugLang("QuestionType"),
            submitText = PugLang("Save"),
            inputs = {
                {
                    text = PugLang("Type"),
                    name = "questionType",
                    type = "select",
                    default = PugGetApplicationQuestionType(question),
                    options = {
                        { value = "choice", text = PugLang("MultipleChoice") },
                        { value = "text", text = PugLang("WrittenResponse") },
                    }
                }
            }
        })
        if input then newType = input.questionType end
    end

    if newType ~= "choice" and newType ~= "text" then
        TriggerEvent("Pug:Client:EditQuestion", Data.data)
        BusinessNotify('Edit cancelled', 'error')
        return
    end

    question.type = newType
    if newType == "choice" then
        PugEnsureApplicationChoiceAnswers(question)
    end

    TriggerServerEvent('Pug:server:SaveApplications', Data.data.data.args.Info.Business, applicationData)
    TriggerEvent("Pug:Client:EditQuestion", Data.data)
end)



RegisterNetEvent("Pug:Client:AddQuestion", function(Data)
    if not Data or not Data.args or not Data.args.Info then
        return
    end

    local job = Data.args.Info.Business

    local applicationData = Data.args.Info.ApplicationData or {}

    local questionType = "choice"
    local questionText = nil

    if Config.Input == "ox_lib" then
        local input = lib.inputDialog(PugLang("AddApplicationQuestion"), {
            {
                label = PugLang("QuestionType"),
                name = 'questionType',
                type = 'select',
                default = 'choice',
                options = {
                    { value = 'choice', label = PugLang("MultipleChoice") },
                    { value = 'text', label = PugLang("WrittenResponse") },
                }
            },
            {
                label = PugLang("QuestionPrompt"),
                name = 'questionText',
                type = 'textarea',
                placeholder = PugLang("EnterApplicationQuestionPlaceholder")
            }
        })
        if input then
            questionType = input[1] or "choice"
            questionText = input[2]
        else
            TriggerEvent("Pug:Client:EditApplication", Data)
            BusinessNotify(PugLang("QuestionCreationCancelled"), 'error')
            return
        end
    else
        local input = PugTargets_ShowInput({
            header = PugLang("AddApplicationQuestion"),
            submitText = PugLang("Add"),
            inputs = {
                {
                    text = PugLang("QuestionType"),
                    name = "questionType",
                    type = "select",
                    default = "choice",
                    options = {
                        { value = "choice", text = PugLang("MultipleChoice") },
                        { value = "text", text = PugLang("WrittenResponse") },
                    }
                },
                {
                    text = PugLang("QuestionPrompt"),
                    name = "questionText",
                    type = "text",
                }
            }
        })
        if input then
            questionType = input.questionType or "choice"
            questionText = input.questionText
        else
            TriggerEvent("Pug:Client:EditApplication", Data)
            BusinessNotify(PugLang("QuestionCreationCancelled"), 'error')
            return
        end
    end

    if questionType ~= "choice" and questionType ~= "text" then questionType = "choice" end
	table.insert(applicationData, PugDefaultApplicationQuestion(questionType, questionText and questionText ~= "" and questionText or nil))

	Data.args.Info.ApplicationData = applicationData
    TriggerServerEvent('Pug:server:SaveApplications', job, applicationData)

    TriggerEvent("Pug:Client:EditApplication", Data)
end)

RegisterNetEvent("Pug:Client:EditAnswers", function(Data)
    if not Data or not Data.index or not Data.data then
        print("NO DATA")
        return
    end

    local questionIndex = Data.index
    local applicationData = Data.data.data.args.Info.ApplicationData
    local question = applicationData[questionIndex]
    if PugGetApplicationQuestionType(question) ~= "choice" then
        BusinessNotify('Written response questions do not use answer options.', 'error')
        TriggerEvent("Pug:Client:EditQuestion", Data.data)
        return
    end
    PugEnsureApplicationChoiceAnswers(question)
    local answers = question.answers
    local menu = {}

    if Config.Menu == "ox_lib" then
        for k, v in pairs(answers) do
			if k ~= "correct" then
				menu[#menu + 1] = {
					title = "Answer " .. k,
					icon = "fa-solid fa-circle-question",
					iconColor = "orange",
					description = v,
					event = "Pug:Client:EditSingleAnswer",
					args = { index = questionIndex, key = k, data = Data }
				}
			end
        end
        for k, v in pairs(answers) do
			if k == "correct" then
				menu[#menu + 1] = {
					title = string.upper(k).." Answer",
					description = v,
					icon = "fa-solid fa-check",
					iconColor = "green",
					event = "Pug:Client:EditSingleAnswer",
					args = { index = questionIndex, key = k, data = Data }
				}
			end
        end
        lib.registerContext({
            id = 'edit_answers_menu',
            title = 'Edit Answers',
            menu = 'edit_question_menu',
            options = menu
        })
        lib.showContext('edit_answers_menu')
    else
        for k, v in pairs(answers) do
			if k ~= "correct" then
				menu[#menu + 1] = {
					header = "Answer " .. k,
					txt = v,
					icon = "fa-solid fa-circle-question",
					params = {
						event = "Pug:Client:EditSingleAnswer",
						args = { index = questionIndex, key = k, data = Data }
					}
				}
			end
        end
        for k, v in pairs(answers) do
			if k == "correct" then
				menu[#menu + 1] = {
					header = string.upper(k).." ANSWER",
					txt = v,
					icon = "fa-solid fa-check",
					params = {
						event = "Pug:Client:EditSingleAnswer",
						args = { index = questionIndex, key = k, data = Data }
					}
				}
			end
        end
        menu[#menu + 1] = {
            header = "Back",
            txt = "",
            params = {
                event = "Pug:Client:EditQuestion",
                args = Data.data
            }
        }

		exports[Config.Menu]:openMenu(menu)
    end
end)


RegisterNetEvent("Pug:Client:EditSingleAnswer", function(Data)
    if not Data or not Data.index or not Data.key or not Data.data then
        print("NO DATA")
        return
    end

    local questionIndex = Data.index
    local answerKey = Data.key
    local applicationData = Data.data.data.data.args.Info.ApplicationData
    local question = applicationData[questionIndex]
    if not question or PugGetApplicationQuestionType(question) ~= "choice" then
        BusinessNotify('Written response questions do not use answer options.', 'error')
        TriggerEvent("Pug:Client:EditQuestion", Data.data.data)
        return
    end
    PugEnsureApplicationChoiceAnswers(question)
    local answer = question.answers[answerKey]

    if Config.Input == "ox_lib" then
        local input
        if answerKey == "correct" then
            local options = {}
            for key, _ in pairs(question.answers) do
                if key ~= "correct" then
                    options[#options + 1] = { value = key, label = key:upper() }
                end
            end

            input = lib.inputDialog(PugLang("EditAnswer"), {
                {
                    label = PugLang("SelectCorrectAnswer"),
                    name = 'newAnswer',
                    type = 'select',
                    options = options,
                    placeholder = PugLang("SelectCorrectAnswerPlaceholder")
                }
            })
        else
            input = lib.inputDialog(PugLang("EditAnswer"), {
                {
                    label = PugLang("EditAnswer"),
                    name = 'newAnswer',
                    type = 'textarea',
                    default = answer,
                    placeholder = PugLang("EnterNewAnswerPlaceholder")
                }
            })
        end

        if input then
            local newAnswer = input[1]
            if newAnswer and newAnswer ~= "" then
                question.answers[answerKey] = newAnswer
                
                TriggerServerEvent('Pug:server:SaveApplications', Data.data.data.data.args.Info.Business, applicationData)
                TriggerEvent("Pug:Client:EditAnswers", { index = questionIndex, data = Data.data.data })
            else
                BusinessNotify(PugLang("InvalidAnswerProvided"), 'error')
            end
        else
            BusinessNotify(PugLang("EditCancelled"), 'error')
            TriggerEvent("Pug:Client:EditAnswers", { index = questionIndex, data = Data.data.data })
        end
    else
        if answerKey == "correct" then
            local options = {}
            for key, _ in pairs(question.answers) do
                if key ~= "correct" then
                    options[#options + 1] = { value = key, text = key:upper() }
                end
            end

            local input = PugTargets_ShowInput({
                header = PugLang("SelectCorrectAnswer"),
                submitText = PugLang("Save"),
                inputs = {
                    {
                        text = PugLang("CorrectAnswer"),
                        name = "newAnswer",
                        type = "select",
                        options = options
                    }
                }
            })
			if input then
				local newAnswer = input.newAnswer
				if newAnswer and newAnswer ~= "" then
					question.answers[answerKey] = newAnswer
					TriggerServerEvent('Pug:server:SaveApplications', Data.data.data.data.args.Info.Business, applicationData)
					TriggerEvent("Pug:Client:EditAnswers", { index = questionIndex, data = Data.data.data })
				else
					BusinessNotify(PugLang("InvalidAnswerProvided"), 'error')
				end
			else
				BusinessNotify(PugLang("EditCancelled"), 'error')
				TriggerEvent("Pug:Client:EditAnswers", { index = questionIndex, data = Data.data.data })
			end
        else
			local input = PugTargets_ShowInput({
                header = PugLang("EditAnswer"),
                submitText = PugLang("Save"),
                inputs = {
                    {
                        text = PugLang("Answer"),
                        name = "newAnswer",
                        type = "text",
                        default = answer
                    }
                }
            })
			if input then
				local newAnswer = input.newAnswer
				if newAnswer and newAnswer ~= "" then
					question.answers[answerKey] = newAnswer
					TriggerServerEvent('Pug:server:SaveApplications', Data.data.data.data.args.Info.Business, applicationData)
					TriggerEvent("Pug:Client:EditAnswers", { index = questionIndex, data = Data.data.data })
				else
					BusinessNotify(PugLang("InvalidAnswerProvided"), 'error')
				end
			else
				BusinessNotify(PugLang("EditCancelled"), 'error')
				TriggerEvent("Pug:Client:EditAnswers", { index = questionIndex, data = Data.data.data })
			end
        end
    end
end)



RegisterNetEvent("Pug:Client:EditCurrentQuestion", function(Data)
    if not Data or not Data.index or not Data.data then
        print("NO DATA")
        return
    end

    local questionIndex = Data.index
    local applicationData = Data.data.data.args.Info.ApplicationData

    if Config.Input == "ox_lib" then
        local input = lib.inputDialog(PugLang("EditQuestion"), {
            {
                label = PugLang("EditQuestion"),
                name = 'newQuestion',
                type = 'textarea',
                default = applicationData[questionIndex].question,
                placeholder = PugLang("EnterNewQuestionPlaceholder"),
            }
        })

        if input then
            local newQuestion = input[1]
            if newQuestion and newQuestion ~= "" then
                applicationData[questionIndex].question = newQuestion
                TriggerServerEvent('Pug:server:SaveApplications', Data.data.data.args.Info.Business, applicationData)
                TriggerEvent("Pug:Client:EditApplication", Data.data.data)
            else
                BusinessNotify(PugLang("InvalidQuestionProvided"), 'error')
            end
        else
			TriggerEvent("Pug:Client:EditQuestion", Data.data)
            BusinessNotify(PugLang("EditCancelled"), 'error')
        end
    else
        local input = PugTargets_ShowInput({
            header = PugLang("EditQuestion"),
            submitText = PugLang("Save"),
            inputs = {
                {
                    text = PugLang("QuestionPrompt"),
                    name = "newQuestion",
                    type = "text",
                    default = applicationData[questionIndex].question
                }
            }
		})

		if input then
			local newQuestion = input.newQuestion
			if newQuestion and newQuestion ~= "" then
				applicationData[questionIndex].question = newQuestion
				TriggerServerEvent('Pug:server:SaveApplications', Data.data.data.args.Info.Business, applicationData)
				TriggerEvent("Pug:Client:EditApplication", Data.data.data)
			else
				BusinessNotify(PugLang("InvalidQuestionProvided"), 'error')
			end
		else
			TriggerEvent("Pug:Client:EditQuestion", Data.data)
			BusinessNotify(PugLang("EditCancelled"), 'error')
		end
    end
end)

RegisterNetEvent("Pug:Client:TakeApplication", function(Data)
    if not Data or not Data.args or not Data.args.Info then
        return
    end

    local questions = Data.args.Info.ApplicationData
	local testResults = Data.args.Info.TestResults
	if not questions then BusinessNotify(PugLang("ApplicationNotAvailableYet"), 'error') return end
	local playerData
	if Framework == "ESX" then
		Config.FrameworkFunctions.TriggerCallback('Pug:server:GetESXPlayerDataBusiness', function(Data)
			if Data then
				playerData = Data
			end
		end)
	else
		playerData = Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData
	end
	while not playerData do Wait(100) end
	local Taken
	if testResults ~= nil then
		if #testResults >= 1 then
			for _, application in ipairs(testResults) do
				if application.firstName .. " " .. application.lastName == playerData.charinfo.firstname .. " " .. playerData.charinfo.lastname then
					Taken = true
					break
				end
			end
		end
	end
	if Taken then
		BusinessNotify(PugLang("ApplicationUnderReview"), 'error')
		return
	end
    if #questions < 1 then
        BusinessNotify(PugLang("ApplicationNotAvailableYet"), 'error')
        return
    end

    local generatedQuestions = PugBuildApplicationQuizQuestions(questions)
    if #generatedQuestions < 1 then
        BusinessNotify(PugLang("ApplicationQuestionsNotConfigured"), 'error')
        return
    end

    local totalQuestions = #generatedQuestions
    local scoredQuestions, writtenQuestions = PugCountApplicationQuestionTypes(generatedQuestions)
    local home = {
        minimum = scoredQuestions > 0 and math.max(scoredQuestions - 1, 0) or 0,
        passed = 'Test Passed! Wait for an email from the employer to be hired.',
        failed = 'Test Failed! Better luck next time.',
        title = 'Application Test For '..string.upper(Data.args.Info.Business),
        subtitle = 'Test Application',
        description = 'Complete this test to apply for '..string.upper(Data.args.Info.Business),
    }

    local result = PugStartBusinessApplicationQuiz(home, generatedQuestions)
    if not result or result.cancelled then
        BusinessNotify(PugLang("ApplicationCancelled"), 'error')
        return
    end

    local correct = PugGetApplicationQuizScore(generatedQuestions, result.answers)
    local passed = scoredQuestions > 0 and correct >= home.minimum
    local needsManualReview = writtenQuestions > 0 or scoredQuestions == 0
    local status = needsManualReview and "Pending Review" or (passed and "Passed" or "Failed")

    local applicant = {
        firstName = playerData.charinfo.firstname,
        lastName = playerData.charinfo.lastname,
        citizenID = playerData.charinfo.citizenid,
        results = {
            correct = correct,
            questions = scoredQuestions,
            totalQuestions = totalQuestions,
            written = writtenQuestions,
        },
        responses = PugBuildApplicationResponses(generatedQuestions, result.answers),
        status = status,
    }

    Data.args.Info.TestResults = Data.args.Info.TestResults or {}
    table.insert(Data.args.Info.TestResults, applicant)

    TriggerServerEvent('Pug:server:SaveApplications', Data.args.Info.Business, Data.args.Info.ApplicationData, Data.args.Info.TestResults)

    if needsManualReview then
        BusinessNotify(PugLang("ApplicationSubmitted"), 'success')
    elseif passed then
        BusinessNotify(PugLang("TestPassed", correct, totalQuestions), 'success')
    else
        BusinessNotify(PugLang("TestFailed", correct, scoredQuestions), 'error')
    end
end)

RegisterNetEvent("Pug:Client:ViewApplicationDetails", function(Data)
    if not Data or not Data.args or not Data.args.Info then
        return
    end

    local testResults = Data.args.Info.TestResults
    local menu = {}

    if Config.Menu == "ox_lib" then
		if testResults ~= nil then
			if #testResults >= 1 then
				for spot, application in ipairs(testResults) do
                    menu[#menu + 1] = {
                        title = application.firstName .. " " .. application.lastName,
                        icon = "fa-solid fa-user",
                        iconColor = "blue",
                        description = PugApplicationResultSummary(application),
                        arrow = true,
                        event = "Pug:Client:ViewSingleApplication",
                        args = { application = application, Data = Data, Spot = spot }
                    }
				end
			else
				menu[#menu + 1] = {
					title = "No Results",
					description = "Nothing...",
                    icon = "fa-solid fa-circle-info",
                    disabled = true,
				}
			end
		else
			menu[#menu + 1] = {
				title = "No Results",
				description = "Nothing...",
                icon = "fa-solid fa-circle-info",
                disabled = true,
			}
		end

        lib.registerContext({
            id = 'view_application_details_menu',
            title = 'Submitted Applications',
            menu = 'application_menu',
            options = menu
        })
        lib.showContext('view_application_details_menu')
    else
		if testResults ~= nil then
			if #testResults >= 1 then
				for spot, application in ipairs(testResults) do
                    menu[#menu + 1] = {
                        header = application.firstName .. " " .. application.lastName,
                        txt = PugApplicationResultSummary(application),
                        icon = "fa-solid fa-user",
                        params = {
                            event = "Pug:Client:ViewSingleApplication",
                            args = { application = application, Data = Data, Spot = spot }
                        }
                    }
				end
				menu[#menu + 1] = {
					header = "Back",
					txt = "",
					params = {
						event = "Pug:Client:DoBusinessApplicationLogic",
						args = Data
					}
				}
			else
				menu[#menu + 1] = {
					header = "No Results",
					txt = "Nothing...",
					params = {
						event = "Pug:Client:DoBusinessApplicationLogic",
						args = Data
					}
				}
				menu[#menu + 1] = {
					header = "Back",
					txt = "",
					params = {
						event = "Pug:Client:DoBusinessApplicationLogic",
						args = Data
					}
				}
			end
		else
			menu[#menu + 1] = {
				header = "No Results",
				txt = "Nothing...",
				params = {
					event = "Pug:Client:DoBusinessApplicationLogic",
					args = Data
				}
			}
			menu[#menu + 1] = {
				header = "Back",
				txt = "",
				params = {
					event = "Pug:Client:DoBusinessApplicationLogic",
					args = Data
				}
			}
		end

        exports[Config.Menu]:openMenu(menu)
    end
end)

RegisterNetEvent("Pug:Client:ViewSingleApplication", function(Data)
    if not Data or not Data.application then
        return
    end

    local application = Data.application
    local responses = application.responses or {}
    local menu = {}

    if Config.Menu == "ox_lib" then
        menu[#menu + 1] = {
            title = application.firstName .. " " .. application.lastName,
            description = PugApplicationResultSummary(application),
            icon = "fa-solid fa-file-lines",
            iconColor = "teal",
            disabled = true,
        }

        if #responses > 0 then
            for i, response in ipairs(responses) do
                menu[#menu + 1] = {
                    title = PugLang("ShortQuestionNumberType", tostring(i), response.type == "text" and PugLang("WrittenResponse") or PugLang("MultipleChoice")),
                    description = tostring(response.question or PugLang("QuestionPrompt")) .. "\n" .. PugLang("AnswerWithValue", PugApplicationResponseSummary(response)),
                    icon = response.type == "text" and "fa-solid fa-align-left" or "fa-solid fa-list-check",
                    iconColor = response.type == "text" and "yellow" or (response.isCorrect and "green" or "red"),
                    disabled = true,
                }
            end
        else
            menu[#menu + 1] = {
                title = "No saved responses",
                description = "This application was submitted before response details were stored.",
                icon = "fa-solid fa-circle-info",
                disabled = true,
            }
        end

        menu[#menu + 1] = {
            title = "Accept Application",
            description = "Send an acceptance email and remove this submission",
            icon = "fa-solid fa-check",
            iconColor = "green",
            event = "Pug:Client:AcceptApplication",
            args = Data
        }

        menu[#menu + 1] = {
            title = "Reject Application",
            description = "Send a rejection email and remove this submission",
            icon = "fa-solid fa-xmark",
            iconColor = "red",
            event = "Pug:Client:RejectApplication",
            args = Data
        }

        lib.registerContext({
            id = 'view_single_application_menu',
            title = 'Applicant Details',
            menu = 'view_application_details_menu',
            options = menu
        })
        lib.showContext('view_single_application_menu')
    else
        menu[#menu + 1] = {
            header = application.firstName .. " " .. application.lastName,
            txt = PugApplicationResultSummary(application),
            icon = "fa-solid fa-file-lines",
            isMenuHeader = true,
        }

        if #responses > 0 then
            for i, response in ipairs(responses) do
                menu[#menu + 1] = {
                    header = PugLang("ShortQuestionNumberType", tostring(i), response.type == "text" and PugLang("WrittenResponse") or PugLang("MultipleChoice")),
                    txt = tostring(response.question or PugLang("QuestionPrompt")) .. " | " .. PugLang("AnswerWithValue", PugApplicationResponseSummary(response)),
                    icon = response.type == "text" and "fa-solid fa-align-left" or "fa-solid fa-list-check",
                    isMenuHeader = true,
                }
            end
        else
            menu[#menu + 1] = {
                header = "No saved responses",
                txt = "This application was submitted before response details were stored.",
                icon = "fa-solid fa-circle-info",
                isMenuHeader = true,
            }
        end

        menu[#menu + 1] = {
            header = "Accept Application",
            txt = "Send an acceptance email and remove this submission",
            icon = "fa-solid fa-check",
            params = {
                event = "Pug:Client:AcceptApplication",
                args = Data
            }
        }

        menu[#menu + 1] = {
            header = "Reject Application",
            txt = "Send a rejection email and remove this submission",
            icon = "fa-solid fa-xmark",
            params = {
                event = "Pug:Client:RejectApplication",
                args = Data
            }
        }

        menu[#menu + 1] = {
            header = "Back",
            txt = "",
            params = {
                event = "Pug:Client:ViewApplicationDetails",
                args = Data.Data
            }
        }

        exports[Config.Menu]:openMenu(menu)
    end
end)

RegisterNetEvent("Pug:Client:AcceptApplication", function(Data)
    if not Data or not Data.Data.args.Info.TestResults then
        print("NO")
        return
    end

    local application = Data.application

    if Config.Input == "ox_lib" then
        local Input2 = {}
        Input2[#Input2 + 1] = {
            label = PugLang("EmailSubject"),
            name = "subject",
            type = "input",
            default = PugLang("ApplicationAccepted")
        }
        Input2[#Input2 + 1] = {
            label = PugLang("EmailMessage"),
            name = "message",
            type = "textarea",
            default = PugLang("ApplicationAcceptedDefault", Data.Data.args.Info.Business)
        }

        local Input = lib.inputDialog(PugLang("SendEmailToApplicant"), Input2)

        if Input then
            local emailData = {
                sender = tostring(Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData.charinfo.firstname).. " "..tostring(Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData.charinfo.lastname),
				subject = Input[1],
                message = Input[2]
            }
			if GetResourceState("roadphone") == 'started' then
				-- exports['roadphone']:sendMail(emailData)
			elseif GetResourceState("lb-phone") == 'started' then
				TriggerServerEvent("Pug:Server:SendLbPhoneMailBusiness", tostring(application.citizenID), emailData)
			elseif GetResourceState("qs-smartphone") == 'started' then
				TriggerServerEvent('qs-smartphone:server:sendNewMail', {
					sender = emailData.sender,
					subject = emailData.subject,
					message = emailData.message,
					button = {}
				})
			elseif GetResourceState("okokPhone") == 'started' then
				TriggerServerEvent("Pug:Server:SendOkPhoneMailBusiness", tostring(application.citizenID), emailData)
			elseif GetResourceState("yseries") == 'started' then
        		TriggerServerEvent("Pug:Server:SendyseriesMailBusiness", tostring(application.citizenID), emailData)
			else
				TriggerServerEvent('jpr-phonesystem:server:sendEmail', tostring(application.citizenID), emailData)
				TriggerServerEvent('qb-phone:server:sendNewEventMail', tostring(application.citizenID), emailData)
			end
            
            table.remove(Data.Data.args.Info.TestResults, Data.Spot)

            
            TriggerServerEvent('Pug:server:SaveApplications', Data.Data.args.Info.Business, Data.Data.args.Info.ApplicationData, Data.Data.args.Info.TestResults)
            BusinessNotify(PugLang("ApplicationAcceptedEmailSent"), 'success')
        else
            print("Email input canceled")
        end
    else
        local Input2 = {
            inputs = {}
        }
        Input2.inputs[#Input2.inputs + 1] = {
            text = PugLang("EmailSubject"),
            name = "subject",
            type = "text",
            isRequired = true,
            default = PugLang("ApplicationAccepted")
        }
        Input2.inputs[#Input2.inputs + 1] = {
            text = PugLang("EmailMessage"),
            name = "message",
            type = "text",
            isRequired = true,
            default = PugLang("ApplicationAcceptedDefault", Data.Data.args.Info.Business)
        }

        local Input = PugTargets_ShowInput({
            header = PugLang("SendEmailToApplicant"),
            submitText = PugLang("Submit"),
            inputs = Input2.inputs
        })

        if Input then
            local emailData = {
                sender = tostring(Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData.charinfo.firstname).. " "..tostring(Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData.charinfo.lastname),
                subject = Input.subject,
                message = Input.message
            }
			if GetResourceState("roadphone") == 'started' then
				-- exports['roadphone']:sendMail(emailData)
			elseif GetResourceState("lb-phone") == 'started' then
				TriggerServerEvent("Pug:Server:SendLbPhoneMailBusiness", tostring(application.citizenID), emailData)
			elseif GetResourceState("qs-smartphone") == 'started' then
				TriggerServerEvent('qs-smartphone:server:sendNewMail', {
					sender = emailData.sender,
					subject = emailData.subject,
					message = emailData.message,
					button = {}
				})
			elseif GetResourceState("okokPhone") == 'started' then
				TriggerServerEvent("Pug:Server:SendOkPhoneMailBusiness", tostring(application.citizenID), emailData)
			elseif GetResourceState("yseries") == 'started' then
        		TriggerServerEvent("Pug:Server:SendyseriesMailBusiness", tostring(application.citizenID), emailData)
			else
				
				TriggerServerEvent('jpr-phonesystem:server:sendEmail', tostring(application.citizenID), emailData)
				TriggerServerEvent('qb-phone:server:sendNewEventMail', tostring(application.citizenID), emailData)
			end

            table.remove(Data.Data.args.Info.TestResults, Data.Spot)

            TriggerServerEvent('Pug:server:SaveApplications', Data.Data.args.Info.Business, Data.Data.args.Info.ApplicationData, Data.Data.args.Info.TestResults)
            BusinessNotify(PugLang("ApplicationAcceptedEmailSent"), 'success')
        else
            print("Email input canceled")
        end
    end
end)

RegisterNetEvent("Pug:Client:RejectApplication", function(Data)
    if not Data or not Data.Data.args.Info.TestResults then
        print("NO")
        return
    end

    local application = Data.application

    if Config.Input == "ox_lib" then
        local Input2 = {}
        Input2[#Input2 + 1] = {
            label = PugLang("EmailSubject"),
            name = "subject",
            type = "input",
            default = PugLang("ApplicationRejected")
        }
        Input2[#Input2 + 1] = {
            label = PugLang("EmailMessage"),
            name = "message",
            type = "textarea",
            default = PugLang("ApplicationRejectedDefault", Data.Data.args.Info.Business)
        }

        local Input = lib.inputDialog(PugLang("SendEmailToApplicant"), Input2)

        if Input then
            local emailData = {
                sender = tostring(Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData.charinfo.firstname).. " "..tostring(Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData.charinfo.lastname),
                subject = Input[1],
                message = Input[2]
            }

			if GetResourceState("roadphone") == 'started' then
				-- exports['roadphone']:sendMail(emailData)
			elseif GetResourceState("lb-phone") == 'started' then
				TriggerServerEvent("Pug:Server:SendLbPhoneMailBusiness", tostring(application.citizenID), emailData)
			elseif GetResourceState("qs-smartphone") == 'started' then
				TriggerServerEvent('qs-smartphone:server:sendNewMail', {
					sender = emailData.sender,
					subject = emailData.subject,
					message = emailData.message,
					button = {}
				})
			elseif GetResourceState("okokPhone") == 'started' then
				TriggerServerEvent("Pug:Server:SendOkPhoneMailBusiness", tostring(application.citizenID), emailData)
			elseif GetResourceState("yseries") == 'started' then
        		TriggerServerEvent("Pug:Server:SendyseriesMailBusiness", tostring(application.citizenID), emailData)
			else
				TriggerServerEvent('jpr-phonesystem:server:sendEmail', tostring(application.citizenID), emailData)
				TriggerServerEvent('qb-phone:server:sendNewEventMail', tostring(application.citizenID), emailData)
			end

            table.remove(Data.Data.args.Info.TestResults, Data.Spot)

            TriggerServerEvent('Pug:server:SaveApplications', Data.Data.args.Info.Business, Data.Data.args.Info.ApplicationData, Data.Data.args.Info.TestResults)
            BusinessNotify(PugLang("ApplicationRejectedEmailSent"), 'error')
        else
            print("Email input canceled")
        end
    else
        local Input2 = {
            inputs = {}
        }
        Input2.inputs[#Input2.inputs + 1] = {
            text = PugLang("EmailSubject"),
            name = "subject",
            type = "text",
            isRequired = true,
            default = PugLang("ApplicationRejected")
        }
        Input2.inputs[#Input2.inputs + 1] = {
            text = PugLang("EmailMessage"),
            name = "message",
            type = "text",
            isRequired = true,
            default = PugLang("ApplicationRejectedDefault", Data.Data.args.Info.Business)
        }

        local Input = PugTargets_ShowInput({
            header = PugLang("SendEmailToApplicant"),
            submitText = PugLang("Submit"),
            inputs = Input2.inputs
        })

        if Input then
            local emailData = {
                sender = tostring(Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData.charinfo.firstname).. " "..tostring(Config.FrameworkFunctions.GetPlayer(true, false, true).PlayerData.charinfo.lastname), 
                subject = Input.subject,
                message = Input.message
            }

			if GetResourceState("roadphone") == 'started' then
				-- exports['roadphone']:sendMail(emailData)
			elseif GetResourceState("lb-phone") == 'started' then
				TriggerServerEvent("Pug:Server:SendLbPhoneMailBusiness", tostring(application.citizenID), emailData)
			elseif GetResourceState("qs-smartphone") == 'started' then
				TriggerServerEvent('qs-smartphone:server:sendNewMail', {
					sender = emailData.sender,
					subject = emailData.subject,
					message = emailData.message,
					button = {}
				})
			elseif GetResourceState("qs-smartphone-pro") == 'started' then
				TriggerServerEvent('phone:sendNewMail', {
					sender = emailData.sender,
					subject = emailData.subject,
					message = emailData.message,
					button = {}
				})
			elseif GetResourceState("okokPhone") == 'started' then
				TriggerServerEvent("Pug:Server:SendOkPhoneMailBusiness", tostring(application.citizenID), emailData)
			elseif GetResourceState("yseries") == 'started' then
        		TriggerServerEvent("Pug:Server:SendyseriesMailBusiness", tostring(application.citizenID), emailData)
			else
				TriggerServerEvent('jpr-phonesystem:server:sendEmail', tostring(application.citizenID), emailData)
				TriggerServerEvent('qb-phone:server:sendNewEventMail', tostring(application.citizenID), emailData)
			end

            table.remove(Data.Data.args.Info.TestResults, Data.Spot)

            TriggerServerEvent('Pug:server:SaveApplications', Data.Data.args.Info.Business, Data.Data.args.Info.ApplicationData, Data.Data.args.Info.TestResults)
            BusinessNotify(PugLang("ApplicationRejectedEmailSent"), 'error')
        else
            print("Email input canceled")
        end
    end
end)
------------------------------

---------- [MENUIMAGE] ----------
RegisterNetEvent("Pug:client:CreateAllTargetsmenuimage", function(Data, Bool)
    PugTargets_RegisterSphereFeature({
        feature = "menuimage",
        data = Data,
        store = MenuimageTargets,
        options = {
            {
                nameSuffix = "view",
                event = "Pug:Client:DoBusinessMenuimageLogic",
                icon = "fa-solid fa-image",
                label = Config.LangT["ViewImage"] or "View Image",
                locked = false,
            },
            {
                nameSuffix = "change",
                event = "Pug:Client:ChangeBusinessImage",
                icon = "fa-solid fa-arrow-right-arrow-left",
                label = Config.LangT["ChangeImage"],
                locked = true,
            },
        },
    })
end)
RegisterNetEvent("Pug:Client:DoBusinessMenuimageLogic", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	if Info.Image ~= nil then
		AddPropToPlayer(Config.MagazineProp, 6286, 0.15, 0.03, -0.040, 0.0, 180.0, 90.0, PlayerPedId())
		loadAnimDict("cellphone@")
		TaskPlayAnim(PlayerPedId(), "cellphone@", "cellphone_text_read_base", 2.0, 2.0, -1, 51, 1.0, 0, 0, 0)
		
		SetNuiFocus(true, true)
		SendNUIMessage({
			type = "ShowImage",
			Image = Info.Image,
		})
		while IsNuiFocused() do Wait(100) end
		DestroyAllProps()
		StopAnimTask(PlayerPedId(), "cellphone@", "cellphone_text_read_base", 1.0)
	else
		BusinessNotify(BusinessTranslate("NoImage"), "error")
	end
end)
RegisterNetEvent("Pug:Client:ChangeBusinessImage", function(Data)
    Data = PugTargets_NormalizeEventData(Data)
	local Info = Data.args.Info
	if Config.Input == "ox_lib" then
        local Input2 = {}
        Input2[#Input2 + 1] = {
            label = "Image Link - (Use fivemanage.com/upload)",
            name = "subject",
            type = "input",
			default = Info.Image or " "
        }
		local Input = lib.inputDialog("Change Menu Image", Input2)

        if Input then
			local Image = Input[1]
			local NewInfo = {
				Business = Info.Business,
				Feature = "menuimage",
				Target = Info.Target,
				PedCoords = Info.PedCoords,
				Animation = Info.Animation,
				Heading = Info.Heading,
				Image = Input[1],
			}
			TriggerServerEvent("Pug:server:AttemptToRemoveZone", NewInfo)
			Wait(500)
			TriggerServerEvent("Pug:server:AddNewFeatureLocation", NewInfo)
            BusinessNotify('Image Updated', 'success')
        end
	else
        local Input2 = {
            inputs = {}
        }
        Input2.inputs[#Input2.inputs + 1] = {
            text = "Image Link",
            name = "subject",
            type = "text",
            isRequired = true,
            default = Info.Image or " "
        }
        local Input = PugTargets_ShowInput({
            header = "Change Image",
            submitText = "Submit",
            inputs = Input2.inputs
        })

        if Input then
			local Image = Input.subject
			local NewInfo = {
				Business = Info.Business,
				Feature = "menuimage",
				Target = Info.Target,
				PedCoords = Info.PedCoords,
				Animation = Info.Animation,
				Heading = Info.Heading,
				Image = Input[1],
			}
			TriggerServerEvent("Pug:server:AttemptToRemoveZone", NewInfo)
			Wait(500)
			TriggerServerEvent("Pug:server:AddNewFeatureLocation", NewInfo)
            BusinessNotify('Image Updated', 'success')
		end
	end
end)
------------------------------

---------- [ADVERTISE BOARD] ----------
function PugAdvertiseBoardVec(coords)
    if type(coords) ~= "table" or coords.x == nil or coords.y == nil or coords.z == nil then
        return nil
    end
    return vector3(coords.x, coords.y, coords.z)
end

function PugAdvertiseBoardCenter(info)
    local topLeft = PugAdvertiseBoardVec(info and info.Target)
    local bottomRight = PugAdvertiseBoardVec(info and info.SecondCoords)
    if not topLeft then return nil end
    if not bottomRight then return topLeft end
    return vector3(
        (topLeft.x + bottomRight.x) / 2.0,
        (topLeft.y + bottomRight.y) / 2.0,
        (topLeft.z + bottomRight.z) / 2.0
    )
end

function PugAdvertiseBoardCorners(info)
    local topLeft = PugAdvertiseBoardVec(info and info.Target)
    local bottomRight = PugAdvertiseBoardVec(info and info.SecondCoords)
    if not topLeft or not bottomRight then return nil end

    local topRight = vector3(bottomRight.x, bottomRight.y, topLeft.z)
    local bottomLeft = vector3(topLeft.x, topLeft.y, bottomRight.z)
    return topLeft, topRight, bottomRight, bottomLeft
end

function PugAdvertiseBoardMetrics(info, playerCoords)
    local topLeft = PugAdvertiseBoardVec(info and info.Target)
    local bottomRight = PugAdvertiseBoardVec(info and info.SecondCoords)
    if not topLeft or not bottomRight then return nil end

    local center = PugAdvertiseBoardCenter(info)
    local widthMeters = #(vector3(topLeft.x, topLeft.y, topLeft.z) - vector3(bottomRight.x, bottomRight.y, topLeft.z))
    local heightMeters = math.abs(topLeft.z - bottomRight.z)
    if widthMeters < 0.15 then widthMeters = #(bottomRight - topLeft) end
    if heightMeters < 0.15 then heightMeters = math.max(0.6, widthMeters * 0.5625) end

    local distance = #(playerCoords - center)
    local scale = 0.32 / math.max(distance, 1.0)
    local screenWidth = math.min(0.75, math.max(0.03, widthMeters * scale))
    local screenHeight = math.min(0.55, math.max(0.02, heightMeters * scale))

    return center, screenWidth, screenHeight
end

function PugAdvertiseBoardUrlEncode(str)
    return tostring(str or ""):gsub("([^%w%-_%.~])", function(char)
        return string.format("%%%02X", string.byte(char))
    end)
end

function PugAdvertiseBoardDuiUrl(url)
    url = tostring(url or "")
    local resource = GetCurrentResourceName()
    local nuiUrl = ("https://cfx-nui-%s/html/advertiseboard/advertiseboard.html"):format(resource)
    if url == "" or url == "none" then
        return nuiUrl
    end
    return nuiUrl .. "?image=" .. PugAdvertiseBoardUrlEncode(url)
end

function PugAdvertiseBoardDestroyDui(key)
    local duiData = AdvertiseBoardDuis[key]
    if type(duiData) == "table" and duiData.dui then
        DestroyDui(duiData.dui)
    end
    AdvertiseBoardDuis[key] = nil
end

function PugAdvertiseBoardEnsureDui(key, info)
    local url = tostring((info and info.UrlLink) or "none")
    local current = AdvertiseBoardDuis[key]
    if current and current.url == url then
        return current
    end

    PugAdvertiseBoardDestroyDui(key)

    local safeKey = tostring(math.abs(GetHashKey(tostring(key))))
    local txdName = "pug_ad_" .. safeKey
    local txnName = "pug_ad_tex"
    local txd = CreateRuntimeTxd(txdName)
    local dui = CreateDui(PugAdvertiseBoardDuiUrl(url), 1280, 720)
    local duiHandle = GetDuiHandle(dui)
    CreateRuntimeTextureFromDuiHandle(txd, txnName, duiHandle)

    AdvertiseBoardDuis[key] = {
        dui = dui,
        txd = txdName,
        txn = txnName,
        url = url,
    }

    return AdvertiseBoardDuis[key]
end

function PugAdvertiseBoardFindKey(info)
    if type(info) ~= "table" then return nil end
    if info._BoardKey and AdvertiseBoardBoards[info._BoardKey] then
        return info._BoardKey
    end

    local target = PugAdvertiseBoardVec(info.Target)
    if not target then return nil end

    local job = tostring(info.Business or info.job or ""):lower()
    for key, board in pairs(AdvertiseBoardBoards) do
        local boardJob = tostring(board.Business or board.job or ""):lower()
        local boardTarget = PugAdvertiseBoardVec(board.Target)
        if boardTarget and (job == "" or boardJob == job) and #(boardTarget - target) <= 0.7 then
            return key
        end
    end

    return nil
end

function PugAdvertiseBoardUseMouse(boardKey)
    local board = AdvertiseBoardBoards[boardKey]
    if type(board) ~= "table" then return end

    local duiData = PugAdvertiseBoardEnsureDui(boardKey, board)
    if not duiData or not duiData.dui then return end
    if AdvertiseBoardMouseActive then return end

    AdvertiseBoardMouseActive = true

    CreateThread(function()
        local mouseX = 0
        local mouseY = 0
        local screenW, screenH = math.floor(1920 / 1.5), math.floor(1080 / 1.5)
        local minimumX, maximumX = ((screenW - (screenW / 2)) / 2), (screenW - (screenW / 4))
        local totalX = minimumX - maximumX
        local minimumY, maximumY = ((screenH - (screenH / 2)) / 2), (screenH - (screenH / 4))
        local totalY = minimumY - maximumY

        RequestStreamedTextureDict('fib_pc')
        while not HasStreamedTextureDictLoaded('fib_pc') do Wait(0) end

        while AdvertiseBoardMouseActive do
            Wait(0)

            duiData = AdvertiseBoardDuis[boardKey] or PugAdvertiseBoardEnsureDui(boardKey, board)
            if not duiData or not duiData.dui then
                AdvertiseBoardMouseActive = false
                break
            end

            local normalX = GetControlNormal(0, 239) * screenW
            local normalY = GetControlNormal(0, 240) * screenH

            DisableControlAction(0, 1, true)
            DisableControlAction(0, 2, true)
            DisablePlayerFiring(PlayerPedId(), true)
            DisableControlAction(0, 142, true)
            DisableControlAction(0, 106, true)

            DrawSprite(duiData.txd, duiData.txn, 0.5, 0.5, 0.5, 0.5, 0.0, 255, 255, 255, 255)

            if normalX ~= mouseX or normalY ~= mouseY then
                mouseX = normalX
                mouseY = normalY

                if mouseX < minimumX then mouseX = minimumX end
                if mouseX > maximumX then mouseX = maximumX end
                if mouseY < minimumY then mouseY = minimumY end
                if mouseY > maximumY then mouseY = maximumY end

                local duiX = -screenW * ((mouseX - minimumX) / totalX)
                local duiY = -screenH * ((mouseY - minimumY) / totalY)
                BlockWeaponWheelThisFrame()
                SendDuiMouseMove(duiData.dui, math.floor(duiX), math.floor(duiY))
            end

            DrawSprite('fib_pc', 'arrow', mouseX / screenW, mouseY / screenH, 0.005, 0.01, 0.0, 255, 255, 255, 255)

            if IsControlPressed(0, 177) then
                AdvertiseBoardMouseActive = false
            end
            if IsControlPressed(1, 15) or IsControlPressed(0, 172) then
                SendDuiMouseWheel(duiData.dui, 10, 0)
            end
            if IsControlPressed(1, 14) or IsControlPressed(0, 173) then
                SendDuiMouseWheel(duiData.dui, -10, 0)
            end
            if IsDisabledControlJustPressed(0, 24) then
                SendDuiMouseDown(duiData.dui, 'left')
            elseif IsDisabledControlJustReleased(0, 24) then
                SendDuiMouseUp(duiData.dui, 'left')
                SendDuiMouseUp(duiData.dui, 'right')
            end
            if IsDisabledControlJustPressed(0, 25) then
                SendDuiMouseDown(duiData.dui, 'right')
            elseif IsDisabledControlJustReleased(0, 25) then
                SendDuiMouseUp(duiData.dui, 'right')
            end
        end
    end)
end

function PugAdvertiseBoardDrawDui(board, duiData, center, width, height)
    local topLeft, topRight, bottomRight, bottomLeft = PugAdvertiseBoardCorners(board)
    if topLeft and type(DrawSpritePoly) == "function" then
        DrawSpritePoly(
            topLeft.x, topLeft.y, topLeft.z,
            topRight.x, topRight.y, topRight.z,
            bottomRight.x, bottomRight.y, bottomRight.z,
            255, 255, 255, 255,
            duiData.txd, duiData.txn,
            0.0, 0.0, 1.0,
            1.0, 0.0, 1.0,
            1.0, 1.0, 1.0
        )
        DrawSpritePoly(
            topLeft.x, topLeft.y, topLeft.z,
            bottomRight.x, bottomRight.y, bottomRight.z,
            bottomLeft.x, bottomLeft.y, bottomLeft.z,
            255, 255, 255, 255,
            duiData.txd, duiData.txn,
            0.0, 0.0, 1.0,
            1.0, 1.0, 1.0,
            0.0, 1.0, 1.0
        )
        DrawSpritePoly(
            bottomRight.x, bottomRight.y, bottomRight.z,
            topRight.x, topRight.y, topRight.z,
            topLeft.x, topLeft.y, topLeft.z,
            255, 255, 255, 255,
            duiData.txd, duiData.txn,
            1.0, 1.0, 1.0,
            1.0, 0.0, 1.0,
            0.0, 0.0, 1.0
        )
        DrawSpritePoly(
            bottomLeft.x, bottomLeft.y, bottomLeft.z,
            bottomRight.x, bottomRight.y, bottomRight.z,
            topLeft.x, topLeft.y, topLeft.z,
            255, 255, 255, 255,
            duiData.txd, duiData.txn,
            0.0, 1.0, 1.0,
            1.0, 1.0, 1.0,
            0.0, 0.0, 1.0
        )
        return
    end

    SetDrawOrigin(center.x, center.y, center.z, 0)
    DrawSprite(duiData.txd, duiData.txn, 0.0, 0.0, width, height, 0.0, 255, 255, 255, 255)
    ClearDrawOrigin()
end

function PugAdvertiseBoardClearByJob(job)
    local jobKey = tostring(job or ""):lower()
    if jobKey == "" then return end

    PugTargets_ClearByJob(AdvertiseBoardTargets, job)

    for key, board in pairs(AdvertiseBoardBoards) do
        local boardJob = tostring((type(board) == "table" and (board.Business or board.job)) or ""):lower()
        if boardJob == jobKey or tostring(key):lower():find(jobKey, 1, true) then
            PugAdvertiseBoardDestroyDui(key)
            AdvertiseBoardBoards[key] = nil
        end
    end
end

function PugAdvertiseBoardRegisterTarget(key, job, info)
    local center = PugAdvertiseBoardCenter(info)
    if not center then return end

    local targetLabel = info.TargetLabel
    if type(targetLabel) ~= "string" or targetLabel == "" then
        targetLabel = Config.LangT["ChangeImage"] or "Change Image"
    end

    local targetIcon = info.TargetIcon
    if type(targetIcon) ~= "string" or targetIcon == "" then
        targetIcon = "fa-solid fa-rectangle-ad"
    end

    local targetDistance = tonumber(info.TargetDistance) or 2.0
    local targetRadius = PugTargets_NormalizeRadius(info.TargetRadius) or tonumber(Config and Config.DefaultTargetRadius) or 0.55
    local bossOnly = info.TargetBossOnly == true
    local locked = true
    if info.TargetPublic == true then
        locked = false
    elseif info.TargetLockToJob == true then
        locked = true
    end

    local zoneName = tostring(job) .. tostring(key) .. "advertiseboard"
    local zoneArgs = {
        Info = info,
        Name = zoneName,
    }
    local changeOption = {
        name = zoneName .. "_change",
        type = "client",
        event = "Pug:client:ChangeAdvertiseBoardImage",
        args = zoneArgs,
        icon = targetIcon,
        label = targetLabel,
        distance = targetDistance,
    }
    local mouseOption = {
        name = zoneName .. "_mouse",
        type = "client",
        event = "Pug:client:UseAdvertiseBoardMouse",
        args = zoneArgs,
        icon = "fa-solid fa-computer-mouse",
        label = Config.LangT["UseMouse"] or "Use Mouse",
        distance = targetDistance,
    }

    if bossOnly then
        changeOption.canInteract = function()
            return IsPlayerBusinessBoss(job)
        end
        mouseOption.canInteract = function()
            return IsPlayerBusinessBoss(job)
        end
    elseif locked then
        changeOption.canInteract = function()
            return IsPlayerJob(job)
        end
        mouseOption.canInteract = function()
            return IsPlayerJob(job)
        end
    end

    local zoneId = PugAddTargetZone(zoneName, {
        shape = "sphere",
        coords = center,
        radius = targetRadius,
        debug = Config.Debug,
        distance = targetDistance,
        options = { changeOption, mouseOption },
    })

    AdvertiseBoardTargets[zoneName] = {
        job = job,
        id = zoneId,
    }
end

function PugAdvertiseBoardIsBlockedUrl(url)
    url = tostring(url or ""):lower()
    for _, word in pairs(Config.BlacklistedTvLinkWords or {}) do
        word = tostring(word or ""):lower()
        if word ~= "" and url:find(word, 1, true) then
            TriggerServerEvent("Pug:Server:BanBusinessPlayer", " Player Kicked because you tried to use link: " .. url)
            return true
        end
    end
    return false
end

RegisterNetEvent("Pug:client:CreateAllTargetsadvertiseboard", function(Data, Bool)
    if type(Data) ~= "table" then return end

    local job = Data.job or Data.Business
    local decoded = nil
    if Data.advertiseboard ~= nil then
        decoded = PugTargets_Decode(Data.advertiseboard)
    elseif Bool then
        decoded = PugTargets_Decode(Data["advertiseboard"])
    else
        decoded = PugTargets_Decode(Data)
    end
    if not decoded or not job then return end

    PugAdvertiseBoardClearByJob(job)

    for key, info in pairs(decoded) do
        if type(info) == "table" and info.Target and info.SecondCoords then
            info = PugTargets_DecorateEntry(info, job, "advertiseboard", key)
            local boardKey = tostring(job) .. "_advertiseboard_" .. tostring(key)
            info._BoardKey = boardKey
            AdvertiseBoardBoards[boardKey] = info
            PugAdvertiseBoardRegisterTarget(key, job, info)
        end
    end
end)

RegisterNetEvent("Pug:client:ChangeAdvertiseBoardImage", function(Data)
    local Info = (Data and Data.args and Data.args.Info) or (Data and Data.Info) or Data
    if type(Info) ~= "table" then return end

    local currentUrl = tostring(Info.UrlLink or "")
    if currentUrl == "none" then currentUrl = "" end

    local input = PugTargets_ShowInput({
        header = "Advertise Board Link",
        submitText = "Submit",
        inputs = {
            {
                text = "Image / TV Link - (Use fivemanage.com/upload for images)",
                name = "url",
                type = "text",
                isRequired = true,
                default = currentUrl,
            },
        },
    })

    if not input then
        ClearPedTasksImmediately(PlayerPedId())
        return
    end

    local url = tostring(input.url or input.subject or input[1] or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if url == "" then
        BusinessNotify(Config.LangT["MissingUrlLink"] or "Missing link", "error")
        return
    end
    if not url:match("^https?://") then
        BusinessNotify("Please use a valid http or https image link.", "error")
        return
    end
    if PugAdvertiseBoardIsBlockedUrl(url) then return end

    TriggerServerEvent("Pug:server:UpdateFeatureLocationMeta", {
        Business = Info.Business,
        Feature = "advertiseboard",
        Target = Info.Target,
        SecondCoords = Info.SecondCoords,
        UrlLink = url,
    })
    BusinessNotify("Advertise board link updated", "success")
end)

RegisterNetEvent("Pug:client:UseAdvertiseBoardMouse", function(Data)
    local Info = (Data and Data.args and Data.args.Info) or (Data and Data.Info) or Data
    local boardKey = PugAdvertiseBoardFindKey(Info)
    if not boardKey then
        BusinessNotify("Could not find this advertise board.", "error")
        return
    end
    PugAdvertiseBoardUseMouse(boardKey)
end)

CreateThread(function()
    while true do
        local sleep = 750
        local playerCoords = GetEntityCoords(PlayerPedId())

        for key, board in pairs(AdvertiseBoardBoards) do
            local center, width, height = PugAdvertiseBoardMetrics(board, playerCoords)
            if center then
                local distance = #(playerCoords - center)
                local drawDistance = tonumber(Config.TVSpawnDistance) or 50.0
                if distance <= drawDistance then
                    sleep = 0
                    local duiData = PugAdvertiseBoardEnsureDui(key, board)
                    if duiData then
                        PugAdvertiseBoardDrawDui(board, duiData, center, width, height)
                    end
                elseif AdvertiseBoardDuis[key] then
                    PugAdvertiseBoardDestroyDui(key)
                end
            end
        end

        Wait(sleep)
    end
end)
------------------------------
