fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'SOLID Scripts'
version '1.0.1'
description 'SOLID Shell Creator - build interiors in game from walls, floors, doors, windows, stairs, paint and furniture, place them anywhere and use them from any script'

shared_scripts {
    '@ox_lib/init.lua',
    '@solid-bridge/import.lua',
    'config.lua',
    'shared/locale.lua',
    'shared/utils.lua',
    'shared/kit.lua',
    'shared/furniture.lua',
    'shared/document.lua',
    'shared/compile.lua',
    'shared/layouts.lua',
}

client_scripts {
    'edits/cl_edits.lua',
    'client/core.lua',
    'client/ui.lua',
    'client/runtime.lua',
    'client/teleporters.lua',
    'client/editor.lua',
    'client/editor_draw.lua',
    'client/editor_tools.lua',
    'client/editor_props.lua',
    'client/community.lua',
    'client/main.lua',
    'client/showcase.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'config/server.lua',
    'edits/sv_edits.lua',
    'server/core.lua',
    'server/database.lua',
    'server/access.lua',
    'server/shells.lua',
    'server/instances.lua',
    'server/sessions.lua',
    'server/teleporters.lua',
    'server/bake.lua',
    'server/rpc.lua',
    'server/templates.lua',
    'server/pictures.lua',
    'server/community.lua',
    'server/commands.lua',
    'server/exports.lua',
    'server/main.lua',
    'server/version.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/js/*.js',
    'html/assets/*',
    'html/assets/kit/*',
    'html/assets/props/*',
    'html/assets/templates/*',
    'locales/*.json',
}

data_file 'DLC_ITYP_REQUEST' 'stream/solidsc_kit.ytyp'

dependencies {
    'solid-bridge',
    'ox_lib',
    'oxmysql',
}

escrow_ignore {
    'config.lua',
    'config/server.lua',
    'edits/cl_edits.lua',
    'edits/sv_edits.lua',
    'locales/*.json',
}

dependency '/assetpacks'