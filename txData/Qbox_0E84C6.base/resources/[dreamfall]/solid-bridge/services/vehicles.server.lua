Parts = Parts or {}

local SCHEMAS = {
    qb = { table = 'player_vehicles', owner = 'citizenid', props = 'mods', style = 'qb' },
    qbx = { table = 'player_vehicles', owner = 'citizenid', props = 'mods', style = 'qb' },
    esx = { table = 'owned_vehicles', owner = 'owner', props = 'vehicle', style = 'esx' },
}

local QB_STATES = { out = 0, garaged = 1, impound = 2 }
local QB_NAMES = { [0] = 'out', [1] = 'garaged', [2] = 'impound' }

local function encode(value)
    if type(value) == 'string' then return value end
    if type(value) ~= 'table' then return nil end
    local ok, text = pcall(json.encode, value)
    if ok then return text end
    return nil
end

function Parts.vehicles(frameworkId)
    local schema = SCHEMAS[frameworkId]
    local columns

    local function ready()
        return schema ~= nil and Db.ready()
    end

    local function has(name)
        if not ready() then return false end
        if not columns then
            columns = {}
            local rows = Db.query(
                'SELECT COLUMN_NAME AS name FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ?',
                { schema.table }
            )
            for _, row in ipairs(rows) do
                columns[tostring(row.name or row.COLUMN_NAME):lower()] = true
            end
            if next(columns) == nil then
                Log.warn(('vehicle table %s was not found, owned vehicles are unavailable'):format(schema.table))
            end
        end
        return columns[name] == true
    end

    local function stateOf(row)
        if schema.style == 'qb' then
            return QB_NAMES[tonumber(row.state) or 1] or 'garaged'
        end
        if row.pound ~= nil and row.pound ~= '' then return 'impound' end
        local stored = tonumber(row.stored)
        if stored == 2 then return 'impound' end
        if stored == 0 or row.stored == false then return 'out' end
        return 'garaged'
    end

    local function shape(row)
        if type(row) ~= 'table' then return nil end
        local props = Kit.decode(row[schema.props], {})
        local record = {
            id = row.id,
            plate = Kit.plate(row.plate),
            owner = row[schema.owner],
            props = props,
            state = stateOf(row),
            job = row.job,
            type = row.type,
        }

        if schema.style == 'qb' then
            record.model = row.vehicle
            record.hash = tonumber(row.hash) or (row.vehicle and joaat(row.vehicle)) or tonumber(props.model)
            record.garage = row.garage
            record.fuel = tonumber(row.fuel) or tonumber(props.fuelLevel)
            record.engine = tonumber(row.engine) or tonumber(props.engineHealth)
            record.body = tonumber(row.body) or tonumber(props.bodyHealth)
            record.depotPrice = tonumber(row.depotprice)
        else
            record.model = row.model or props.model
            record.hash = tonumber(props.model) or (type(props.model) == 'string' and joaat(props.model)) or nil
            record.garage = row.pound ~= nil and row.pound ~= '' and row.pound or row.parking or row.garage
            record.fuel = tonumber(props.fuelLevel)
            record.engine = tonumber(props.engineHealth)
            record.body = tonumber(props.bodyHealth)
        end

        return record
    end

    local function row(plate)
        plate = Kit.plate(plate)
        if not plate or not ready() or not has('plate') then return nil end
        local sql = ('SELECT * FROM `%s` WHERE plate = ? LIMIT 1'):format(schema.table)
        local found = Db.single(sql, { plate })
        if found then return found end
        return Db.single(('SELECT * FROM `%s` WHERE TRIM(plate) = ? LIMIT 1'):format(schema.table), { plate })
    end

    local function write(plate, values)
        local sets, params = {}, {}
        for name, value in pairs(values) do
            if has(name) then
                sets[#sets + 1] = ('`%s` = ?'):format(name)
                params[#params + 1] = value
            end
        end
        if #sets == 0 then return false end
        params[#params + 1] = plate
        local sql = ('UPDATE `%s` SET %s WHERE plate = ?'):format(schema.table, table.concat(sets, ', '))
        return Db.update(sql, params) > 0
    end

    local api = {}

    function api.system()
        if not ready() or not has('plate') then return 'none' end
        return schema.table
    end

    function api.list(owner, filter)
        if owner == nil or not ready() or not has(schema.owner) then return {} end
        local rows = Db.query(('SELECT * FROM `%s` WHERE `%s` = ?'):format(schema.table, schema.owner), { owner })
        local list = {}
        for _, entry in ipairs(rows) do
            local record = shape(entry)
            if record and (type(filter) ~= 'table'
                or ((filter.state == nil or filter.state == record.state)
                and (filter.garage == nil or filter.garage == record.garage))) then
                list[#list + 1] = record
            end
        end
        return list
    end

    function api.all(filter, limit)
        if not ready() or not has('plate') or type(filter) ~= 'table' or filter.garage == nil then return {} end
        local column = schema.style == 'qb' and 'garage' or 'parking'
        if not has(column) then return {} end
        limit = math.min(math.max(math.floor(tonumber(limit) or 50), 1), 200)
        local sql = ('SELECT * FROM `%s` WHERE `%s` = ? LIMIT %d'):format(schema.table, column, limit)
        local list = {}
        for _, entry in ipairs(Db.query(sql, { filter.garage })) do
            local record = shape(entry)
            if record and (filter.state == nil or filter.state == record.state) then list[#list + 1] = record end
        end
        return list
    end

    function api.count(filter)
        if not ready() or not has('plate') or type(filter) ~= 'table' then return 0 end
        local where, params = {}, {}

        if filter.owner ~= nil then
            where[#where + 1] = ('`%s` = ?'):format(schema.owner)
            params[#params + 1] = filter.owner
        end

        if filter.garage ~= nil then
            local column = schema.style == 'qb' and 'garage' or 'parking'
            if not has(column) then return 0 end
            where[#where + 1] = ('`%s` = ?'):format(column)
            params[#params + 1] = filter.garage
        end

        if filter.state ~= nil then
            if schema.style == 'qb' then
                where[#where + 1] = '`state` = ?'
                params[#params + 1] = QB_STATES[filter.state] or -1
            elseif filter.state == 'garaged' then
                where[#where + 1] = '`stored` = 1'
            elseif filter.state == 'out' then
                where[#where + 1] = '`stored` = 0'
                if has('pound') then where[#where + 1] = '`pound` IS NULL' end
            elseif has('pound') then
                where[#where + 1] = '`pound` IS NOT NULL'
            else
                where[#where + 1] = '`stored` = 2'
            end
        end

        if #where == 0 then return 0 end
        local sql = ('SELECT COUNT(*) FROM `%s` WHERE %s'):format(schema.table, table.concat(where, ' AND '))
        return tonumber(Db.scalar(sql, params)) or 0
    end

    function api.get(plate)
        return shape(row(plate))
    end

    function api.exists(plate)
        return row(plate) ~= nil
    end

    function api.owner(plate)
        local found = row(plate)
        return found and found[schema.owner] or nil
    end

    function api.add(data)
        if type(data) ~= 'table' or not ready() then return nil end
        local plate = Kit.plate(data.plate) or Kit.plate(type(data.props) == 'table' and data.props.plate or nil)
        if not plate or data.owner == nil or row(plate) then return nil end

        local props = Kit.decode(data.props, {})
        props.plate = plate
        local model = data.model or props.model
        if props.model == nil then props.model = type(model) == 'string' and joaat(model) or model end

        local values = {
            plate = plate,
            [schema.owner] = data.owner,
            [schema.props] = encode(props),
        }

        if schema.style == 'qb' then
            values.vehicle = type(model) == 'string' and model or tostring(model)
            values.hash = type(model) == 'string' and joaat(model) or tonumber(model)
            values.garage = data.garage
            values.state = QB_STATES[data.state or 'garaged'] or 1
            if has('license') then
                local owner = Db.single('SELECT license FROM players WHERE citizenid = ? LIMIT 1', { data.owner })
                values.license = owner and owner.license or data.license
            end
        else
            values.stored = data.state == 'out' and 0 or 1
            values.parking = data.garage
            values.type = data.type or 'car'
            values.job = data.job
        end

        local names, marks, params = {}, {}, {}
        for name, value in pairs(values) do
            if value ~= nil and has(name) then
                names[#names + 1] = ('`%s`'):format(name)
                marks[#marks + 1] = '?'
                params[#params + 1] = value
            end
        end

        local sql = ('INSERT INTO `%s` (%s) VALUES (%s)'):format(schema.table, table.concat(names, ', '), table.concat(marks, ', '))
        if Db.insert(sql, params) == nil and not row(plate) then return nil end
        return api.get(plate)
    end

    function api.update(plate, fields)
        local found = row(plate)
        if not found or type(fields) ~= 'table' then return false end
        plate = found.plate

        local values = {}
        local clearPound = false
        local props = fields.props ~= nil and Kit.decode(fields.props, nil) or nil

        if fields.owner ~= nil then values[schema.owner] = fields.owner end

        if schema.style == 'qb' then
            if fields.garage ~= nil then values.garage = fields.garage end
            if fields.state ~= nil then values.state = QB_STATES[fields.state] end
            if fields.fuel ~= nil then values.fuel = tonumber(fields.fuel) end
            if fields.engine ~= nil then values.engine = tonumber(fields.engine) end
            if fields.body ~= nil then values.body = tonumber(fields.body) end
            if fields.depotPrice ~= nil then values.depotprice = tonumber(fields.depotPrice) end
        else
            if fields.state ~= nil then
                values.stored = fields.state == 'garaged' and 1 or 0
                if fields.state == 'impound' then
                    if has('pound') then
                        values.pound = fields.garage or 'impound'
                    else
                        values.stored = 2
                    end
                elseif has('pound') then
                    clearPound = true
                end
            end
            if fields.garage ~= nil and fields.state ~= 'impound' then values.parking = fields.garage end
            if fields.fuel ~= nil or fields.engine ~= nil or fields.body ~= nil then
                props = props or Kit.decode(found[schema.props], {})
                if fields.fuel ~= nil then props.fuelLevel = tonumber(fields.fuel) end
                if fields.engine ~= nil then props.engineHealth = tonumber(fields.engine) end
                if fields.body ~= nil then props.bodyHealth = tonumber(fields.body) end
            end
        end

        if props then
            props.plate = plate
            values[schema.props] = encode(props)
        end

        local done = write(plate, values)
        if clearPound then
            done = Db.update(('UPDATE `%s` SET pound = NULL WHERE plate = ?'):format(schema.table), { plate }) > 0 or done
        end
        return done
    end

    function api.setPlate(old, new)
        local found = row(old)
        new = Kit.plate(new)
        if not found or not new or #new > 8 or row(new) then return false end

        local props = Kit.decode(found[schema.props], {})
        props.plate = new
        local sql = ('UPDATE `%s` SET plate = ?, `%s` = ? WHERE plate = ?'):format(schema.table, schema.props)
        return Db.update(sql, { new, encode(props), found.plate }) > 0
    end

    function api.remove(plate)
        local found = row(plate)
        if not found then return false end
        return Db.update(('DELETE FROM `%s` WHERE plate = ?'):format(schema.table), { found.plate }) > 0
    end

    return api
end
