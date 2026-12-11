Config = Config or {}

-- ═══════════════════════════════════════════════════════════════════
--  SOLID SHELL CREATOR
--  Shells and teleporters are made in game with /shellcreator.
--  This file only holds the general rules. Server-only settings such as
--  the Discord webhook live in config/server.lua.
-- ═══════════════════════════════════════════════════════════════════

Config.Locale = 'en' -- Language file from the locales folder.

Config.Debug = false -- true = prints every shell decision to the console, keep false on a live server.

Config.Commands = {
    Creator = 'shellcreator', -- Opens the shell manager (admins only).
    Leave = 'leaveshell', -- Takes a player out of the shell they are in, for when they get stuck.
}

Config.AdminAce = 'solidshell.admin' -- Extra ACE that counts as admin, next to the staff groups in solid-bridge.

Config.Interaction = 'auto' -- How players use teleporters: auto (target script when one runs, otherwise a key prompt), target or text.

Config.InteractKey = 38 -- Control used for the key prompt (38 = E).

Config.AllowAnyProp = false -- true = admins can place any GTA model by name, false = only the built-in furniture catalog.

Config.ShellZone = { -- Where shells are built and spawned. Far out at sea and high up, so nothing from the map is visible.
    x = -6200.0,
    y = -6200.0,
    z = 700.0,
    spacing = 120.0, -- Distance between two shells (metres).
    columns = 24, -- Shells per row.
}

Config.Buckets = {
    Edit = 74000, -- First routing bucket used while admins build (one per shell).
    Instance = 75000, -- First routing bucket used for shell instances.
    Count = 4000, -- How many instance buckets can exist at the same time.
}

Config.Limits = {
    Size = 40, -- Furthest a shell can reach from its centre (metres).
    Levels = 4, -- Highest number of storeys.
    Walls = 800,
    Rects = 300, -- Floor and ceiling areas.
    Stairs = 24,
    Props = 600, -- Furniture per shell.
    Lights = 48,
    OpsPerBatch = 400,
}

Config.Editor = {
    CameraSpeed = 8.0, -- Metres per second.
    CameraBoost = 3.0, -- Speed multiplier while Shift is held.
    TopHeight = 24.0, -- Start height of the top view.
    HistoryLimit = 100, -- Undo steps per admin.
    AutosaveSeconds = 45, -- Drafts are saved this often while someone builds.
    GridRadius = 24, -- Grid lines drawn around the cursor (metres).
    ShowOthers = true, -- Shows the cursors of other admins building the same shell.
}

Config.Runtime = {
    SpawnPerFrame = 40, -- Pieces created per frame when a shell loads.
    ModelTimeout = 8000, -- Milliseconds to wait for a model before skipping it.
    LightDistance = 35.0, -- Lights closer than this are drawn.
    MaxLights = 24, -- Most lights drawn at the same time.
    DoorDistance = 1.8, -- How close a player must be to open a door.
    Fade = 600, -- Screen fade in and out (milliseconds).
}

Config.Inside = {
    Weather = 'CLEAR', -- Weather while inside a shell when the shell blocks the outside weather.
    Hour = 23, -- Clock hour while inside when the shell has no own hour set. 23 = night, so windows show a dark sky instead of the sea far below.
    WeatherSyncEvents = { -- Events that pause and resume common weather sync scripts while a player is inside.
        pause = { 'qb-weathersync:client:DisableSync', 'cd_easytime:PauseSync', 'vSync:toggle' },
        resume = { 'qb-weathersync:client:EnableSync', 'cd_easytime:PauseSync', 'vSync:toggle' },
    },
}

Config.Teleporters = {
    DrawDistance = 12.0, -- Markers show when the player is this close.
    UseDistance = 1.6, -- How close the player must be to use a teleporter.
    Marker = { type = 1, size = { 0.9, 0.9, 0.35 }, colour = { 128, 73, 252, 140 } },
    Blip = { sprite = 40, colour = 27, scale = 0.75 }, -- Default blip when a teleporter shows one.
}
