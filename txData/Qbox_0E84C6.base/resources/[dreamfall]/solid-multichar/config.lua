Config = {}

Config.Debug = false -- true = prints what the script is doing to F8 and the server console, keep false on live servers
Config.Locale = 'en' -- language file from the locales folder

Config.Branding = {
    Name = 'SOLID', -- big name in the intro and the footer, put your server name here
    Tagline = 'SCRIPTS', -- small word next to the name, e.g. ROLEPLAY
    Logo = 'logo.png', -- file inside html/ or a full https link, replace html/logo.png with your own logo
}

Config.Slots = {
    Default = 4, -- character slots every player gets
    Max = 5, -- the most slots anyone can have, the lineup has five places so it never goes above 5
    Licenses = { -- give single players more slots, the key is the license shown in the players table
        -- ['license:1234567890abcdef1234567890abcdef12345678'] = 5,
    },
    Aces = { -- ace permissions that give more slots, the highest match wins
        -- ['solidmultichar.slots.5'] = 5,
    },
    JobBonus = {
        Enabled = false, -- extra slots when any of the player's characters has one of the jobs below
        Amount = 1, -- how many extra slots
        Jobs = { 'police', 'ambulance' }, -- jobs that unlock the bonus
    },
}

Config.AllowDelete = true -- players can delete their own characters, they have to type the full name to confirm
Config.NameLength = { Min = 2, Max = 20 } -- allowed length of first and last names
Config.Age = { Min = 18, Max = 90 } -- allowed age range for the date of birth

Config.StarterItems = { -- given once to every new character, id_card and driver_license get the character's details
    { item = 'phone', amount = 1 },
    { item = 'id_card', amount = 1 },
    { item = 'driver_license', amount = 1 },
}

Config.Commands = {
    Logout = 'logout', -- staff command that sends a player back to character selection, false turns it off
    DeleteCharacter = 'deletechar', -- staff command that deletes a character by citizen id, false turns it off
}

Config.NewCharacter = {
    Appearance = 'lobby', -- where new characters make their look: 'lobby' = on the centre spot of the lineup place before they enter, 'spawn' = your clothing script opens right after they spawn, false = no look step (your own script handles it)
    RequireLook = true, -- 'lobby' only: characters without a saved look finish it before they can enter the city
    StarterApartments = false, -- true = when your apartment script hands out starter apartments (qb-apartments or solid-spawn starters), new characters pick one and the apartment script opens the look
    SpawnSelector = false, -- true = new characters pick where to spawn in solid-spawn or qb-spawn, false = they appear at Spawn
    Spawn = vector4(-1060.42, -2541.02, 13.94, 240.3), -- where new characters appear without a spawn selector, outside the LSIA arrivals doors
    Arrival = false, -- first stop shown on the registration screen, false = the area name of Spawn
}

Config.ExistingCharacters = {
    SpawnSelector = true, -- true = existing characters pick where to spawn in solid-spawn, qb-spawn or qb-apartments, false = straight back to where they logged out
}

Config.Lobby = {
    DefaultScene = 'penthouse', -- where the lineup stands until a player picks their own place, falls back to the first place that can load
    Tour = true, -- the intro visits every character one by one before showing everyone, false = establishing shot only
    PlaceMs = 2600, -- establishing shot of the place at the start of the intro
    CharacterMs = 2400, -- how long the intro stays on each character
    SingleMs = 4200, -- intro time on the character when the account has only one
    OutroMs = 1400, -- glide from the last character to everyone
    ShortIntroMs = 2200, -- establishing shot after switching place or coming back to the lobby
    FocusMs = 1600, -- camera glide from one character to another
    Frame = 0.50, -- where the chosen character stands on screen, 0.5 is the middle, lower moves them left
    FadeOthers = true, -- a character that would still show up behind the chosen one fades out until you go back to everyone
    RimLight = { 128, 73, 252, 2.4, 2.2 }, -- violet back light on the chosen character: red, green, blue, range, strength
}

Config.Activities = { -- what the characters do while they wait, each place hands them out in its own order, Change pose cycles through all of them
    { name = 'phone_call', label = 'Phone call', male = { dict = 'amb@world_human_stand_mobile@male@standing@call@base', clip = 'base', prop = 'prop_amb_phone', bone = 28422 }, female = { dict = 'amb@world_human_stand_mobile@female@standing@call@base', clip = 'base', prop = 'prop_amb_phone', bone = 28422 } },
    { name = 'phone_text', label = 'Texting', male = { dict = 'amb@world_human_stand_mobile@male@text@base', clip = 'base', prop = 'prop_amb_phone', bone = 28422 }, female = { dict = 'amb@world_human_stand_mobile@female@text@base', clip = 'base', prop = 'prop_amb_phone', bone = 28422 } },
    { name = 'photo', label = 'Taking a photo', male = { dict = 'amb@world_human_tourist_mobile@male@base', clip = 'base', prop = 'prop_amb_phone', bone = 28422 }, female = { dict = 'amb@world_human_tourist_mobile@female@base', clip = 'base', prop = 'prop_amb_phone', bone = 60309 } },
    { name = 'coffee', label = 'Coffee', male = { dict = 'amb@world_human_drinking@coffee@male@base', clip = 'base', prop = 'p_amb_coffeecup_01', bone = 28422 }, female = { dict = 'amb@world_human_drinking@coffee@female@base', clip = 'base', prop = 'p_amb_coffeecup_01', bone = 28422 } },
    { name = 'smoke', label = 'Smoking', male = { dict = 'amb@world_human_smoking@male@male_a@base', clip = 'base', prop = 'prop_amb_ciggy_01', bone = 28422 }, female = { dict = 'amb@world_human_smoking@female@base', clip = 'base', prop = 'prop_amb_ciggy_01', bone = 28422 } },
    { name = 'binoculars', label = 'Binoculars', male = { dict = 'amb@world_human_binoculars@male@base', clip = 'base', prop = 'prop_binoc_01', bone = 28422 }, female = { dict = 'amb@world_human_binoculars@female@base', clip = 'base', prop = 'prop_binoc_01', bone = 28422 } },
    { name = 'map', label = 'City map', male = { dict = 'amb@world_human_tourist_map@male@base', clip = 'base', prop = 'p_tourist_map_01_s', bone = 28422 }, female = { dict = 'amb@world_human_tourist_map@female@base', clip = 'base', prop = 'p_tourist_map_01_s', bone = 28422 } },
    { name = 'beer', label = 'Beer', male = { dict = 'amb@world_human_partying@male@partying_beer@base', clip = 'base', prop = 'prop_amb_beer_bottle', bone = 28422 }, female = { dict = 'amb@world_human_partying@female@partying_beer@base', clip = 'base', prop = 'prop_amb_beer_bottle', bone = 28422 } },
    { name = 'arms_crossed', label = 'Arms crossed', male = { dict = 'anim@heists@heist_corona@single_team', clip = 'single_team_loop_boss' }, female = { dict = 'amb@world_human_hang_out_street@female_arms_crossed@base', clip = 'base' } },
    { name = 'clipboard', label = 'Clipboard', male = { dict = 'amb@world_human_clipboard@male@base', clip = 'base', prop = 'p_cs_clipboard', bone = 60309 }, female = { dict = 'amb@world_human_stand_mobile@female@text@base', clip = 'base', prop = 'prop_amb_phone', bone = 28422 } },
    { name = 'camera', label = 'Camera', male = { dict = 'amb@world_human_paparazzi@male@base', clip = 'base', prop = 'prop_pap_camera_01', bone = 28422 }, female = { dict = 'amb@world_human_tourist_mobile@female@base', clip = 'base', prop = 'prop_amb_phone', bone = 60309 } },
    { name = 'think', label = 'Thinking', male = { dict = 'misscarsteal4@aliens', clip = 'rehearsal_base_idle_director' }, female = { dict = 'misscarsteal4@aliens', clip = 'rehearsal_base_idle_director' } },
    { name = 'guard', label = 'Standing guard', male = { dict = 'amb@world_human_cop_idles@male@base', clip = 'base' }, female = { dict = 'amb@world_human_cop_idles@female@base', clip = 'base' } },
    { name = 'lounge', label = 'Lounging', male = { dict = 'anim@amb@casino@hangout@ped_male@stand@02b@base', clip = 'base' }, female = { dict = 'anim@amb@casino@hangout@ped_female@stand@02a@base', clip = 'base' } },
    { name = 'idle', label = 'Relaxed', male = { dict = 'anim@mp_corona_idles@male_a@base', clip = 'base' }, female = { dict = 'anim@mp_corona_idles@female_a@base', clip = 'base' } },
    { name = 'idle_team', label = 'Ready', male = { dict = 'anim@heists@heist_corona@team_idles@male_a', clip = 'idle' }, female = { dict = 'anim@heists@heist_corona@team_idles@female_a', clip = 'idle' } },
}

Config.Gestures = { -- the small nod when a character heads into the city
    ready = { male = { dict = 'gestures@m@standing@casual', clip = 'gesture_nod_yes_soft' }, female = { dict = 'gestures@f@standing@casual', clip = 'gesture_nod_yes_soft' } },
}

Config.Scenes = { -- places where the lineup stands; the built-in places use the planned layouts in shared/places.lua, a place without one uses its five spots, left to right as the camera sees them
    {
        id = 'penthouse', label = 'Eclipse Penthouse', district = 'Rockford Hills', kind = 'Interior', mood = 'Night',
        description = 'Floor-to-ceiling glass above the night city.',
        activities = { 'phone_call', 'coffee', 'arms_crossed', 'phone_text', 'think' }, -- what each character does here, the first goes to slot 1, names come from Config.Activities
        requires = 'bob74_ipl', -- the place only shows when this resource is started
        clock = { hour = 23, minute = 10 }, weather = 'EXTRASUNNY',
        interior = vector3(-786.4, 341.55, 216.857),
        hidden = vector4(-789.5, 326.0, 217.04, 0.0),
        camera = { pos = vector3(-786.4, 336.15, 217.14), look = vector3(-786.4, 341.55, 216.807), fov = 44.0 },
        intro = { pos = vector3(-791.2, 335.6, 218.3), look = vector3(-786.4, 341.55, 216.807), fov = 50.0 },
        light = { 255, 226, 200, 3.4, 1.1 },
        spots = {
            vector4(-788.7, 342.03, 216.838, 191.7),
            vector4(-787.55, 341.67, 216.838, 186.5),
            vector4(-786.4, 341.55, 216.857, 180.0),
            vector4(-785.25, 341.67, 216.857, 173.5),
            vector4(-784.1, 342.03, 216.838, 168.3),
        },
    },
    {
        id = 'casino_suite', label = 'Diamond Suite', district = 'Vinewood Park', kind = 'Interior', mood = 'Sunset',
        description = 'A private suite with the sun going down over Los Santos.',
        activities = { 'phone_call', 'smoke', 'beer', 'arms_crossed', 'lounge' },
        requires = 'bob74_ipl',
        clock = { hour = 19, minute = 40 }, weather = 'EXTRASUNNY',
        interior = vector3(961.42, 46.41, 116.164),
        hidden = vector4(966.5, 37.5, 116.16, 0.0),
        camera = { pos = vector3(965.915, 43.601, 116.46), look = vector3(961.42, 46.41, 116.114), fov = 44.0 },
        intro = { pos = vector3(967.0, 51.0, 117.6), look = vector3(961.42, 46.41, 116.114), fov = 50.0 },
        light = { 255, 222, 196, 3.2, 0.7 },
        spots = {
            vector4(959.862, 44.671, 116.164, 250.1),
            vector4(960.726, 45.488, 116.164, 244.6),
            vector4(961.42, 46.41, 116.164, 238.0),
            vector4(961.945, 47.438, 116.164, 231.4),
            vector4(962.3, 48.572, 116.164, 225.9),
        },
    },
    {
        id = 'observatory', label = 'Galileo Observatory', district = 'Vinewood Hills', kind = 'Outdoor', mood = 'Twilight',
        description = 'The terrace where the whole city lights up below.',
        activities = { 'binoculars', 'photo', 'coffee', 'map', 'phone_call' },
        clock = { hour = 21, minute = 20 }, weather = 'CLEAR',
        interior = false,
        hidden = vector4(-412.0, 1069.5, 323.8, 0.0),
        camera = { pos = vector3(-412.0, 1065.2, 324.15), look = vector3(-412.0, 1059.6, 323.791), fov = 44.0 },
        intro = { pos = vector3(-401.0, 1070.5, 331.5), look = vector3(-412.0, 1059.6, 323.791), fov = 50.0 },
        light = { 255, 220, 196, 3.8, 1.8 },
        spots = {
            vector4(-409.7, 1059.12, 323.841, 11.4),
            vector4(-410.85, 1059.48, 323.841, 6.3),
            vector4(-412.0, 1059.6, 323.841, 0.0),
            vector4(-413.15, 1059.48, 323.841, 353.7),
            vector4(-414.3, 1059.12, 323.841, 348.6),
        },
    },
    {
        id = 'motel', label = 'Pink Cage Motel', district = 'Alta', kind = 'Outdoor', mood = 'Night',
        description = 'Neon signs, motel doors and late-night talks.',
        activities = { 'smoke', 'beer', 'phone_call', 'arms_crossed', 'phone_text' },
        clock = { hour = 23, minute = 40 }, weather = 'CLEAR',
        interior = false,
        hidden = vector4(325.0, -212.0, 54.1, 0.0),
        camera = { pos = vector3(320.05, -209.584, 54.45), look = vector3(314.6, -207.6, 54.036), fov = 44.0 },
        intro = { pos = vector3(330.0, -204.5, 59.0), look = vector3(314.6, -207.6, 54.036), fov = 50.0 },
        light = { 255, 196, 232, 3.8, 1.6 },
        spots = {
            vector4(313.362, -209.597, 54.086, 261.1),
            vector4(314.094, -208.64, 54.086, 256.0),
            vector4(314.6, -207.6, 54.086, 250.0),
            vector4(314.881, -206.478, 54.086, 244.0),
            vector4(314.936, -205.275, 54.086, 238.9),
        },
    },
    {
        id = 'pier', label = 'Del Perro Pier', district = 'Del Perro', kind = 'Outdoor', mood = 'Golden hour',
        description = 'Under the Ferris wheel as the sun meets the ocean.',
        activities = { 'photo', 'coffee', 'binoculars', 'map', 'phone_call' },
        clock = { hour = 19, minute = 20 }, weather = 'EXTRASUNNY',
        interior = false,
        hidden = vector4(-1688.0, -1124.0, 13.1, 0.0),
        camera = { pos = vector3(-1683.2, -1127.0, 13.2), look = vector3(-1677.2, -1127.0, 13.245), fov = 46.0 },
        intro = { pos = vector3(-1700.0, -1136.0, 19.0), look = vector3(-1677.2, -1127.0, 13.245), fov = 50.0 },
        light = { 255, 214, 176, 3.2, 0.6 },
        spots = {
            vector4(-1676.72, -1124.7, 13.106, 100.7),
            vector4(-1677.08, -1125.85, 13.102, 95.9),
            vector4(-1677.2, -1127.0, 13.095, 90.0),
            vector4(-1677.08, -1128.15, 13.086, 84.1),
            vector4(-1676.72, -1129.3, 13.076, 79.3),
        },
    },
    {
        id = 'yacht', label = 'Private Yacht', district = 'Pacific Ocean', kind = 'Outdoor', mood = 'Sunset',
        description = 'An aft deck off the coast with nothing but sea behind you.',
        activities = { 'beer', 'binoculars', 'photo', 'lounge', 'phone_call' },
        requires = 'bob74_ipl',
        clock = { hour = 19, minute = 50 }, weather = 'EXTRASUNNY',
        interior = false,
        hidden = vector4(-2034.5, -1040.5, 5.9, 0.0),
        camera = { pos = vector3(-2035.51, -1034.071, 6.2), look = vector3(-2033.4, -1029.1, 5.832), fov = 46.0 },
        intro = { pos = vector3(-2026.5, -1039.0, 8.8), look = vector3(-2033.4, -1029.1, 5.832), fov = 50.0 },
        light = { 255, 214, 176, 3.2, 0.6 },
        spots = {
            vector4(-2035.269, -1027.872, 5.882, 168.4),
            vector4(-2034.373, -1028.578, 5.882, 163.2),
            vector4(-2033.4, -1029.1, 5.882, 157.0),
            vector4(-2032.348, -1029.438, 5.882, 150.8),
            vector4(-2031.219, -1029.591, 5.882, 145.6),
        },
    },
    {
        id = 'car_meet', label = 'LS Car Meet', district = 'Cypress Flats', kind = 'Interior', mood = 'Neon',
        description = 'The underground meet, engines ticking behind the crew.',
        activities = { 'clipboard', 'beer', 'phone_text', 'arms_crossed', 'smoke' },
        requires = 'bob74_ipl', minBuild = 2372, -- needs the Tuners update, hidden on older game builds
        clock = { hour = 22, minute = 0 }, weather = 'CLEAR',
        interior = vector3(-2004.0, 1099.0, -27.364),
        hidden = vector4(-2004.0, 1088.0, -27.36, 0.0),
        camera = { pos = vector3(-2004.0, 1093.0, -27.16), look = vector3(-2004.0, 1099.0, -27.414), fov = 46.0 },
        intro = { pos = vector3(-1994.5, 1089.0, -23.86), look = vector3(-2004.0, 1099.0, -27.414), fov = 50.0 },
        light = { 212, 196, 255, 3.8, 1.4 },
        spots = {
            vector4(-2006.4, 1099.48, -27.364, 191.2),
            vector4(-2005.2, 1099.12, -27.364, 186.1),
            vector4(-2004.0, 1099.0, -27.364, 180.0),
            vector4(-2002.8, 1099.12, -27.364, 173.9),
            vector4(-2001.6, 1099.48, -27.364, 168.8),
        },
        vehicles = { -- frozen cars parked behind the crew, only on this client
            { model = 'comet6', coords = vector4(-2000.4, 1103.2, -28.364, 215.0) },
            { model = 'rt3000', coords = vector4(-2004.0, 1103.9, -28.364, 180.0) },
            { model = 'tailgater2', coords = vector4(-2007.6, 1103.2, -28.364, 145.0) },
        },
    },
}
