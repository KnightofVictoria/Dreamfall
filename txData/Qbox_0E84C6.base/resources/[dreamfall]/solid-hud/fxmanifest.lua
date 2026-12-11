fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'SOLID Scripts'
version '1.0.1'
description 'SOLID HUD - status, vehicle, compass, money, job and weapon HUD with an in game admin setup panel'

shared_scripts {
    '@ox_lib/init.lua',
    '@solid-bridge/import.lua',
    'shared/config.lua',
    'shared/settings.lua',
}

client_scripts {
    'edits/cl_edits.lua',
    'client/locale.lua',
    'client/settings.lua',
    'client/minimap.lua',
    'client/weapons.lua',
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'edits/sv_edits.lua',
    'server/settings.lua',
    'server/main.lua',
    'server/version.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/**/*',
    'locales/*.json',
}

dependencies {
    'solid-bridge',
    'ox_lib',
    'oxmysql',
}

escrow_ignore {
    'shared/config.lua',
    'edits/cl_edits.lua',
    'edits/sv_edits.lua',
    'locales/*.json',
}

dependency '/assetpacks'