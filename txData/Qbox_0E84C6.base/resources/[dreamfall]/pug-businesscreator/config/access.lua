Config = Config or {}
------------------------------
---------- [ACCESS AND FILTERS] ----------

---------- [TABLES] ----------
Config.BlacklistedTvLinkWords = { -- Blacklisted links or words within links here (if you have a - in the link make sure that the symbol % is before the -)
    "fuck",
    "porn",
}
Config.AllowedRoles = {
    "admin",
    "god",
    "superadmin",
}
Config.AccessGranted = { -- [CITIZEN ID'S] This only matters if they are not already an Config.AllowedRoles
    "CCZ77335",
    -- ADD MORE CITIZEN ID'S HERE IF YOU LIKE.
}
