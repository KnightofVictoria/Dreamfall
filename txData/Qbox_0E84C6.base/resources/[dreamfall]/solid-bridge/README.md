# SOLID Bridge

One api between SOLID Scripts resources and whatever your server runs: framework, inventory,
targeting, text prompts, progress bars, fuel, vehicle keys and society accounts. Free, open
source, and required by every SOLID script that talks to a framework.

## Install

1. Drop `solid-bridge` into your resources folder.
2. Start it after your framework and the systems it talks to, and before any SOLID script:

```cfg
ensure qb-core
ensure ox_lib
ensure ox_inventory
ensure ox_target
ensure solid-bridge
ensure solid-chat
```

3. That is it. Everything is detected on its own. To force a system, name it in `config.lua`.

Turn `BridgeConfig.Debug` on while setting up and the console tells you every choice it made.

## Supported

| System | Resources |
| --- | --- |
| Framework | qbx_core, qb-core, es_extended, or standalone |
| Inventory | ox_inventory, qb-inventory, qs-inventory, ps-inventory, codem-inventory, core_inventory, origen_inventory, tgiann-inventory, jpr-inventory, one_inventory, or the framework's own |
| Target | ox_target, sleepless_interact, qb-target |
| Text prompts | ox_lib, jg-textui, okokTextUI, cd_drawtextui, lation_ui, or GTA help text |
| Progress | ox_lib, lation_ui, progressbar, or a plain timer |
| Fuel | ox_fuel, LegacyFuel, cdn-fuel, ps-fuel, qb-fuel, lj-fuel, Renewed-Fuel, qs-fuelstations, okokGasStation, BigDaddy-Fuel, x-fuel, lc_fuel, savana-fuel, esx-sna-fuel, rcore_fuel, ti_fuel, or GTA fuel |
| Vehicle keys | qbx_vehiclekeys, qb-vehiclekeys, qs-vehiclekeys, Renewed-Vehiclekeys, wasabi_carlock, okokGarage, cd_garage, mk_vehiclekeys |
| Society accounts | qb-banking, Renewed-Banking, okokBanking, fd_banking, qs-banking, p_banking, tgg-banking, kartik-banking, tgiann-bank, wasabi_banking, qb-management, esx_addonaccount |

## Using it in your own resource

```lua
shared_scripts {
    '@solid-bridge/import.lua',
}

dependency 'solid-bridge'
```

That gives you a global `SOLID` table on both sides:

```lua
CreateThread(function()
    SOLID.await()
    print(SOLID.player.job())
end)
```

`SOLID.await(timeout)` waits until the bridge is up (30 seconds by default) and `SOLID.ready()`
tells you whether it is. Read namespaces fresh each time (`SOLID.player.job()`), do not store
`SOLID.player` in a local, so a bridge restart never leaves you holding stale functions.

## Client

| Call | What you get |
| --- | --- |
| `SOLID.framework()` | `'qb'`, `'qbx'`, `'esx'` or `'standalone'` |
| `SOLID.player.loaded()` | true once the character is loaded |
| `SOLID.player.dead()` | true while dead or in last stand |
| `SOLID.player.job()` | job name |
| `SOLID.player.jobInfo()` | `{ jobName, jobLabel, gradeName, gradeLabel, gradeRank, boss, onDuty }` |
| `SOLID.player.gang()` | gang name, label, grade label, grade level, or nil (QBCore and Qbox) |
| `SOLID.player.gangInfo()` | `{ gangName, gangLabel, gradeName, gradeLabel, gradeRank, boss }`, empty without a gang |
| `SOLID.player.money(account)` | `'cash'` or `'bank'` balance |
| `SOLID.player.meta(key)` | one metadata value, or all of it without a key |
| `SOLID.player.name()` | first name, last name |
| `SOLID.player.data()` | the raw framework player data |
| `SOLID.items.list()` | every item definition |
| `SOLID.items.inventory()` | the items the player carries |
| `SOLID.items.image(name)` | `nui://` path to the item image, or a neutral placeholder |
| `SOLID.vehicle.fuel(vehicle)` / `setFuel(vehicle, level)` | fuel level |
| `SOLID.vehicle.giveKeys(vehicle, plate, quiet)` / `removeKeys(vehicle, plate)` | vehicle keys, plate is optional; `quiet` skips the keys resource's own message where it can (qb-vehiclekeys) |
| `SOLID.vehicle.properties(vehicle)` | every mod, paint, livery, extra, neon and wheel setting plus damage (`bodyHealth`, `engineHealth`, `tankHealth`, broken `windows` and `doors`, burst `tyres`), in your framework's own format |
| `SOLID.vehicle.setProperties(vehicle, props)` | applies a table or JSON string from `properties`, QBCore, ESX or ox_lib, damage included |
| `SOLID.target.entity(entities, options)` / `clearEntity(entities, labels)` | target options on entities |
| `SOLID.target.model(models, options)` / `clearModel(models, labels)` | target options on models |
| `SOLID.target.box(name, coords, size, heading, options, debug)` | box zone, returns its handle |
| `SOLID.target.sphere(name, coords, radius, options, debug)` | sphere zone, returns its handle |
| `SOLID.target.clearZone(name)` | removes a zone by name or handle |
| `SOLID.ui.showText(text, position)` / `hideText()` | text prompt |
| `SOLID.ui.progress(options, callback, qbFormat)` | progress bar, returns true when it finished |
| `SOLID.notify(text, kind, duration)` | `kind` is `inform`, `success`, `error` or `warning` |

Target options use the ox_target shape (`label`, `icon`, `distance`, `onSelect`, `canInteract`,
`groups`, `items`, `event`, `serverEvent`) and are translated for qb-target on the fly.
`onSelect` receives the entity. Progress options use the ox_lib shape; pass `true` as the third
argument to hand over qb progressbar options instead.

## Server

| Call | What you get |
| --- | --- |
| `SOLID.framework()` | `'qb'`, `'qbx'`, `'esx'` or `'standalone'` |
| `SOLID.player.identifier(src)` | citizen id or identifier |
| `SOLID.player.name(src)` | first name, last name |
| `SOLID.player.job(src)` | job name, label, grade label, grade level |
| `SOLID.player.jobInfo(src)` | same table as the client |
| `SOLID.player.gang(src)` | gang name, label, grade label, grade level, or nil |
| `SOLID.player.onDuty(src)` | true when on duty (always true on ESX without a duty system) |
| `SOLID.player.dead(src)` / `meta(src, key)` / `coords(src)` | state, metadata, position |
| `SOLID.player.setMeta(src, key, value)` | writes one metadata value (QBCore and Qbox player metadata, ESX `setMeta`), false when the framework has none |
| `SOLID.player.isStaff(src, ace)` | staff check: the ace you pass, then `BridgeConfig.Staff` |
| `SOLID.money.cash(src)` / `bank(src)` | balances |
| `SOLID.money.addCash(src, amount, reason)` / `takeCash(...)` | cash, `take` fails when short |
| `SOLID.money.addBank(src, amount, reason)` / `takeBank(...)` | bank, `take` fails when short |
| `SOLID.society.balance(account)` / `deposit(account, amount, reason)` / `withdraw(...)` | job and society accounts |
| `SOLID.items.add(src, item, count, slot, metadata)` / `remove(...)` | returns true on success |
| `SOLID.items.count(src, item, metadata)` / `has(src, item, count)` | item checks |
| `SOLID.items.canCarry(src, item, count)` | weight and slot check |
| `SOLID.items.info(item)` | `{ name, label, weight, stack, description, image }` |
| `SOLID.vehicles.list(owner, filter)` | owned vehicles of a citizen id / identifier, `filter` can hold `state` and `garage` |
| `SOLID.vehicles.all({ garage, state }, limit)` | every owned vehicle parked in one garage, any owner (max 200) |
| `SOLID.vehicles.count({ owner, garage, state })` | number of owned vehicles matching every field you pass |
| `SOLID.vehicles.get(plate)` / `exists(plate)` / `owner(plate)` | one owned vehicle as `{ plate, owner, model, hash, props, garage, state, fuel, engine, body, depotPrice, job, type }` |
| `SOLID.vehicles.add({ owner, model, plate, props, garage, state })` | adds an owned vehicle, nil when the plate is taken |
| `SOLID.vehicles.update(plate, fields)` | writes `props`, `garage`, `state` (`'garaged'`, `'out'`, `'impound'`), `fuel`, `engine`, `body`, `owner`, `depotPrice` |
| `SOLID.vehicles.setPlate(old, new)` / `remove(plate)` | plate change (8 characters max, must be free) and delete |
| `SOLID.notify(src, text, kind, duration)` | notification on that player, `-1` for everyone |

Owned vehicles stay in your framework's own table (`player_vehicles` on QBCore and Qbox,
`owned_vehicles` on ESX) with the usual columns, so phone, MDT and mechanic scripts keep reading them.

## Events

Client side:

| Event | Arguments |
| --- | --- |
| `solid-bridge:playerLoaded` | none |
| `solid-bridge:playerUnloaded` | none |
| `solid-bridge:jobChanged` | name, label, grade label, grade level |
| `solid-bridge:gangChanged` | name, label, grade label, grade level (QBCore and Qbox) |
| `solid-bridge:inventoryChanged` | `{ action, item, count, slot, metadata }`, a net event, register it with `RegisterNetEvent` |

## Updates

On start the server console tells you whether you run the latest version. When an update is
out it shows the new version number. Download it from portal.cfx.re > Assets > Granted Assets.

## Support

Questions, bug reports and updates: [discord.gg/cCypB2QcMv](https://discord.gg/cCypB2QcMv)
