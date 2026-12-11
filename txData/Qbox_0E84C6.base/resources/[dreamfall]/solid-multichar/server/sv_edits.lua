Edits = {}

function Edits.OnLobbyOpen(src)
end

function Edits.Slots(src, slots, characters)
    return slots
end

function Edits.CanCreate(src, form)
    return true
end

function Edits.OnCharacterCreated(src, citizenid, form)
end

function Edits.StarterItems(src, citizenid, items)
    return items
end

function Edits.OnCharacterLoaded(src, citizenid, isNew)
end

function Edits.OnEnterCity(src, citizenid, isNew)
end

function Edits.CanDelete(src, citizenid)
    return true
end

function Edits.OnCharacterDeleted(src, citizenid)
end

function Edits.OnLogout(src, citizenid)
end
