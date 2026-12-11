-- Client-Side Editable Functions
-- Every function below is empty on purpose. Leave it empty and SOLID Shell Creator does its normal job.
-- Other client scripts can listen to the events instead: solid-shellcreator:entered, solid-shellcreator:left.
Config.ClEdits = {}

-- After the player is inside a shell, e.g. to pause your own weather or HUD (shell = { id, label, instance }, handle)
Config.ClEdits.OnEnterShell = function(shell, handle)
end

-- After the player left a shell (shell = { id, label, instance })
Config.ClEdits.OnExitShell = function(shell)
end

-- When the editor opens, e.g. to hide your HUD (shell = { id, label })
Config.ClEdits.OnEditorOpen = function(shell)
end

-- When the editor closes (shell = { id, label })
Config.ClEdits.OnEditorClose = function(shell)
end

-- Draw your own marker for a teleporter instead of the default one (teleporter, coords) - Return: true when you drew it yourself
Config.ClEdits.DrawMarker = function(teleporter, coords)
end

-- Hide a teleporter for this player, e.g. by your own rules (teleporter) - Return: false to hide it
Config.ClEdits.ShowTeleporter = function(teleporter)
end

-- Helper function to execute client edits
function ExecuteClientEdit(editName, ...)
    local edit = Config.ClEdits and Config.ClEdits[editName]
    if type(edit) ~= 'function' then return nil end
    local result = table.pack(pcall(edit, ...))
    if not result[1] then
        print('^1[solid-shellcreator] ^1Error in client edit ' .. editName .. ': ^7' .. tostring(result[2]))
        return nil
    end
    if result.n < 2 then return nil end
    return table.unpack(result, 2, result.n)
end
