return {
    creatorName = 'Greencom Mapping',
    patches = {
        {
            name = 'Fix for Binco & Greencom MC Clubhouse Grapeseed',
            requiredMaps = { 'tstudio_binco', 'gc_clubhouse_b' },
            fixResource = 'tstudio_zpatch_binco_gc_clubhouse_b',
        },
        {
            name = 'Fix for LTD & Greencom MC Clubhouse Grapeseed',
            requiredMaps = { 'tstudio_gasstations', 'gc_clubhouse_b' },
            fixResource = 'tstudio_zpatch_ltd_gc_clubhouse_b',
        },
        {
            name = 'Fix for Binco, LTD & Greencom MC Clubhouse Grapeseed',
            requiredMaps = { 'tstudio_binco', 'tstudio_gasstations', 'gc_clubhouse_b' },
            fixResource = 'tstudio_zpatch_binco_ltd_gc_clubhouse_b',
        },
    }
}
