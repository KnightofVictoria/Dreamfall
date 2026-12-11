Parts = Parts or {}

local function hash(model)
    if type(model) == 'number' then return math.floor(model) end
    if type(model) ~= 'string' or model == '' then return nil end
    return tonumber(model) or joaat(model)
end

local SKIN_FEATURES = {
    'nose_1', 'nose_2', 'nose_3', 'nose_4', 'nose_5', 'nose_6', 'eyebrows_5', 'eyebrows_6', 'cheeks_1', 'cheeks_2',
    'cheeks_3', 'eye_squint', 'lip_thickness', 'jaw_1', 'jaw_2', 'chin_1', 'chin_2', 'chin_13', 'chin_4', 'neck_thickness',
}

local SKIN_OVERLAYS = {
    { 0, 'blemishes_1', 'blemishes_2' },
    { 1, 'beard_1', 'beard_2', 'beard_3', 'beard_4', 1 },
    { 2, 'eyebrows_1', 'eyebrows_2', 'eyebrows_3', 'eyebrows_4', 1 },
    { 3, 'age_1', 'age_2' },
    { 4, 'makeup_1', 'makeup_2', 'makeup_3', 'makeup_4', 2 },
    { 5, 'blush_1', 'blush_2', 'blush_3', 'blush_3', 2 },
    { 6, 'complexion_1', 'complexion_2' },
    { 7, 'sun_1', 'sun_2' },
    { 8, 'lipstick_1', 'lipstick_2', 'lipstick_3', 'lipstick_4', 2 },
    { 9, 'moles_1', 'moles_2' },
    { 10, 'chest_1', 'chest_2', 'chest_3', 'chest_3', 1 },
    { 11, 'bodyb_1', 'bodyb_2' },
}

local SKIN_COMPONENTS = {
    { 1, 'mask_1', 'mask_2' }, { 3, 'arms', 'arms_2' }, { 4, 'pants_1', 'pants_2' }, { 5, 'bags_1', 'bags_2' },
    { 6, 'shoes_1', 'shoes_2' }, { 7, 'chain_1', 'chain_2' }, { 8, 'tshirt_1', 'tshirt_2' }, { 9, 'bproof_1', 'bproof_2' },
    { 10, 'decals_1', 'decals_2' }, { 11, 'torso_1', 'torso_2' },
}

local SKIN_PROPS = {
    { 0, 'helmet_1', 'helmet_2' }, { 1, 'glasses_1', 'glasses_2' }, { 2, 'ears_1', 'ears_2' },
    { 6, 'watches_1', 'watches_2' }, { 7, 'bracelets_1', 'bracelets_2' },
}

local function skinchanger(ped, skin)
    local function n(key) return tonumber(skin[key]) or 0 end

    SetPedHeadBlendData(ped, n('mom'), n('dad'), n('grandparents'), n('mom'), n('dad'), n('grandparents'),
        n('face_md_weight') / 100 + 0.0, n('skin_md_weight') / 100 + 0.0, n('face_g_weight') / 100 + 0.0, false)

    for index, key in ipairs(SKIN_FEATURES) do
        SetPedFaceFeature(ped, index - 1, n(key) / 10 + 0.0)
    end

    SetPedComponentVariation(ped, 2, n('hair_1'), n('hair_2'), 2)
    SetPedHairColor(ped, n('hair_color_1'), n('hair_color_2'))
    SetPedEyeColor(ped, n('eye_color'))

    for _, overlay in ipairs(SKIN_OVERLAYS) do
        local value = skin[overlay[2]]
        SetPedHeadOverlay(ped, overlay[1], value ~= nil and n(overlay[2]) or 255, n(overlay[3]) / 10 + 0.0)
        if overlay[4] then
            SetPedHeadOverlayColor(ped, overlay[1], overlay[6], n(overlay[4]), n(overlay[5]))
        end
    end

    for _, part in ipairs(SKIN_COMPONENTS) do
        if skin[part[2]] ~= nil then SetPedComponentVariation(ped, part[1], n(part[2]), n(part[3]), 2) end
    end

    for _, part in ipairs(SKIN_PROPS) do
        if n(part[2]) < 0 then
            ClearPedProp(ped, part[1])
        elseif skin[part[2]] ~= nil then
            SetPedPropIndex(ped, part[1], n(part[2]), n(part[3]), true)
        end
    end
end

function Parts.appearance()
    local editing = false

    local catalog = {
        {
            id = 'illenium-appearance',
            resources = { 'illenium-appearance' },
            apply = function(ped, skin)
                exports['illenium-appearance']:setPedAppearance(ped, skin)
            end,
            creator = function()
                TriggerEvent('qb-clothes:client:CreateFirstCharacter')
            end,
        },
        {
            id = 'fivem-appearance',
            resources = { 'fivem-appearance' },
            apply = function(ped, skin)
                exports['fivem-appearance']:setPedAppearance(ped, skin)
            end,
            creator = function()
                exports['fivem-appearance']:startPlayerCustomization(function(appearance)
                    if appearance then TriggerServerEvent('fivem-appearance:save', appearance) end
                end, {
                    ped = true,
                    headBlend = true,
                    faceFeatures = true,
                    headOverlays = true,
                    components = true,
                    props = true,
                    tattoos = true,
                })
            end,
        },
        {
            id = 'qb-clothing',
            resources = { 'qb-clothing' },
            apply = function(ped, skin)
                TriggerEvent('qb-clothing:client:loadPlayerClothing', skin, ped)
            end,
            creator = function()
                TriggerEvent('qb-clothes:client:CreateFirstCharacter')
            end,
        },
        {
            id = 'esx_skin',
            resources = { 'esx_skin' },
            apply = function(ped, skin)
                if ped ~= PlayerPedId() then return skinchanger(ped, skin) end
                TriggerEvent('skinchanger:loadSkin', skin)
            end,
            creator = function()
                local ok, data = pcall(function() return exports.es_extended:getSharedObject().GetPlayerData() end)
                local sex = ok and type(data) == 'table' and data.sex == 'f' and 1 or 0
                local function done() editing = false end
                editing = true
                TriggerEvent('skinchanger:loadSkin', { sex = sex }, function()
                    TriggerEvent('esx_skin:openSaveableMenu', done, done)
                end)
            end,
            busy = function()
                return editing
            end,
        },
        { id = 'none', fallback = true },
    }

    local service = Pick.service('appearance', BridgeConfig.Systems.Appearance, catalog)

    local function run(op, ...)
        local entry = service.entry
        if not entry or entry.fallback or type(entry[op]) ~= 'function' then return false end
        local ok, result = pcall(entry[op], ...)
        if not ok then
            Log.trace(('%s %s failed: %s'):format(service.id, op, tostring(result)))
            return false
        end
        return result ~= false
    end

    local api = {}

    function api.system()
        return service.id
    end

    function api.model(record)
        if type(record) == 'table' then return hash(record.model) end
        return hash(record)
    end

    function api.apply(ped, record)
        if not ped or ped == 0 or not DoesEntityExist(ped) or type(record) ~= 'table' then return false end
        local skin = Kit.decode(record.skin, nil)
        if type(skin) ~= 'table' then return false end
        return run('apply', ped, skin)
    end

    function api.creator()
        return run('creator')
    end

    function api.busy()
        return run('busy')
    end

    return api
end
