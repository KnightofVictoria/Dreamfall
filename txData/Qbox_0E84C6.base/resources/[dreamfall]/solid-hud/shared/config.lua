Config = Config or {}

-- ═══════════════════════════════════════════════════════════════════
--  SOLID HUD
--  Everything else is configured in-game. Type the setup command below
--  as an admin to open the settings panel.
-- ═══════════════════════════════════════════════════════════════════

Config.Language = "en" -- Starting language. Available: en, es, fr, de, pt, it, nl, pl, tr, ru, ar, zh, ja. Changeable in-game.

Config.Debug = false -- true = prints debug messages in F8 and server console. Keep false on live servers.

Config.SetupCommand = "hudsetup" -- Admin command that opens the in-game settings panel (type /hudsetup).
Config.SetupAdminJobEnabled = false -- true = also let the job below open the setup panel, on top of ACE permissions.
Config.SetupAdminJobName = "admin" -- Job name allowed to open the setup panel when the option above is true.
