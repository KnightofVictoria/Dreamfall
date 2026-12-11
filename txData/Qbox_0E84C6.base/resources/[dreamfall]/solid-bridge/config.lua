BridgeConfig = {}

BridgeConfig.Debug = false -- true = prints every choice the bridge makes to the console, handy while setting up, keep false on a live server

BridgeConfig.Framework = 'auto' -- auto finds it on its own, or set it yourself: qb, qbx, esx or standalone

BridgeConfig.Systems = {
    Inventory = 'pure_inventory', -- auto, ox_inventory, qb-inventory, qs-inventory, ps-inventory, codem-inventory, core_inventory, origen_inventory, tgiann-inventory, jpr-inventory, one_inventory
    Target = 'auto', -- auto, ox_target, sleepless_interact, qb-target
    TextUI = 'auto', -- auto, ox_lib, jg-textui, okokTextUI, cd_drawtextui, lation_ui, native
    Progress = 'auto', -- auto, ox_lib, lation_ui, progressbar, native
    Fuel = 'auto', -- auto, ox_fuel, LegacyFuel, cdn-fuel, ps-fuel, qb-fuel, lj-fuel, Renewed-Fuel, qs-fuelstations, okokGasStation, BigDaddy-Fuel, x-fuel, lc_fuel, savana-fuel, esx-sna-fuel, rcore_fuel, ti_fuel, native
    Keys = 'auto', -- auto, qbx_vehiclekeys, qb-vehiclekeys, qs-vehiclekeys, Renewed-Vehiclekeys, wasabi_carlock, okokGarage, cd_garage, mk_vehiclekeys, native
    VehicleProps = 'auto', -- auto, qb-core, es_extended, native, how vehicle mods and paint are read and saved; auto uses your framework's own format so mechanic scripts keep working
    Society = 'auto', -- auto, qb-banking, Renewed-Banking, okokBanking, fd_banking, qs-banking, p_banking, tgg-banking, kartik-banking, tgiann-bank, wasabi_banking, qb-management, esx_addonaccount
    Appearance = 'pure_appearance', -- auto, illenium-appearance, fivem-appearance, qb-clothing, esx_skin, used to show saved characters and open the clothing menu
}

BridgeConfig.Staff = {
    Groups = { 'god', 'superadmin', 'admin', 'mod' }, -- framework groups that count as staff
    Aces = { 'command', 'solid.staff' }, -- ace permissions that count as staff too, a default server.cfg gives group.admin the 'command' ace
}
