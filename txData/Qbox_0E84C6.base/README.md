# Dreamfall RP — Fresh Qbox Server Starter

This is a **starter framework package**, not a complete preconfigured GTA/FiveM server binary.
It contains Dreamfall's server configuration template, SQL schema, a custom pigeon-mail resource,
and a small Dreamfall core foundation. It is designed for a fresh Qbox installation.

## Included
- `server.cfg.example` — starter configuration and resource startup order
- `sql/dreamfall.sql` — pigeon mail table
- `resources/[dreamfall]/dreamfall_core` — shared Dreamfall identity/config foundation
- `resources/[dreamfall]/dreamfall_pigeonmail` — persistent pigeon mail with custom NUI
- `resources/[dreamfall]/dreamfall_crafting` — safe starter recipe/config scaffold

## Required dependencies
Install these separately from their official sources:
- FXServer artifacts + txAdmin
- MariaDB/MySQL
- `oxmysql`
- `ox_lib`
- `qbx_core`
- `ox_inventory`

This package does **not** redistribute Qbox, ox_lib, oxmysql, or ox_inventory.

## Installation
1. Create a new FXServer server using txAdmin and install a current Qbox recipe.
2. Stop the server.
3. Copy the `[dreamfall]` folder into your server's `resources` directory.
4. Import `sql/dreamfall.sql` into the database used by your server.
5. Merge the relevant lines from `server.cfg.example` into your `server.cfg`.
   Keep your existing endpoint, license key, database connection string, and Qbox recipe settings.
6. Make sure the dependency resources start before Dreamfall resources.
7. Start the server and check the txAdmin console for errors.

Recommended order:
```
ensure oxmysql
ensure ox_lib
ensure qbx_core
ensure ox_inventory
ensure dreamfall_core
ensure dreamfall_pigeonmail
ensure dreamfall_crafting
```

## Pigeon mail
- In game, use `/pigeon` to open the mail UI.
- To send mail, enter the recipient's **character Citizen ID** and a subject/message.
- The recipient can open `/pigeon` to read it.
- Mail is stored in MySQL and remains after restarts.
- The sender's Citizen ID is taken from the server-side Qbox player object, not trusted from NUI.
- The UI polls the server for inbox/sent messages when opened.
- The starter version is text-only. Item attachments, physical pigeon travel, animations, and offline push notifications are planned extensions, not claimed as implemented.

## Important notes
- The custom mail UI is standalone NUI and does not replace `ox_inventory`'s inventory interface.
- Do not expose your database credentials or `sv_licenseKey` in screenshots or public repositories.
- Test on a private development server before using it live.
- Qbox APIs can change between releases. This resource uses the standard `exports.qbx_core:GetPlayer` pattern and should be checked against the exact Qbox build installed on your server.
