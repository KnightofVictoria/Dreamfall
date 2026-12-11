Config = Config or {}
------------------------------
---------- [ANIMATIONS] ----------

Config.Animations = { -- Animations that can be used for (registers, cookstations, supplies, trashcans, blips, duty, bossmenu, locker, animations, and peds options)
    [1] = {
        AnimDict = "timetable@ron@ig_3_couch",
        AnimAction = "base",
    },
    [2] = {
        AnimDict = "amb@prop_human_bbq@male@idle_a",
        AnimAction = "idle_b",
    },
    [3] = {
        AnimDict = "PROP_HUMAN_BUM_BIN",
        IsScenario = true, -- If the animation is a scenario make sure to put this. If its not a scenario make sure this isnt here.
    },
    [4] = {
        AnimDict = "PROP_HUMAN_ATM",
        IsScenario = true, -- If the animation is a scenario make sure to put this. If its not a scenario make sure this isnt here.
    },
    [5] = {
        AnimDict = "WORLD_HUMAN_CLIPBOARD",
        IsScenario = true, -- If the animation is a scenario make sure to put this. If its not a scenario make sure this isnt here.
    },
    [6] = {
        AnimDict = "clothingtie",
        AnimAction = "try_tie_positive_a",
    },
    [7] = {
        AnimDict = "mini@repair",
        AnimAction = "fixing_a_ped",
    },
    [8] = {
        AnimDict = "mini@strip_club@pole_dance@pole_dance1", -- Sripper dance needs to be a networked scene for its position to work properly for some reason.
        AnimAction = "pd_dance_01",
        IsNetWorkedScene = true,
    },
    [9] = {
        AnimDict = "mini@strip_club@private_dance@part1",
        AnimAction = "priv_dance_p1",
    },
    [10] = {
        AnimDict = "anim@heists@prison_heistig1_p1_guard_checks_bus",
        AnimAction = "loop",
    },
    [11] = {
        AnimDict = "WORLD_HUMAN_GUARD_STAND",
        IsScenario = true,
    },
    [12] = {
        AnimDict = "mp_common",
        AnimAction = "givetake1_a",
    },
    [13] = {
        AnimDict = "anim@amb@nightclub_island@dancers@beachdanceprop@",
        AnimAction = "mi_loop_m04",
        AnimationOptions = {
            Prop = 'ba_prop_battle_whiskey_opaque_s',
            PropBone = 28422,
            PropPlacement = {
                -0.0100,
                0.00,
                0.0,
                0.0,
                0.0,
                10.00
            },
            EmoteLoop = true,
            EmoteMoving = false,
        }
    },
    [14] = {
        AnimDict = "anim@amb@nightclub@lazlow@hi_railing@",
        AnimAction = "ambclub_13_mi_hi_sexualgriding_laz",
        AnimationOptions = {
            Prop = 'ba_prop_battle_glowstick_01',
            PropBone = 28422,
            PropPlacement = {0.0700,0.1400,0.0,-80.0,20.0},
            SecondProp = 'ba_prop_battle_glowstick_01',
            SecondPropBone = 60309,
            SecondPropPlacement = {0.0700,0.0900,0.0,-120.0,-20.0},
            EmoteLoop = true,
            EmoteMoving = true,
        }
    },
    [15] = {
        AnimDict = "anim@amb@nightclub@lazlow@ig1_vip@",
        AnimAction = "clubvip_base_laz",
    },
    [16] = {
        AnimDict = "gestures@f@standing@casual",
        AnimAction = "gesture_point",
    },
}
-- Add as many animations here to choose from when giving a created item an animation.
Config.ItemconsumerAnimation = { 
    ["eat"] = {
        AnimDict = "mp_player_inteat@burger",
        AnimAction = "mp_player_int_eat_burger_fp",
    },
    ["drink"] = {
        AnimDict = "mp_player_intdrink",
        AnimAction = "loop_bottle",
    },
    ["beer_drink"] = {
        Label = "Beer Drink",
        AnimDict = "mp_player_intdrink",
        AnimAction = "loop_bottle",
        AnimationOptions = {
            Prop = 'prop_amb_beer_bottle',
            PropBone = 18905,
            PropPlacement = {
                0.1200,
                0.0080,
                0.0300,
                240.0,
                -60.0,
                0.0
            },
            EmoteLoop = true,
            EmoteMoving = true,
        }
    },
    ["coffee_drink"] = {
        Label = "Coffee Drink",
        AnimDict = "mp_player_intdrink",
        AnimAction = "loop_bottle",
        AnimationOptions = {
            Prop = 'p_ing_coffeecup_01',
            PropBone = 18905,
            PropPlacement = {
                0.1200,
                0.0080,
                0.0300,
                240.0,
                -60.0,
                0.0
            },
            EmoteLoop = true,
            EmoteMoving = true,
        }
    },
    ["burger"] = {
        Label = "Burger",
        AnimDict = "mp_player_inteat@burger",
        AnimAction = "mp_player_int_eat_burger_fp",
        AnimationOptions = {
            Prop = 'prop_cs_burger_01',
            PropBone = 18905,
            PropPlacement = {
                0.1300,
                0.0500,
                0.0200,
                -50.0,
                16.0,
                60.0
            },
            EmoteLoop = true,
            EmoteMoving = true,
        }
    },
    ["box"] = {
        Label = "Box",
        AnimDict = "anim@heists@box_carry@",
        AnimAction = "idle",
        AnimationOptions = {
            Prop = "hei_prop_heist_box",
            PropBone = 60309,
            PropPlacement = {
                0.025,
                0.08,
                0.255,
                -145.0,
                290.0,
                0.0
            },
            onFootFlag = (Config.AnimFlag and Config.AnimFlag.MOVING) or 51,
            EmoteMoving = true,
        }
    },
    ["mystery_box_open"] = {
        Label = "Mystery Box Open",
        AnimDict = "amb@medic@standing@tendtodead@idle_a",
        AnimAction = "idle_a",
        AnimationOptions = {
            Sequence = "mystery_box_floor",
            ClosedProp = 'prop_food_cb_bag_01',
            OpenProp = 'prop_food_bs_bag_03',
            FloorDistance = 0.58,
            PutDownDuration = 650,
            MedicDuration = 1000,
            OpenHoldDuration = 1000,
            EmoteDuration = 2650,
            EmoteLoop = false,
            EmoteMoving = false,
        }
    },
    ["whiskey"] = {
        AnimDict = "anim@amb@nightclub_island@dancers@beachdanceprop@",
        AnimAction = "mi_loop_m04",
        AnimationOptions = {
            Prop = 'ba_prop_battle_whiskey_opaque_s',
            PropBone = 28422,
            PropPlacement = {
                -0.0100,
                0.00,
                0.0,
                0.0,
                0.0,
                10.00
            },
            EmoteLoop = true,
            EmoteMoving = false,
        }
    },
}
