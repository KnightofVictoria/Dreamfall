fx_version 'cerulean'
game 'gta5'

name 'ozystudio-maisonroselle'
author 'OZYSTUDIO'
description 'Maison Roselle - French boutique patisserie and cafe MLO (Hawick, Vinewood). Map only.'
version '1.10.4'

this_is_a_map 'yes'

files {
    'interiorproxies.meta',
    'ozystudio_roselle_timecycle.xml',
    'stream/ozystudio_roselle.ytyp',
    'audio/ozystudio_roselle_radio_off_game.dat151.rel',
}

data_file 'DLC_ITYP_REQUEST' 'ozystudio_roselle.ytyp'
data_file 'INTERIOR_PROXY_ORDER_FILE' 'interiorproxies.meta'
data_file 'TIMECYCLEMOD_FILE' 'ozystudio_roselle_timecycle.xml'

-- The building used to be a music store: GTA's own radio emitter there is switched off with audio data (no script).
data_file 'AUDIO_GAMEDATA' 'audio/ozystudio_roselle_radio_off_game.dat'

dependency '/assetpacks'