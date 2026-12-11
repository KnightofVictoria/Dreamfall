PugFoodCreate = PugFoodCreate or {}

PugFoodCreate.CookStationPropPresets = { -- Preset prop layouts selected while placing craft stations.
    {
        key = "none",
        label = "None",
        props = {}
    },
    {
        key = "food_sort",
        label = "Food Sort Mini Game",
        props = {}
    },
    {
        key = "burger",
        label = "Burger Assembly",
        props = {
            { model = "prop_griddle_01",     offset = { x = -0.04, y =  0.00, z = 0.005 }, rotation = { x = 0.0,   y = 0.0, z = 0.0 }, scale = 0.42 },
            { model = { "v_res_mplatelrg" }, offset = { x = 0.44, y =  0.00, z = 0.000 }, rotation = { x = 0.0,   y = 0.0, z = 0.0 }, scale = 0.80 },
            { model = "burger_meat_raw",     offset = { x = -0.46, y = -0.05, z = 0.005 }, rotation = { x = 0.0,   y = 0.0, z = 0.0 } },
            { model = "burger_bun_top",      offset = { x =  0.02, y =  0.255, z = 0.005 }, rotation = { x = 180.0, y = 0.0, z = 0.0 } },
            { model = "cheese_slice",        offset = { x = -0.28, y =  0.255, z = 0.005 }, rotation = { x = 0.0,   y = 0.0, z = 0.0 } },
            { model = "lettuce_piece",       offset = { x = -0.12, y =  0.255, z = 0.005 }, rotation = { x = 0.0,   y = 0.0, z = 0.0 } },
            { model = "tomato_slice",        offset = { x = -0.44, y =  0.255, z = 0.005 }, rotation = { x = 0.0,   y = 0.0, z = 0.0 } },
            { model = "red_onion_slices",    offset = { x = -0.46, y =  0.14, z = 0.005 }, rotation = { x = 0.0,   y = 0.0, z = 0.0 } },
            { model = "burger_bun_top",      offset = { x =  0.18, y =  0.255, z = 0.005 }, rotation = { x = 0.0,   y = 0.0, z = 0.0 } },
        }
    },
    {
        key = "nuggets_fries",
        label = "Fries Assembly",
        props = {
            { model = "french_fries",         offset = { x = -0.24, y =  0.02, z = 0.035 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "french_fry_container", offset = { x =  0.12, y = -0.045, z = 0.000 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "h4_prop_h4_saltshaker_01a", offset = { x = 0.02, y = -0.22, z = 0.045 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
        }
    },
    {
        key = "pizza",
        label = "Pizza Assembly",
        props = {
            { model = "pizza_dough",      offset = { x =  0.16, y =  0.00, z = 0.010 }, rotation = { x = 0.0, y = 0.0, z = 0.0 }, scale = 1.0 },
            { model = "shredded_cheese",   offset = { x = -0.24, y =  0.10, z = 0.020 }, rotation = { x = 0.0, y = 0.0, z =   8.0 }, scale = 0.28 },
            { model = "pepperoni_slice",  offset = { x = -0.20, y = -0.15, z = 0.020 }, rotation = { x = 0.0, y = 0.0, z = -18.0 }, scale = 0.28 },
            { model = "pepperoni_slice",  offset = { x = -0.12, y = -0.11, z = 0.020 }, rotation = { x = 0.0, y = 0.0, z =  12.0 }, scale = 0.28 },
            { model = "pepperoni_slice",  offset = { x = -0.18, y = -0.03, z = 0.020 }, rotation = { x = 0.0, y = 0.0, z =  38.0 }, scale = 0.28 },
            { model = "pepperoni_slice",  offset = { x = -0.10, y =  0.04, z = 0.020 }, rotation = { x = 0.0, y = 0.0, z = -32.0 }, scale = 0.28 },
            { model = "pepperoni_slice",  offset = { x = -0.04, y = -0.04, z = 0.020 }, rotation = { x = 0.0, y = 0.0, z =  54.0 }, scale = 0.28 },
            { model = "red_onion_slices", offset = { x = -0.12, y =  0.12, z = 0.020 }, rotation = { x = 0.0, y = 0.0, z =  16.0 }, scale = 0.36 },
            { model = "red_onion_slices", offset = { x = -0.05, y =  0.15, z = 0.020 }, rotation = { x = 0.0, y = 0.0, z = -24.0 }, scale = 0.36 },
            { model = "red_onion_slices", offset = { x = -0.14, y =  0.04, z = 0.020 }, rotation = { x = 0.0, y = 0.0, z =  42.0 }, scale = 0.36 },
            { model = "basil_leaf",       offset = { x = -0.26, y =  0.20, z = 0.020 }, rotation = { x = 90.0, y = 0.0, z = -12.0 }, scale = 0.28 },
            { model = "basil_leaf",       offset = { x = -0.20, y =  0.24, z = 0.020 }, rotation = { x = 90.0, y = 0.0, z =  34.0 }, scale = 0.28 },
            { model = "basil_leaf",       offset = { x = -0.14, y =  0.21, z = 0.020 }, rotation = { x = 90.0, y = 0.0, z = -46.0 }, scale = 0.28 },
            { model = "basil_leaf",       offset = { x = -0.08, y =  0.24, z = 0.020 }, rotation = { x = 90.0, y = 0.0, z =  70.0 }, scale = 0.28 },
            { model = "h4_prop_h4_saltshaker_01a", offset = { x = 0.48, y = -0.10, z = 0.055 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
        }
    },
    {
        key = "chicken_nuggets",
        label = "Nuggets Assembly",
        props = {
            { model = "chicken_nugget",       offset = { x = -0.24, y = -0.02,  z = 0.115 }, rotation = { x = 90.0, y = 0.0, z = -18.0 }, scale = 0.42 },
            { model = "chicken_nugget",       offset = { x = -0.16, y =  0.015, z = 0.115 }, rotation = { x = 90.0, y = 0.0, z =  16.0 }, scale = 0.42 },
            { model = "chicken_nugget",       offset = { x = -0.08, y = -0.025, z = 0.115 }, rotation = { x = 90.0, y = 0.0, z =  42.0 }, scale = 0.42 },
            { model = "chicken_nugget",       offset = { x = -0.20, y =  0.08,  z = 0.115 }, rotation = { x = 90.0, y = 0.0, z = -36.0 }, scale = 0.42 },
            { model = "chicken_nugget",       offset = { x = -0.12, y =  0.075, z = 0.115 }, rotation = { x = 90.0, y = 0.0, z =   8.0 }, scale = 0.42 },
            { model = "french_fry_container", offset = { x =  0.18, y = -0.085, z = 0.020 }, rotation = { x = 0.0, y = 0.0, z = 0.0 }, scale = 1.12 },
            { model = "h4_prop_h4_saltshaker_01a", offset = { x = 0.02, y = -0.22, z = 0.065 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
        }
    },
    {
        key = "drink",
        label = "Drink Station",
        props = {
            { model = "apa_prop_cs_plastic_cup_01", offset = { x = -0.15, y =  0.00, z = -0.065 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "prop_ld_flow_bottle",         offset = { x =  0.06, y = -0.035, z = 0.055 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "h4_prop_battle_coconutdrink_01a", offset = { x =  0.20, y =  0.055, z = 0.055 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "prop_ice_cube_02",             offset = { x =  0.135, y = -0.125, z = -0.020 }, rotation = { x = 0.0, y = 0.0, z =  14.0 }, scale = 0.90 },
            { model = "prop_ice_cube_02",             offset = { x =  0.185, y = -0.125, z = -0.020 }, rotation = { x = 0.0, y = 0.0, z = -24.0 }, scale = 0.90 },
        }
    },
    {
        key = "energy_drink",
        label = "Energy Drink Assembly",
        props = {
            { model = "apa_prop_cs_plastic_cup_01", offset = { x = -0.15, y =  0.00, z = -0.065 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "prop_ld_flow_bottle",         offset = { x =  0.06, y = -0.035, z = 0.055 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "prop_energy_drink",           offset = { x =  0.20, y =  0.055, z = 0.055 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "prop_ice_cube_02",             offset = { x =  0.135, y = -0.125, z = -0.020 }, rotation = { x = 0.0, y = 0.0, z =  14.0 }, scale = 0.90 },
            { model = "prop_ice_cube_02",             offset = { x =  0.185, y = -0.125, z = -0.020 }, rotation = { x = 0.0, y = 0.0, z = -24.0 }, scale = 0.90 },
        }
    },
    {
        key = "beer",
        label = "Beer Assembly",
        props = {
            { model = "apa_prop_cs_plastic_cup_01", offset = { x = -0.15, y =  0.00, z = -0.065 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "prop_ld_flow_bottle",         offset = { x =  0.06, y = -0.035, z = 0.055 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "prop_beer_stzopen", offset = { x =  0.26, y =  0.055, z = -0.055 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "prop_ice_cube_02",             offset = { x =  0.135, y = -0.125, z = -0.020 }, rotation = { x = 0.0, y = 0.0, z =  14.0 }, scale = 0.90 },
            { model = "prop_ice_cube_02",             offset = { x =  0.185, y = -0.125, z = -0.020 }, rotation = { x = 0.0, y = 0.0, z = -24.0 }, scale = 0.90 },
        }
    },
    {
        key = "foam_drink",
        label = "Foam Drink Assembly",
        props = {
            { model = "styrofoam_double_cup", offset = { x = -0.15, y =  0.00, z = -0.035 }, rotation = { x = 0.0, y = 0.0, z = 0.0 }, scale = 0.85 },
            { model = "prop_ld_flow_bottle", offset = { x =  0.06, y = -0.035, z = 0.015 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "prop_cs_script_bottle_01", offset = { x =  0.20, y =  0.055, z = -0.055 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "prop_ice_cube_02", offset = { x =  0.135, y = -0.175, z = -0.020 }, rotation = { x = 0.0, y = 0.0, z =  14.0 }, scale = 0.90 },
            { model = "prop_ice_cube_02", offset = { x =  0.185, y = -0.175, z = -0.020 }, rotation = { x = 0.0, y = 0.0, z = -24.0 }, scale = 0.90 },
        }
    },
    {
        key = "coffee",
        label = "Coffee Assembly",
        props = {
            { model = "apa_prop_cs_plastic_cup_01", offset = { x = -0.15, y =  0.00, z = -0.065 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "prop_ld_flow_bottle",         offset = { x =  0.06, y = -0.035, z = 0.055 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "p_amb_coffeecup_01", offset = { x =  0.20, y =  0.055, z = 0.030 }, rotation = { x = 0.0, y = 0.0, z = 0.0 } },
            { model = "prop_ice_cube_02",             offset = { x =  0.135, y = -0.125, z = -0.020 }, rotation = { x = 0.0, y = 0.0, z =  14.0 }, scale = 0.90 },
            { model = "prop_ice_cube_02",             offset = { x =  0.185, y = -0.125, z = -0.020 }, rotation = { x = 0.0, y = 0.0, z = -24.0 }, scale = 0.90 },
        }
    },
    {
        key = "bagged_food",
        label = "Bagged Food",
        props = {
            { model = "prop_food_bag2", offset = { x =  0.10, y =  0.00, z = 0.030 }, rotation = { x = 0.0, y = 0.0, z = 0.0 }, scale = 0.60 },
            { model = "prop_cs_burger_01",  offset = { x = -0.32, y = -0.08, z = 0.042 }, rotation = { x = 0.0, y = 0.0, z = 0.0 }, scale = 0.52 },
            { model = "french_fries_in_container", offset = { x = -0.36, y =  0.10, z = 0.075 }, rotation = { x = 0.0, y = 0.0, z = -12.0 }, scale = 0.52 },
            { model = "apa_prop_cs_plastic_cup_01", offset = { x = -0.18, y =  0.22, z = 0.005 }, rotation = { x = 0.0, y = 0.0, z = 0.0 }, scale = 0.68 },
        }
    },
}

PugFoodCreate.Assemblies = {
    shared = {
        placeGhostAlpha = 105,
        dragFollow = 0.18,
        dragSnapDistance = 0.01,
    },
    food_sort = PugFoodSortMinigame or {},
    burger = {
        presetKey = "burger",
        griddleOffset = { x = -0.04, y = 0.0, z = 0.04 },
        grillOffset = { x = -0.04, y = 0.0, z = 0.12 },
        stackOffset = { x = 0.44, y = 0.0, z = 0.08 },
        stackDropRadius = 0.30,
        griddleScale = 0.42,
        plateModels = { "v_res_mplatelrg" },
        plateOffset = { x = 0.44, y = 0.0, z = 0.035 },
        plateScale = 0.80,
        cookFx = {
            asset = "core",
            name = "ent_anim_bbq",
            scale = 0.60,
            scaleX = 0.5,
            offset = { x = 0.0, y = 0.0, z = 0.012 },
            rotation = { x = 0.0, y = 0.0, z = 0.0 },
        },
        steps = {
            { id = "raw_patty", label = "Raw Meat", kind = "patty", action = "grill", sourceIndex = 3, grillOffsetKey = "grillOffset", hint = "Drag the raw patty onto the grill.", statusHint = "Cook Patty" },
            { id = "bottom_bun", label = "Bottom Bun", kind = "bun", action = "assemble", sourceIndex = 4, placementOffset = { x = 0.0, y = 0.0, z = 0.0 }, hint = "Drag the bottom bun onto the plate.", statusHint = "Next: Bottom Bun" },
            { id = "cooked_patty", label = "Cooked Meat", kind = "patty", action = "assemble", model = { "burger_meat_cooked" }, placementOffset = { x = 0.0, y = 0.0, z = 0.035 }, rotation = { x = 0.0, y = 0.0, z = 0.0 }, usesCooked = "raw_patty", hint = "Drag the cooked patty onto the bun.", statusHint = "Next: Cooked Patty" },
            { id = "cheese", label = "Cheese", kind = "cheese", action = "assemble", sourceIndex = 5, placementOffset = { x = 0.0, y = 0.0, z = 0.055 }, hint = "Drag the cheese onto the burger.", statusHint = "Next: Cheese" },
            { id = "lettuce", label = "Lettuce", kind = "lettuce", action = "assemble", sourceIndex = 6, placementOffset = { x = 0.0, y = 0.0, z = 0.075 }, hint = "Drag the lettuce onto the burger.", statusHint = "Next: Lettuce" },
            { id = "tomato", label = "Tomato", kind = "tomato", action = "assemble", sourceIndex = 7, placementOffset = { x = 0.0, y = 0.0, z = 0.095 }, hint = "Drag the tomato onto the burger.", statusHint = "Next: Tomato" },
            { id = "onion", label = "Onion", kind = "onion", action = "assemble", sourceIndex = 8, placementOffset = { x = 0.0, y = 0.0, z = 0.115 }, hint = "Drag the onion onto the burger.", statusHint = "Next: Onion" },
            { id = "top_bun", label = "Top Bun", kind = "bun", action = "assemble", sourceIndex = 9, placementOffset = { x = 0.0, y = 0.0, z = 0.145 }, hint = "Drag the top bun onto the burger.", statusHint = "Next: Top Bun" },
        },
    },
    fries = {
        presetKey = "nuggets_fries",
        containerModel = "french_fry_container",
        completeModel = "french_fries_in_container",
        completeZOffset = 0.11,
        saltModel = "h4_prop_h4_saltshaker_01a",
        dropRadius = 0.30,
        saltClicks = 3,
        dragHoverZ = 0.14,
        saltScreenRadius = 0.09,
        saltDropRadius = 0.22,
        saltGhostAlpha = 105,
        saltShakeOffset = { x = -0.03, y = 0.0, z = 0.22 },
        saltFx = {
            asset = "core",
            name = "water_splash_animal_wade",
            scale = 1.0,
            scaleX = 0.5,
            zOffset = 0.0,
            rotation = { x = 250.0, y = 0.0, z = 0.0 },
        },
        steps = {
            { id = "fries", label = "Fries", kind = "fries", action = "assemble", sourceIndex = 1, placementOffset = { x = 0.0, y = 0.0, z = 0.025 }, hint = "Drag the fries into the container.", statusHint = "Next: Fries", markerSize = 0.18 },
            { id = "salt", label = "Salt", kind = "ingredient", action = "salt", sourceIndex = 3, hint = "Drag the salt shaker into the faded guide.", statusHint = "Move Salt", statusText = "Waiting" },
        },
    },
    nuggets = {
        presetKey = "chicken_nuggets",
        required = 5,
        nuggetModel = "chicken_nugget",
        nuggetScale = 0.42,
        containerScale = 1.12,
        containerZ = 0.105,
        nuggetZ = 0.225,
        saltZ = 0.17,
        containerOffset = { x = 0.18, y = -0.085, z = 0.105 },
        saltOffset = { x = 0.02, y = -0.22, z = 0.17 },
        saltShakeOffset = { x = -0.015, y = 0.10, z = 0.28 },
        containerPlacementOffsets = {
            { x = -0.026, y = -0.018, z = 0.112, p = 90.0, r = -18.0 },
            { x = 0.0, y = -0.014, z = 0.122, p = 90.0, r = 10.0 },
            { x = 0.026, y = -0.004, z = 0.115, p = 90.0, r = 34.0 },
            { x = -0.014, y = 0.022, z = 0.132, p = 90.0, r = -36.0 },
            { x = 0.018, y = 0.024, z = 0.138, p = 90.0, r = 4.0 },
        },
        placementOffsets = {
            { x = -0.040, y = -0.030, z = 0.030 },
            { x = 0.020, y = -0.024, z = 0.038 },
            { x = 0.070, y = 0.020, z = 0.045 },
            { x = -0.018, y = 0.038, z = 0.052 },
            { x = -0.072, y = 0.016, z = 0.060 },
        },
        placementRotations = {
            { x = 90.0, y = 0.0, z = -18.0 },
            { x = 90.0, y = 0.0, z = 16.0 },
            { x = 90.0, y = 0.0, z = 42.0 },
            { x = 90.0, y = 0.0, z = -36.0 },
            { x = 90.0, y = 0.0, z = 8.0 },
        },
    },
    pizza = {
        presetKey = "pizza",
        baseModel = "pizza_dough",
        pepperoniModel = "pepperoni_slice",
        onionModel = "red_onion_slices",
        cheeseModel = "shredded_cheese",
        basilModel = "basil_leaf",
        pepperoniRequired = 5,
        onionRequired = 3,
        basilRequired = 4,
        cheeseStageRequired = 2,
        cheeseOuterRequired = 12,
        cheeseInnerRequired = 8,
        pepperoniScale = 0.28,
        onionScale = 0.36,
        basilScale = 0.28,
        cheeseSourceScale = 0.28,
        cheeseScale = { x = 0.32, y = 0.32, z = 0.13 },
        baseOffset = { x = 0.16, y = 0.0, z = 0.045 },
        toppingZ = 0.026,
        dropRadius = 0.36,
        dragHoverZ = 0.13,
        cheeseInnerSourceOffset = { x = -0.22, y = 0.14, z = 0.060 },
        cheeseInnerRotation = { x = 0.0, y = 0.0, z = -18.0 },
        cheeseCenterOffset = { x = 0.0, y = -0.006, z = 0.0 },
        cheeseOuterRadiusX = 0.122,
        cheeseOuterRadiusY = 0.092,
        cheeseInnerRadiusX = 0.065,
        cheeseInnerRadiusY = 0.048,
        cheeseHitRadiusX = 0.245,
        cheeseHitRadiusY = 0.185,
        cheeseOuterHitRadiusX = 0.285,
        cheeseOuterHitRadiusY = 0.215,
        cheeseOuterMinRadius = 0.34,
        cheeseOuterMaxRadius = 1.12,
        cheeseInnerRadius = 0.55,
        pepperoniFiveZOffset = 0.035,
        saltShakeOffset = { x = -0.02, y = 0.0, z = 0.27 },
        pepperoniPlacementOffsets = {
            { x = -0.055, y = -0.045, z = 0.026 },
            { x = 0.055, y = -0.050, z = 0.026 },
            { x = -0.005, y = 0.030, z = 0.026 },
            { x = -0.072, y = 0.060, z = 0.026 },
            { x = 0.050, y = 0.038, z = 0.061 },
        },
        pepperoniRotations = {
            { x = 0.0, y = 0.0, z = -18.0 },
            { x = 0.0, y = 0.0, z = 12.0 },
            { x = 0.0, y = 0.0, z = 38.0 },
            { x = 0.0, y = 0.0, z = -32.0 },
            { x = 0.0, y = 0.0, z = 54.0 },
        },
        onionPlacementOffsets = {
            { x = -0.030, y = 0.000, z = 0.032 },
            { x = 0.034, y = 0.015, z = 0.032 },
            { x = 0.000, y = -0.066, z = 0.032 },
        },
        onionRotations = {
            { x = 0.0, y = 0.0, z = 16.0 },
            { x = 0.0, y = 0.0, z = -24.0 },
            { x = 0.0, y = 0.0, z = 42.0 },
        },
        basilPlacementOffsets = {
            { x = -0.082, y = -0.006, z = 0.058 },
            { x = -0.012, y = 0.052, z = 0.060 },
            { x = 0.064, y = -0.026, z = 0.059 },
            { x = -0.038, y = -0.092, z = 0.066 },
        },
        basilRotations = {
            { x = 90.0, y = 0.0, z = -12.0 },
            { x = 90.0, y = 0.0, z = 34.0 },
            { x = 90.0, y = 0.0, z = -46.0 },
            { x = 90.0, y = 0.0, z = 70.0 },
        },
    },
    drink = {
        presetKey = "drink",
        title = "Drink Assembly",
        runLabel = "Pour drink",
        subtitle = "Pour the drink into the cup.",
        cupModel = "apa_prop_cs_plastic_cup_01",
        iceModel = "prop_ice_cube_02",
        iceRequired = 2,
        iceScale = 0.90,
        iceMarkerSize = 0.078,
        iceMarkerZOffset = -0.018,
        iceMarkerOffset = { x = 0.004, y = 0.018, z = 0.0 },
        iceDragHoverZ = 0.215,
        iceScreenRadius = 0.045,
        iceSourceOffsets = {
            { x = 0.135, y = -0.125, z = -0.020 },
            { x = 0.185, y = -0.125, z = -0.020 },
        },
        icePlacementOffsets = {
            { x = -0.018, y = 0.002, z = 0.118, p = 0.0, r = 14.0 },
            { x =  0.018, y = 0.008, z = 0.128, p = 0.0, r = -24.0 },
        },
        pourOneModel = "prop_ld_flow_bottle",
        pourTwoModel = "h4_prop_battle_coconutdrink_01a",
        cupPlaceOffset = { x = -0.02, y = -0.075, z = 0.045 },
        pourHoverOffset = { x = 0.058, y = 0.105, z = 0.205 },
        pourOneHoverOffset = { x = 0.058, y = 0.205, z = 0.205 },
        pourTwoHoverOffset = { x = 0.058, y = 0.105, z = 0.205 },
        pourMarkerZOffset = -0.06,
        placeMarkerSize = 0.12,
        pourMarkerSize = 0.11,
        pourOneFxOffset = { x = 0.018, y = 0.000, z = 0.158 },
        pourTwoFxOffset = { x = 0.018, y = 0.000, z = 0.158 },
        dropRadius = 0.14,
        pourDropRadius = 0.12,
        dragHoverZ = 0.055,
        pourDuration = 2300,
        pourFx = {
            asset = "scr_bike_business",
            name = "scr_bike_meth_meth_scoop_pour",
            scale = 0.5,
            scaleX = 0.5,
            rotation = { x = 86.0, y = 72.0, z = 166.0 },
        },
        pourRotation = { x = 82.0, y = 0.0, z = -18.0 },
        secondPourColor = { r = 0.25, g = 0.65, b = 1.0 },
        variants = {
            drink = {
                presetKeys = { "drink", "drinks", "drink_station", "drink_assembly", "soda", "soda_assembly" },
                presetKey = "drink",
                title = "Drink Assembly",
                runLabel = "Pour drink",
                subtitle = "Pour the drink into the cup.",
                pourTwoModel = "h4_prop_battle_coconutdrink_01a",
                pourTwoLabel = "Second Bottle",
                pourTwoHoverOffset = { x = 0.058, y = 0.205, z = 0.205 },
                pourTwoFxOffset = { x = 0.018, y = 0.000, z = 0.158 },
                secondPourColor = { r = 0.25, g = 0.65, b = 1.0 },
            },
            energy_drink = {
                presetKeys = { "energy_drink", "energy", "energy_station", "energy_drink_station", "energy_drink_assembly" },
                presetKey = "energy_drink",
                title = "Energy Drink Assembly",
                runLabel = "Pour energy drink",
                subtitle = "Pour the energy drink into the cup.",
                pourTwoModel = "prop_energy_drink",
                pourTwoLabel = "Energy Drink",
                pourTwoHoverOffset = { x = 0.058, y = 0.105, z = 0.205 },
                pourTwoFxOffset = { x = 0.008, y = 0.000, z = 0.150 },
                pourFx = {
                    asset = "cut_family4",
                    name = "cs_fam4_juice_pour",
                    scale = 0.8,
                    scaleX = 0.5,
                    rotation = { x = 150.0, y = -100.0, z = -80.0 },
                },
                secondPourColor = { r = 1.0, g = 1.0, b = 1.0 },
            },
            foam_drink = {
                presetKeys = { "foam_drink", "foam", "foam_station", "foam_drink_station", "foam_drink_assembly" },
                presetKey = "foam_drink",
                title = "Foam Drink Assembly",
                runLabel = "Pour foam drink",
                subtitle = "Pour the foam drink into the cup.",
                cupModel = "styrofoam_double_cup",
                cupScale = 0.85,
                cupPlaceOffset = { x = -0.075, y = -0.075, z = 0.045 },
                iceSourceOffsets = {
                    { x = 0.135, y = -0.175, z = -0.020 },
                    { x = 0.185, y = -0.175, z = -0.020 },
                },
                forceIceSourceOffsets = true,
                icePlacementOffsets = {
                    { x = -0.008, y = -0.045, z = 0.108, p = 0.0, r = 14.0 },
                    { x =  0.028, y = -0.035, z = 0.116, p = 0.0, r = -24.0 },
                },
                pourTwoModel = "prop_cs_script_bottle_01",
                pourTwoLabel = "Foam Bottle",
                pourOneSourceOffset = { x = 0.06, y = -0.035, z = 0.015 },
                forcePourOneSourceOffset = true,
                pourTwoSourceOffset = { x = 0.20, y = 0.055, z = -0.055 },
                forcePourTwoSourceOffset = true,
                pourTwoHoverOffset = { x = 0.058, y = 0.105, z = 0.205 },
                pourTwoFxOffset = { x = 0.020, y = 0.000, z = 0.178 },
                secondPourFx = {
                    asset = "core",
                    name = "ent_sht_steam",
                    scale = 0.85,
                    scaleX = 0.8,
                    disableColor = true,
                    visualStream = true,
                    anchorToTarget = true,
                    anchorPushToTarget = 0.012,
                    targetOffset = { x = 0.004, y = -0.012, z = 0.135 },
                    sourceMouthWidth = 0.018,
                    sourceWidth = 0.020,
                    targetWidth = 0.036,
                    sourceOutLength = 0.025,
                    segments = 5,
                    curveOffset = { x = -0.002, y = 0.004, z = -0.018 },
                    alpha = 0.50,
                    secondaryAlpha = 0.42,
                    rotation = { x = 0.0, y = 0.0, z = 0.0 },
                },
                secondPourColor = { r = 0.58, g = 0.0, b = 1.0, a = 0.50 },
            },
            beer = {
                presetKeys = { "beer", "beer_station", "beer_assembly", "lager", "lager_assembly" },
                presetKey = "beer",
                title = "Beer Assembly",
                runLabel = "Pour beer",
                subtitle = "Pour the beer into the cup.",
                pourTwoModel = { "prop_beer_stzopen"},
                pourTwoLabel = "Beer",
                pourTwoSourceOffset = { x = 0.26, y = 0.055, z = -0.055 },
                forcePourTwoSourceOffset = true,
                pourTwoHoverOffset = { x = 0.095, y = 0.305, z = 0.205 },
                pourTwoRotation = { x = 92.0, y = 0.0, z = -24.0 },
                pourTwoFxOffset = { x = 0.008, y = 0.005, z = 0.184 },
                pourFx = {
                    asset = "cut_exile2",
                    name = "cs_exile2_gas_liquid_pour",
                    scale = 0.5,
                    scaleX = 0.5,
                    worldSpace = true,
                    worldOffset = { x = -0.035, y = -0.170, z = 0.006 },
                    rotation = { x = 272.0, y = 0.0, z = 0.0 },
                },
                secondPourColor = { r = 1.0, g = 1.0, b = 1.0 },
            },
            coffee = {
                presetKeys = { "coffee", "coffee_station", "coffee_assembly" },
                presetKey = "coffee",
                title = "Coffee Assembly",
                runLabel = "Pour coffee",
                subtitle = "Pour the coffee into the cup.",
                pourTwoModel = "p_amb_coffeecup_01",
                pourTwoLabel = "Coffee",
                iceSourceOffsets = {
                    { x = 0.135, y = -0.125, z = -0.020 },
                    { x = 0.185, y = -0.125, z = -0.020 },
                },
                pourTwoHoverOffset = { x = -0.005, y = 0.155, z = 0.205 },
                pourTwoFxOffset = { x = 0.038, y = 0.026, z = 0.168 },
                pourFx = {
                    asset = "cut_exile2",
                    name = "cs_exile2_gas_liquid_pour",
                    scale = 0.5,
                    scaleX = 0.5,
                    worldSpace = true,
                    rotation = { x = 92.0, y = 0.0, z = 0.0 },
                },
                secondPourFx = {
                    asset = "cut_exile2",
                    name = "cs_exile2_gas_liquid_pour",
                    scale = 0.5,
                    scaleX = 0.5,
                    worldSpace = true,
                    followEntityRotation = true,
                    rotation = { x = 190.0, y = 0.0, z = 0.0 },
                },
                secondPourColor = { r = 1.0, g = 1.0, b = 1.0 },
            },
        },
    },
    bagged_food = {
        presetKey = "bagged_food",
        openBagModel = "prop_food_bag2",
        closedBagModel = "prop_food_bag1",
        bagOffset = { x = 0.10, y = 0.0, z = 0.030 },
        bagScale = 0.60,
        closedBagScale = 0.78,
        closedBagZOffset = 0.008,
        dropRadius = 0.38,
        dragHoverZ = 0.33,
        sealRadius = 0.085,
        sealMarkerSize = 0.006,
        sealProgressMarkerSize = 0.007,
        sealSegments = 12,
        sealThreshold = 0.86,
        sealStartOffset = { x = -0.126, y = -0.010, z = 0.275 },
        sealEndOffset = { x =  0.126, y = -0.010, z = 0.275 },
        openBagDragAlpha = 175,
        placedItemAlphaBeforeSeal = 210,
        steps = {
            { id = "bag_burger", label = "Burger", kind = "burger", action = "assemble", sourceIndex = 2, placementOffset = { x = -0.020, y = -0.012, z = 0.142 }, guideOffset = { x = -0.020, y = -0.012, z = 0.315 }, rotation = { x = 0.0, y = 0.0, z = -6.0 }, hint = "Drag the burger into the open bag.", statusHint = "Next: Burger", markerBallSize = 0.026 },
            { id = "bag_fries", label = "Fries", kind = "fries", action = "assemble", sourceIndex = 3, placementOffset = { x =  0.034, y =  0.006, z = 0.192 }, guideOffset = { x =  0.034, y =  0.006, z = 0.345 }, rotation = { x = 0.0, y = 0.0, z = 12.0 }, hint = "Drag the fries into the open bag.", statusHint = "Next: Fries", markerBallSize = 0.014 },
            { id = "bag_drink", label = "Drink", kind = "drink", action = "assemble", sourceIndex = 4, placementOffset = { x = -0.038, y =  0.044, z = 0.162 }, guideOffset = { x = -0.038, y =  0.044, z = 0.330 }, rotation = { x = 0.0, y = 0.0, z = 0.0 }, hint = "Drag the drink into the open bag.", statusHint = "Next: Drink", markerBallSize = 0.026 },
            { id = "bag_seal", label = "Seal Bag", kind = "seal", action = "seal", hint = "Hold and drag across the top of the open bag to seal it.", statusHint = "Seal Bag", statusText = "Seal 0%" },
        },
    },
}

function PugFoodAssemblyConfig(mode)
    return PugFoodCreate.Assemblies and PugFoodCreate.Assemblies[mode] or {}
end

function PugFoodAssemblySharedConfig()
    return PugFoodAssemblyConfig("shared")
end

function PugFoodAssemblyClone(value)
    if type(value) ~= "table" then return value end

    local copy = {}
    for key, entry in pairs(value) do
        copy[key] = PugFoodAssemblyClone(entry)
    end
    return copy
end

function PugFoodAssemblyPropPresets()
    local presets = PugFoodCreate and PugFoodCreate.CookStationPropPresets
    if type(presets) == "table" and #presets > 0 then
        return presets
    end

    return {
        { key = "none", label = "None", props = {} }
    }
end

function PugFoodAssemblyPreset(key)
    for _, preset in ipairs(PugFoodAssemblyPropPresets()) do
        if type(preset) == "table" and tostring(preset.key or "") == tostring(key or "") then
            return preset
        end
    end
    return nil
end

function PugFoodAssemblyPresetProp(presetKey, index)
    local preset = PugFoodAssemblyPreset(presetKey)
    local props = preset and (preset.props or preset.Props)
    local prop = type(props) == "table" and props[index] or nil
    return type(prop) == "table" and prop or nil
end

function PugFoodAssemblyPresetModel(presetKey, index, fallback)
    local prop = PugFoodAssemblyPresetProp(presetKey, index)
    return PugFoodAssemblyClone((prop and (prop.model or prop.Model)) or fallback)
end

function PugFoodAssemblyPresetOffset(presetKey, index, fallback)
    local prop = PugFoodAssemblyPresetProp(presetKey, index)
    return PugFoodAssemblyClone((prop and (prop.offset or prop.Offset)) or fallback)
end

function PugFoodAssemblyPresetRotation(presetKey, index, fallback)
    local prop = PugFoodAssemblyPresetProp(presetKey, index)
    return PugFoodAssemblyClone((prop and (prop.rotation or prop.Rotation)) or fallback)
end

function PugFoodAssemblyPresetScale(presetKey, index, fallback)
    local prop = PugFoodAssemblyPresetProp(presetKey, index)
    return (prop and (prop.scale or prop.Scale)) or fallback
end
