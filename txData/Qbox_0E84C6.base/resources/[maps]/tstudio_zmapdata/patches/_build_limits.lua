-- Maps that do not work from a certain game build on.
-- On a server whose sv_enforceGameBuild is fromBuild or newer, tstudio_zmapdata stops the map and prints the reason.
-- Read at runtime by server/build_limits.lua, so this file is a plain table, not a script.
--
--   resource  = the map's resource name (old names from Config.RenamedResources are matched too)
--   fromBuild = the first game build the map does NOT work on (the numbers sv_enforceGameBuild uses)
--   reason    = one sentence for the server owner: what changed in the game at that spot
return {
    {
        resource  = 'tstudio_ext_hill_mansion',
        fromBuild = 3717,
        reason    = "From game build 3717 on, Rockstar's own Tongva mansion stands on the Hill Mansion's spot.",
    },
}
