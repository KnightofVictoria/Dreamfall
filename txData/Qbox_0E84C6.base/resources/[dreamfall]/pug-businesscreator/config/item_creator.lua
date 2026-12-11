Config = Config or {}
------------------------------
---------- [ITEM CREATOR] ----------

--## DONT CHANGE ANY OF THESE ##--

------------------------------
-- [ITEM CREATOR INGREDIENT SYSTEM]
-- Custom items created in-game must be built from ingredients.
-- The selected ingredients determine the final consumable stats.
Config.ItemCreator = {
    MinIngredients = 5,        -- minimum ingredient rows required
    MaxIngredients = 15,       -- maximum ingredient rows allowed
    AllowDuplicates = false,   -- if false, selecting the same ingredient again increases its amount
    AmountMin = 1,             -- min amount per ingredient
    AmountMax = 25,            -- max amount per ingredient
    NonFood = {
        MinIngredients = 5,     -- non-food items still need a full recipe, but do not give food/drink stats
        MaxIngredients = 15,
    },
    MysteryBox = {
        RequiredIngredients = 3, -- crafted business items that are always inside and required to craft the mystery box
        RewardItems = 3,         -- minimum crafted business items selected as possible rewards
        RequireRareChance = 0.5, -- at least one reward must use this chance
        ChancePresets = { 60, 35, 25, 15, 10, 5, 2.5, 1, 0.5 },
    },
    StatCaps = {               -- caps applied when totals are calculated
        hunger = 100,
        water = 100,
        health = 200,
        armor = 100,
        stress = 100,
    },
    -- DefaultPrice is used by the Business Creator Orders "Import Ingredients" button.
    Ingredients = {
        ["lettuce"] = { hunger = 12, water = 12, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },
        ["tomato"] = { hunger = 14, water = 12, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },
        ["onion"] = { hunger = 12, water = 8, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },
        ["garlic"] = { hunger = 7, water = 0, health = 3, armor = 0, stress = 0, DefaultPrice = 25 },
        ["potato"] = { hunger = 23, water = 4, health = 1, armor = 0, stress = 0, DefaultPrice = 25 },
        ["carrot"] = { hunger = 13, water = 7, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },
        ["cucumber"] = { hunger = 10, water = 17, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },
        ["peppers"] = { hunger = 13, water = 7, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },
        ["wheat"] = { hunger = 18, water = 0, health = 0, armor = 0, stress = 0, DefaultPrice = 25 },
        ["corn"] = { hunger = 17, water = 5, health = 1, armor = 0, stress = 0, DefaultPrice = 25 },
        ["milk_bottle"] = { hunger = 10, water = 17, health = 3, armor = 0, stress = 0, DefaultPrice = 25 },

        ["sugar"] = { hunger = 5, water = 0, health = 0, armor = 0, stress = 0, DefaultPrice = 25 },
        ["butter"] = { hunger = 7, water = 0, health = 0, armor = 0, stress = 0, DefaultPrice = 25 },
        ["eggs"] = { hunger = 10, water = 0, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },
        ["bakingsoda"] = { hunger = 4, water = 0, health = 0, armor = 0, stress = 0, DefaultPrice = 25 },

        ["breadslice"] = { hunger = 8, water = 0, health = 0, armor = 0, stress = 0, DefaultPrice = 25 },
        ["bread"] = { hunger = 8, water = 0, health = 0, armor = 0, stress = 0, DefaultPrice = 25 },

        ["fruit_mix"] = { hunger = 8, water = 8, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },
        ["citrus_extract"] = { hunger = 5, water = 10, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },
        ["tropical_mix"] = { hunger = 8, water = 8, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },

        ["spice_mix"] = { hunger = 4, water = 0, health = 1, armor = 0, stress = 0, DefaultPrice = 25 },
        ["herbal_extract"] = { hunger = 1, water = 5, health = 4, armor = 0, stress = 0, DefaultPrice = 25 },

        ["juice_concentrate"] = { hunger = 7, water = 13, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },
        ["soda_concentrate"] = { hunger = 5, water = 13, health = 0, armor = 0, stress = 0, DefaultPrice = 25 },
        ["energy_concentrate"] = { hunger = 5, water = 10, health = 0, armor = 5, stress = 0, DefaultPrice = 25 },
        ["caffeine"] = { hunger = 0, water = 10, health = 0, armor = 4, stress = 0, DefaultPrice = 25 },

        ["vitamin_mix"] = { hunger = 4, water = 4, health = 5, armor = 0, stress = 0, DefaultPrice = 25 },

        ["soup_broth"] = { hunger = 10, water = 12, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },

        ["rice"] = { hunger = 9, water = 0, health = 0, armor = 0, stress = 0, DefaultPrice = 25 },
        ["noodles"] = { hunger = 8, water = 0, health = 0, armor = 0, stress = 0, DefaultPrice = 25 },
        ["tortilla"] = { hunger = 8, water = 0, health = 0, armor = 0, stress = 0, DefaultPrice = 25 },

        ["cream"] = { hunger = 8, water = 7, health = 1, armor = 0, stress = 0, DefaultPrice = 25 },
        ["pickles"] = { hunger = 7, water = 7, health = 0, armor = 0, stress = 0, DefaultPrice = 25 },

        ["lemon"] = { hunger = 4, water = 8, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },
        ["lime"] = { hunger = 4, water = 8, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },

        ["cheese"] = { hunger = 8, water = 0, health = 1, armor = 0, stress = 0, DefaultPrice = 25 },
        ["beans"] = { hunger = 9, water = 4, health = 2, armor = 0, stress = 0, DefaultPrice = 25 },
        ["peanuts"] = { hunger = 8, water = 0, health = 0, armor = 4, stress = 0, DefaultPrice = 25 },
        ["chocolate"] = { hunger = 8, water = 0, health = 0, armor = 4, stress = 0, DefaultPrice = 25 },

        ["fish"] = { hunger = 18, water = 0, health = 2, armor = 2, stress = 0, DefaultPrice = 25 },
        ["gg_hunting_meat"] = { hunger = 25, water = 20, health = 2, armor = 2, stress = 0, DefaultPrice = 25 },
    },
}
------------------------------
