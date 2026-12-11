fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'STG Scripts'
description 'stgscripts.com | discord.gg/stg'
version '1.0.2'

shared_scripts {
    '@ox_lib/init.lua',
    'locales/*.lua',
    'shared/config.lua',
}

client_scripts {
    'client/world.lua',
    'client/freecam.lua',
    'client/gizmo.lua',
    'client/selection.lua',
    'client/ghosts.lua',
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'version.lua',
    'server/*.lua',
}

ui_page 'web/index.html'

files {
    'web/**/*',
}

dependencies {
    'ox_lib',
    'oxmysql',
    'stg_lib', -- https://github.com/stgscripts/stg_lib/releases/latest/download/stg_lib.zip
}

escrow_ignore {
    'locales/*.lua',
    'shared/config.lua',
}
dependency '/assetpacks'