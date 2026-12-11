PugFoodSortMinigame = {
    -- Internal/title text for this assembly. The current HUD hides the title,
    -- but it is still used for notifications and multi-craft labels.
    title = "Food Sort Rush",
    -- Instruction text shown under the red miss line.
    subtitle = "Sort the falling food icons before they reach the counter.",
    -- How many correct icons must be sorted to pass the minigame.
    targetScore = 10,
    -- How many missed/wrong icons are allowed before the craft cancels.
    lives = 1,
    -- Milliseconds between new falling icons. Lower = more icons, harder.
    spawnInterval = 1000,
    -- Starting fall speed in UI pixels per second. Higher = harder.
    fallSpeed = 55,
    -- Extra fall speed added after each successful sort. Set 0 for no ramp.
    speedRamp = 12,
    -- Drop-zone options. Each id is the category matched by falling icons.
    -- icon uses Font Awesome class names; color controls the icon/drop-zone tint.
    bins = {
        { id = "burger", label = "Burgers", icon = "fa-solid fa-burger", color = "#f97316" },
        { id = "coffee", label = "Coffee", icon = "fa-solid fa-mug-hot", color = "#f59e0b" },
        { id = "drink", label = "Drinks", icon = "fa-solid fa-glass-water", color = "#38bdf8" },
        { id = "pizza", label = "Pizza", icon = "fa-solid fa-pizza-slice", color = "#ef4444" },
        { id = "hotdog", label = "Hotdogs", icon = "fa-solid fa-hotdog", color = "#bef264" },
    },

    -- Camera used while playing the minigame. It sits just in front of the
    -- player's face and aims directly along the player's forward vector.
    camera = {
        -- Set false to leave the normal gameplay camera alone.
        enabled = true,

        -- Field of view for the temporary camera.
        fov = 58.0,

        -- Camera blend in/out time in milliseconds.
        blendTime = 250,

        -- Distance in front of the head bone to place the camera.
        forwardOffset = 0.16,

        -- Vertical offset from the head bone.
        upOffset = 0.03,

        -- How far ahead the camera aims.
        lookDistance = 6.0,

        -- How far below the face-forward aim point the camera looks.
        lookDownOffset = 6.0,

        -- true = use current gameplay camera direction, false = use ped facing.
        useGameplayCameraDirection = false,

        -- Prevents first-person mode while playing. Use false to disable.
        forceThirdPersonViewMode = 1,
    },
}
