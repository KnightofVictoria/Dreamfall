lua54 'yes'
fx_version 'cerulean'
game 'gta5'

author 'zPug'
description 'Pug Business Creator'
version '3.1.7'

shared_scripts {
    'config/framework.lua',
    'config/general.lua',
    'config/elevator.lua',
    'config/orders.lua',
    'config/tablet.lua',
    'config/registers.lua',
    'config/access.lua',
    'config/language.lua',
    'config/language_de.lua',
    'config/animations.lua',
    'config/props.lua',
    'config/peds.lua',
    'config/item_creator.lua',
}
server_scripts {    
    '@ox_lib/init.lua',
    '@oxmysql/lib/MySQL.lua',
    'server/server.lua',
    'server/bossmenu.lua',
    'server/tablet.lua',
    'server/registers.lua',
}
client_scripts { 
    '@ox_lib/init.lua',
    'client/language.lua',
    'client/bossmenu.lua',
    'config/food_sort_minigame.lua',
    'config/food_create.lua',
    'client/client.lua',
    'client/open.lua',
    'client/tablet.lua',
    'client/foodcreate/burger.lua',
    'client/foodcreate/fries.lua',
    'client/foodcreate/nuggets.lua',
    'client/foodcreate/pizza.lua',
    'client/foodcreate/drink.lua',
    'client/foodcreate/bagged_food.lua',
    'client/targets.lua',
    'client/registers.lua',
    'client/gyzmo.lua',
}

ui_page 'html/index.html'
files {
    'html/index.html',
    'html/creator/creator.html',
    'html/shared/fa-fallback.css',
    'html/shared/de-translations.js',
    'html/shared/ui-translations.js',
    'html/creator/creator.css',
    'html/creator/creator.js',
    'html/orders/orders.html',
    'html/orders/orders.css',
    'html/orders/orders.js',
    'html/register/register.html',
    'html/register/register.css',
    'html/register/register.js',
    'html/foodsort/foodsort.html',
    'html/foodsort/foodsort.css',
    'html/foodsort/foodsort.js',
    'html/advertiseboard/advertiseboard.html',
    'html/tablet/tablet.html',
    'html/tablet/tablet.css',
    'html/tablet/tablet.js',
    'stream/**/*.ytyp',
}

-- Streamed food assembly prop archetypes.
data_file 'DLC_ITYP_REQUEST' 'stream/bun/burger_bun_top.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/cheese/cheese_slice.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/cookedmeat/burger_meat_cooked.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/lettuce/lettuce_piece.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/onion/red_onion_slices.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/rawmeat/burger_meat_raw.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/tomato/tomato_slice.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/chickennugget/chicken_nugget.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/frenchfries/french_fries.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/frenchfrycomplete/french_fries_in_container.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/frycontainer/french_fry_container.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/pizza/pizza_dough.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/pepperoni/pepperoni_slice.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/shreddedcheese/shredded_cheese.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/basil/basil_leaf.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/styrofoamcup/styrofoam_double_cup.ytyp'


escrow_ignore {
    'config/framework.lua',
    'config/general.lua',
    'config/elevator.lua',
    'config/orders.lua',
    'config/tablet.lua',
    'config/registers.lua',
    'config/access.lua',
    'config/language.lua',
    'config/animations.lua',
    'config/props.lua',
    'config/peds.lua',
    'config/item_creator.lua',
    'config/food_sort_minigame.lua',
    'config/food_create.lua',
    'client/language.lua',
    'client/open.lua',
    'client/targets.lua',
    'client/registers.lua',

    'server/server.lua',
    'server/registers.lua',
    
    'business_logs.json',
    'Presets/*.json',
}

dependency '/assetpacks'