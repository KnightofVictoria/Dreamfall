-- Client-Side Editable Functions
-- Every function below is empty on purpose. Leave it empty and SOLID HUD does its normal job.
-- Write your own logic inside and return a value to take over that part of the HUD.
Config.ClEdits = {}

-- Show a HUD message with your own notify (message, kind) - Return: true when you showed it yourself
Config.ClEdits.Notify = function(message, kind)
end

-- Fuel level from your own fuel script (vehicle) - Return: number 0-100
Config.ClEdits.GetFuel = function(vehicle)
end

-- Seatbelt state from your own seatbelt script (vehicle) - Return: true/false
Config.ClEdits.GetSeatbelt = function(vehicle)
end

-- Harness from your own harness script (vehicle) - Return: true/false, durability 0-100
Config.ClEdits.GetHarness = function(vehicle)
end

-- Cruise control from your own cruise script (vehicle) - Return: true/false
Config.ClEdits.GetCruise = function(vehicle)
end

-- Nitro from your own nitro script (vehicle) - Return: hasNitro true/false, level 0-100, active true/false
Config.ClEdits.GetNitro = function(vehicle)
end

-- Voice range in metres from your own voice script - Return: number
Config.ClEdits.GetVoiceRange = function()
end

-- Radio channel from your own radio script - Return: number, 0 when not on the radio
Config.ClEdits.GetRadioChannel = function()
end

-- Talking on the radio right now, from your own radio script - Return: true/false
Config.ClEdits.IsRadioTalking = function()
end

-- Hide the whole HUD while your own UI is open, for example a phone or a cutscene - Return: false to hide
Config.ClEdits.CanShowHud = function()
end

-- Before the player opens the HUD menu - Return: false to block it
Config.ClEdits.BeforeMenuOpen = function()
end

-- After the HUD has loaded for the player
Config.ClEdits.OnHudLoaded = function()
end

-- After the player's stress changed (stress, change)
Config.ClEdits.OnStressChanged = function(stress, change)
end

-- Helper function to execute client edits
function ExecuteClientEdit(editName, ...)
    local edit = Config.ClEdits and Config.ClEdits[editName]
    if type(edit) ~= 'function' then return nil end
    local result = table.pack(pcall(edit, ...))
    if not result[1] then
        print('^1[solid-hud] ^1Error in client edit ' .. editName .. ': ^7' .. tostring(result[2]))
        return nil
    end
    if result.n < 2 then return nil end
    return table.unpack(result, 2, result.n)
end
