-- Server-Side Editable Functions
-- Every function below is empty on purpose. Leave it empty and SOLID HUD does its normal job.
-- Write your own logic inside and return a value to take over that part of the HUD.
Config.SvEdits = {}

-- Who may open the /hudsetup admin panel (source) - Return: true to allow, false to block
Config.SvEdits.CanOpenSetup = function(source)
end

-- Load the player's saved stress from your own storage (source) - Return: number 0-100
Config.SvEdits.LoadStress = function(source)
end

-- Save the player's stress to your own storage (source, stress) - Return: true when you saved it yourself
Config.SvEdits.SaveStress = function(source, stress)
end

-- Before the player's stress changes (source, change) - Return: false to block it
Config.SvEdits.BeforeStressChange = function(source, change)
end

-- After the player's stress changed (source, stress, change)
Config.SvEdits.OnStressChanged = function(source, stress, change)
end

-- After an admin saved settings in /hudsetup (source, category)
Config.SvEdits.OnSettingsSaved = function(source, category)
end

-- Helper function to execute server edits
function ExecuteServerEdit(editName, ...)
    local edit = Config.SvEdits and Config.SvEdits[editName]
    if type(edit) ~= 'function' then return nil end
    local result = table.pack(pcall(edit, ...))
    if not result[1] then
        print('^1[solid-hud] ^1Error in server edit ' .. editName .. ': ^7' .. tostring(result[2]))
        return nil
    end
    if result.n < 2 then return nil end
    return table.unpack(result, 2, result.n)
end
