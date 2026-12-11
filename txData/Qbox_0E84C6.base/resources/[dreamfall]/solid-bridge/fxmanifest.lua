fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'SOLID Scripts'
version '1.0.2'
description 'SOLID Bridge - one api for frameworks, inventories, targeting, text prompts, progress bars, fuel, vehicle keys and society accounts'

shared_scripts {
    'config.lua',
    'core/log.lua',
    'core/kit.lua',
    'core/pick.lua',
}

client_scripts {
    'services/framework.client.lua',
    'services/inventory.client.lua',
    'services/vehicle.client.lua',
    'services/properties.client.lua',
    'services/target.client.lua',
    'services/screen.client.lua',
    'services/appearance.client.lua',
    'services/housing.client.lua',
    'api/client.lua',
}

server_scripts {
    'services/database.server.lua',
    'services/framework.server.lua',
    'services/inventory.server.lua',
    'services/society.server.lua',
    'services/housing.server.lua',
    'services/characters.server.lua',
    'services/vehicles.server.lua',
    'api/server.lua',
    'core/version.lua',
}

files {
    'import.lua',
}

escrow_ignore {
    '**/*',
}

dependency '/assetpacks'