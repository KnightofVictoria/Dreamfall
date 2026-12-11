local function translateOx(value)
    if type(BusinessTranslateOxPayload) == "function" then
        return BusinessTranslateOxPayload(value)
    end
    return value
end

CreateThread(function()
    Wait(0)
    if not lib or lib.__pugBusinessCreatorTranslated then return end
    lib.__pugBusinessCreatorTranslated = true

    if type(lib.registerContext) == "function" then
        local originalRegisterContext = lib.registerContext
        lib.registerContext = function(context)
            return originalRegisterContext(translateOx(context))
        end
    end

    if type(lib.inputDialog) == "function" then
        local originalInputDialog = lib.inputDialog
        lib.inputDialog = function(heading, rows, options)
            if type(BusinessTranslateMessage) == "function" then
                heading = BusinessTranslateMessage(heading)
            end
            return originalInputDialog(heading, translateOx(rows), translateOx(options))
        end
    end

    if type(lib.alertDialog) == "function" then
        local originalAlertDialog = lib.alertDialog
        lib.alertDialog = function(data)
            return originalAlertDialog(translateOx(data))
        end
    end

    if type(lib.notify) == "function" then
        local originalNotify = lib.notify
        lib.notify = function(data)
            return originalNotify(translateOx(data))
        end
    end
end)
