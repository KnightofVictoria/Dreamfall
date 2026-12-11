Config = Config or {}
------------------------------
---------- [GENERAL SETTINGS] ----------

Config.Debug = true -- enables debug poly for zones and prints
Config.DrawMarkerColor = {r = 250, g = 250, b = 250, a = 200} -- RGB color of the line and ball that is displayed when editing a business.
Config.AdvertiseBoardPlacementMarkerSize = 0.04 -- Marker size for selecting advertise board corners.

---------- [STRINGS] ----------
Config.Language = "en" -- Lua notifications and ox_lib menus. Options: "en", "japanese", "chinese", "spanish", "polish", "german" (aliases: "ja", "zh", "zh-cn", "es", "pl", "de")
Config.BusinessMenuCommand = "business" -- Command to open the business creator and editor menu.
Config.BusinessCreatorUiTranslation = {
    Enabled = true,
    DefaultLanguage = "en", -- Options: "en", "zh-cn", "ja", "fr", "pl", "es", "de"
}
Config.ViewAllCreatedItemsCommand = "createditems" -- Command to view and or remove any item that has been created in the server through the script.
Config.VehilceKeysGivenToPlayerEvent = "vehiclekeys:client:SetOwner" -- Event used to give player keys to vehicle if you are using the business garage feature.
Config.MagazineProp = "prop_cs_magazine" -- Magazine prop thats used when you look at business menu images.
Config.DefaultTargetRadius = 0.4 -- Default radius used for placed target zones unless a location overrides it.
------------------------------
---------- [BOOLS] ----------
Config.UsingNewQBCore = false -- If you are using an older qbcore server that has not been updated to the qbcore may 2024 2.0 version make this false. This mostly handles stashes for the inventory and the shops.
Config.UseProgressBar = true -- (CHANGE TRUE TO "ox_lib" IF YOU WANT TO USE THE OX_LIB PROGRESSBAR) If you dont have a progressbar in your server make this false.
Config.ShowBlipsOnMiniMapOnlyShortRange = true -- Make this false if you want blips on the minimap to be shown no matter how far you are from it.
Config.PullItemsFromOXInventory = true -- Make this true if you are qbcore and want the items list to be from the items in your ox_inventory script. (I DO NOT RECCOMEND THIS AT ALL AS ITS THE WRONG WAY TO DO YOUR SERVER)
Config.HavePlayersWalkToTarget = false -- Make this true if you want players to be forced to walk to target and do the animation (false makes it so that players are set in that position perfectly automatically when targeting something)
-- This setting is for if you want to put the image in your inventory yourself manually. If you want to use image links instead then keep this false.
Config.DontRequireURLImages = false -- Make this true if you want to use images from your inventory script instead of url's that make the image in your inventory for you. (YOU MUST MAKE THE NAME OF THE ITEM THE SAME AS THE IMAGE PNG. (QBCORE ONLY)

-- Item image handling for the Item Creator
-- If Config.DontRequireURLImages=false, the script will download this URL and save it into your inventory images folder.
-- Tip: If you only want FiveManage links, set AllowedDomains = { 'r2.fivemanage.com' } (or your FiveManage host).
Config.ItemImage = {
    AllowedDomains = {}, -- e.g. { 'r2.fivemanage.com' } (empty = allow all)
    AllowedExtensions = { 'png', 'gif' },
    MaxBytes = 2 * 1024 * 1024, -- 2MB
    SaveToInventory = false,
    -- Optional overrides (leave nil to auto-detect from Config.InventoryType)
    -- Resource = 'qb-inventory',
    -- Path = 'html/images/',
}

---------- [INTAGERS] ----------
Config.TVSpawnDistance = 25 -- Distance in meters the tv will spawn for players
------------------------------
---------- [TRAYS] ----------
Config.CounterTopTreySize = 100000 -- How much wight the counter top treys can hold. (Default is 100)
Config.CounterTopTreySlots = 10 -- How many item slots the counter top treys can hold. (Default is 10)
------------------------------
---------- [STORAGE] ----------
Config.BusinessStorageSize = 1000000 -- How much wight the businesses storage can hold. (Default is 1000)
Config.BusinessStorageSlots = 200 -- How many item slots the businesses storage can hold. (Default is 200)
------------------------------
---------- [LOCKERS] ----------
Config.BusinessLockerSize = 1000000 -- How much wight the businesses storage can hold. (Default is 1000)
Config.BusinessLockerSlots = 100 -- How many item slots the businesses storage can hold. (Default is 200)
------------------------------
