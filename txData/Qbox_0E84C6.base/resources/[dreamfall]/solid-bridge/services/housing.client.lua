Parts = Parts or {}

function Parts.housing(frameworkId, core)
    local qb = frameworkId == 'qb'

    local api = {}

    function api.system()
        local found = {}
        if qb and Kit.running('qb-apartments') then found[#found + 1] = 'qb-apartments' end
        if qb and Kit.running('qb-houses') then found[#found + 1] = 'qb-houses' end
        return #found > 0 and table.concat(found, '+') or 'none'
    end

    function api.clearInside()
        if not qb then return false end
        if Kit.running('qb-houses') then TriggerServerEvent('qb-houses:server:SetInsideMeta', 0, false) end
        if Kit.running('qb-apartments') then TriggerServerEvent('qb-apartments:server:SetInsideMeta', 0, 0, false) end
        return true
    end

    function api.enter(entry)
        if not qb or type(entry) ~= 'table' then return false end

        if entry.kind == 'house' and Kit.running('qb-houses') then
            TriggerEvent('qb-houses:client:enterOwnedHouse', entry.id)
            api.clearInside()
            return true
        end

        if entry.kind == 'apartment' and entry.type and Kit.running('qb-apartments') then
            TriggerEvent('qb-apartments:client:LastLocationHouse', entry.type, entry.id)
            return true
        end

        return false
    end

    function api.resume()
        if not qb then return false end
        local inside = Kit.safe(core.meta, nil, 'inside')
        if type(inside) ~= 'table' then return false end

        if inside.house and Kit.running('qb-houses') then
            TriggerEvent('qb-houses:client:LastLocationHouse', inside.house)
            return true
        end

        local apartment = type(inside.apartment) == 'table' and inside.apartment or nil
        if apartment and (apartment.apartmentType or apartment.apartmentId) and Kit.running('qb-apartments') then
            TriggerEvent('qb-apartments:client:LastLocationHouse', apartment.apartmentType, apartment.apartmentId)
            return true
        end

        return false
    end

    function api.claimStarter(id, label)
        if not qb or type(id) ~= 'string' or not Kit.running('qb-apartments') then return false end
        TriggerServerEvent('apartments:server:CreateApartment', id, tostring(label or id), true)
        return true
    end

    return api
end
