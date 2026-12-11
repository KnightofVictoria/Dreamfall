-- Server-Side Editable Functions
-- Every function below is empty on purpose. Leave it empty and SOLID Shell Creator does its normal job.
-- "Before" functions can return false, "your reason" to stop the action. Other scripts can add the same hooks with exports['solid-shellcreator']:AddHook(name, fn).
Config.SvEdits = {}

-- Before a player goes into a shell (source, data = { shell, label, instance, teleporter }) - Return: false, reason to block
Config.SvEdits.BeforeEnterShell = function(source, data)
end

-- After a player went into a shell (source, data = { shell, label, instance, bucket, teleporter })
Config.SvEdits.AfterEnterShell = function(source, data)
end

-- After a player left a shell (source, data = { shell, instance, teleporter })
Config.SvEdits.AfterExitShell = function(source, data)
end

-- Extra teleporter access check, runs after the normal rules (source, teleporter, allowed) - Return: true/false to override
Config.SvEdits.CanUseTeleporter = function(source, teleporter, allowed)
end

-- Before an admin opens a shell in the editor (source, shell) - Return: false, reason to block
Config.SvEdits.BeforeEditShell = function(source, shell)
end

-- After a shell was published, so players see the new version (source, shell = { id, name, label, revision })
Config.SvEdits.AfterPublishShell = function(source, shell)
end

-- After a shell was deleted (source, shell = { id, name, label })
Config.SvEdits.AfterDeleteShell = function(source, shell)
end

-- After an admin changed something (source, action, data)
Config.SvEdits.OnAdminAction = function(source, action, data)
end

-- Helper function to execute server edits
function ExecuteServerEdit(editName, ...)
    local edit = Config.SvEdits and Config.SvEdits[editName]
    if type(edit) ~= 'function' then return nil end
    local result = table.pack(pcall(edit, ...))
    if not result[1] then
        print('^1[solid-shellcreator] ^1Error in server edit ' .. editName .. ': ^7' .. tostring(result[2]))
        return nil
    end
    if result.n < 2 then return nil end
    return table.unpack(result, 2, result.n)
end
