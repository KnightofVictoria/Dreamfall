-- #########################################
-- Cafe Marina - IPL Variants
-- #########################################
-- Resource: tstudio_cafe_marina
--
-- Toggle exterior ymap variants on/off. Set enable = true on the variant you
-- want visible and false on the rest. An IPL name is the ymap filename WITHOUT
-- the .ymap extension. These must be authored/exported as SEPARATE ymaps for the
-- toggle to work (RequestIpl/RemoveIpl operate on ymap IPLs, not on .ydr props).

return {
    resource = "tstudio_cafe_marina",
    variants = {
        {
            name = "Loc01 Vespucci Beach Rope (Open vs Closed)",
            ipls = {
                { name = "tstudio_cafe_marina_ext_loc01_rope_open", enable = true }, -- Open
                { name = "tstudio_cafe_marina_ext_loc01_rope_closed",   enable = false  }, -- Closed
            },
        },
        {
            name = "Loc01 Vespucci Beach Sign (3d vs 2d)",
            ipls = {
                { name = "tstudio_cafe_marina_ext_loc01_sign_3d", enable = true }, -- 3d Sign
                { name = "tstudio_cafe_marina_ext_loc01_sign_2d",   enable = false  }, -- 2d Sign
            },
        },
        {
            name = "Loc02 Vespucci Water Ways Sign (3d vs 2d)",
            ipls = {
                { name = "tstudio_cafe_marina_ext_loc02_sign_3d", enable = true }, -- 3d Sign
                { name = "tstudio_cafe_marina_ext_loc02_sign_2d",   enable = false  }, -- 2d Sign
            },
        },
        {
            name = "Loc03 Vinewood Sign (3d vs 2d)",
            ipls = {
                { name = "tstudio_cafe_marina_ext_loc03_sign_3d", enable = true }, -- 3d Sign
                { name = "tstudio_cafe_marina_ext_loc03_sign_2d",   enable = false  }, -- 2d Sign
            },
        },
        {
            name = "Loc04 Sandy Shores Sign (3d vs 2d)",
            ipls = {
                { name = "tstudio_cafe_marina_ext_loc04_sign_3d", enable = true }, -- 3d Sign
                { name = "tstudio_cafe_marina_ext_loc04_sign_2d",   enable = false  }, -- 2d Sign
            },
        },
        {
            name = "Loc05 Paleto Bay (3d vs 2d)",
            ipls = {
                { name = "tstudio_cafe_marina_ext_loc05_sign_3d", enable = true }, -- 3d Sign
                { name = "tstudio_cafe_marina_ext_loc05_sign_2d",   enable = false  }, -- 2d Sign
            },
        },
    },
}
