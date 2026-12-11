Config = Config or {}
------------------------------
---------- [ELEVATOR] ----------

Config.ElevatorMenuRadius = 4.0 -- If multiple elevators are near the interacted button, show a destination menu (meters).
Config.ElevatorGroupRadius = 4.0 -- Elevator points within this distance are treated as the same multi-floor elevator group.
Config.ElevatorFloorMergeDistance = 1.0 -- Floor targets closer than this are treated as the same floor.
Config.ElevatorAlwaysShowMenu = true -- Always open the elevator floor menu instead of instantly teleporting.

Config.ElevatorUpIcon = "fa-solid fa-arrow-up"
Config.ElevatorDownIcon = "fa-solid fa-arrow-down"
Config.ElevatorUpIconColor = "#22c55e"
Config.ElevatorDownIconColor = "#f97316"

Config.ElevatorMenuIcons = { -- Fallback icons used when an elevator option is not clearly up or down.
    "fa-solid fa-elevator",
    "fa-solid fa-up-down",
    "fa-solid fa-door-open",
    "fa-solid fa-building",
    "fa-solid fa-location-dot",
}

Config.ElevatorMenuIconColors = { -- Fallback icon colors used when an elevator option is not clearly up or down.
    "#22d3ee",
    "#60a5fa",
    "#a78bfa",
    "#f59e0b",
    "#22c55e",
    "#f97316",
    "#ec4899",
    "#facc15",
}

Config.ElevatorUseButtonSequence = true -- Face the elevator button, point, play the sound, then teleport.
Config.ElevatorPointAnimation = { AnimDict = "gestures@f@standing@casual", AnimAction = "gesture_point", Duration = 1000 }
Config.ElevatorNativeSound = { Name = "Lose_1st", Set = "GTAO_FM_Events_Soundset" }
Config.ElevatorInteractSound = { Name = "Shop", Distance = 3.0, Volume = 0.4 } -- Used only if InteractSound is started. Change Name if you add a custom elevator sound.
