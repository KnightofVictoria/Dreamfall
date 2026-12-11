Config = Config or {}
------------------------------
---------- [REGISTERS] ----------

Config.WorkersCommission = 0.0 -- (%) 10 % of the total register sale gets divided by all workers on duty and within the radius of the physical business location.
Config.BusinessCommission = 0.85 -- (%) Commission that goes to the business from each register sale.
Config.BillerCommission = 0.15 -- (%) Commission that goes to the worker who makes the sale at the register.

Config.RegisterDiscounts = {
    { key = "police", label = "Police", percent = 50, icon = "fa-solid fa-shield-halved" },
    { key = "ems", label = "EMS", percent = 50, icon = "fa-solid fa-truck-medical" },
    { key = "employee", label = "Employee", percent = 50, icon = "fa-solid fa-user-tag" },
    { key = "twentyfive", label = "25%", percent = 25, icon = "fa-solid fa-percent" },
}
