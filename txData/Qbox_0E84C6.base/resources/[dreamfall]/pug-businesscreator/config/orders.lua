Config = Config or {}
------------------------------
---------- [ORDERS] ----------

Config.OrdersBoxProp = "prop_cs_cardbox_01" -- Box prop used as the pickup point for the orders feature.
Config.OrdersPackageDelay = 30 -- Seconds between placing an order and the pickup box spawning for employees.

Config.NPCOrders = {
    PedModels = {
        "a_m_m_business_01",
        "a_f_y_business_02",
        "a_m_y_business_02",
        "a_f_y_tourist_01",
        "a_m_y_stbla_02",
    },
    CustomerNames = {
        "Alex",
        "Jordan",
        "Taylor",
        "Morgan",
        "Casey",
        "Riley",
        "Jamie",
        "Avery",
    },
    OrderInterval = { min = 300, max = 600 }, -- Seconds between new NPC delivery orders per business station.
    ItemAmount = { min = 1, max = 3 }, -- Number of different menu items requested in a generated NPC order.
    BusinessPayoutMultiplier = 1.0, -- Legacy multiplier for NPC order business earnings. BusinessPayout.Multiplier overrides this when set.
    BusinessPayout = {
        Multiplier = 1.0, -- Multiplies capped tablet item prices for business earnings.
        MaxPerItem = 250, -- Highest single item price that can count toward NPC order business payout.
        MaxPerOrder = 750, -- Highest total business payout for one completed NPC order.
    },
    Tip = { min = 150, max = 500 }, -- Player cash tip paid when completing an NPC order.
    CustomerScenario = true, -- Optional scenario for spawned delivery customers. false keeps the normal frozen ped stance.
    CompleteAnimationSeconds = 2, -- Minimum seconds after starting the handoff before the server removes items and pays out.
    DeliveryTargetRadius = 0.75,
    DeliveryTargetDistance = 2.0,
    DeliveryOrderProp = "prop_food_bs_bag_01",
    DeliveryPayProp = "hei_prop_heist_cash_pile",
    DeliveryBlip = {
        Enabled = true,
        Route = true,
        SetWaypoint = true,
        Sprite = 280,
        Color = 5,
        Scale = 0.85,
        Label = "NPC Delivery",
    },
    PlacementBlip = {
        Enabled = true,
        Sprite = 280,
        Color = 46,
        Scale = 0.7,
        Label = "NPC Delivery",
    },
    OrderExpireTime = 1800, -- Seconds before unaccepted/generated NPC orders expire.
}
