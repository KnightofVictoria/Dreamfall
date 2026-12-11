fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'SOLID Scripts'
version '1.0.2'
description 'SOLID Multichar - cinematic character lineup with lobby places, identity registration, appearance and spawn hand-off for any server'

provide 'qb-multicharacter'
provide 'esx_multicharacter'

shared_scripts {
    '@solid-bridge/import.lua',
    'config.lua',
    'shared/places.lua',
    'shared/locale.lua',
}

client_scripts {
    'client/rpc.lua',
    'client/scene.lua',
    'client/cl_edits.lua',
    'client/main.lua',
}

server_scripts {
    'server/rpc.lua',
    'server/sv_edits.lua',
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
}

escrow_ignore {
    'config.lua',
    'shared/places.lua',
    'client/cl_edits.lua',
    'server/sv_edits.lua',
    'locales/*.json',
}

dependency '/assetpacks'