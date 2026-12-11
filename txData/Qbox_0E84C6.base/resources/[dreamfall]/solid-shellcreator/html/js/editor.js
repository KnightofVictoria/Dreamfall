window.Editor = (() => {
  const t = (key, params) => G.t(key, params)
  const ed = (a, body = {}) => G.nui('ed', Object.assign({ a }, body))
  const TOOLS = [
    ['select', 'cursor', '1'], ['room', 'room', '2'], ['wall', 'wall', '3'], ['opening', 'door', '4'], ['paint', 'paint', '5'],
    ['floor', 'floor', '6'], ['stairs', 'stairs', '7'], ['furniture', 'sofa', '8'], ['light', 'bulb', '9'], ['point', 'pin', '0'],
    ['build', 'layers', 'b'],
  ]
  const F = () => G.catalog.kit.features || {}
  const parseVal = (v) => (v === 'true' ? true : v === 'false' ? false : (v !== '' && !Number.isNaN(Number(v)) ? Number(v) : v))
  const palChips = (group, key, list, value, label) => `<div class="chips sc-opt">${list.map((id) => `<button class="chip cut${String(id) === String(value) ? ' is-on' : ''}" data-pgroup="${group}" data-pkey="${key}" data-pval="${id}">${G.esc(label(id))}</button>`).join('')}</div>`
  const fieldChips = (field, list, value, label) => `<div class="chips sc-opt">${list.map((id) => `<button class="chip cut${String(id) === String(value) ? ' is-on' : ''}" data-fchip="${field}" data-fval="${id}">${G.esc(label(id))}</button>`).join('')}</div>`
  const palToggle = (group, key, on, title, text) => `<button class="toggle cut" data-ptg="${group}" data-ptk="${key}" data-on="${on ? 1 : 0}"><span><b>${title}</b>${text ? `<small>${text}</small>` : ''}</span><i class="switch cut${on ? ' is-on' : ''}"><i></i></i></button>`
  const thumbOf = (key) => (F().thumbs || {})[key]
  const cardList = (data, list, value, label, thumbKey) => `<div class="sc-minis">${list.map((id) => {
    const src = thumbKey ? thumbOf(thumbKey(id)) : null
    return `<button class="sc-mini cut${String(id) === String(value) ? ' is-on' : ''}" ${data(id)}>${src ? `<img src="${G.esc(src)}" alt="" onerror="this.remove()">` : `<span class="sc-mini-none">${icon('x')}</span>`}<b>${G.esc(label(id))}</b></button>`
  }).join('')}</div>`
  const palCards = (group, key, list, value, label, thumbKey) => cardList((id) => `data-pgroup="${group}" data-pkey="${key}" data-pval="${id}"`, list, value, label, thumbKey)
  const fieldCards = (field, list, value, label, thumbKey) => cardList((id) => `data-fchip="${field}" data-fval="${id}"`, list, value, label, thumbKey)
  const SWEEPS = [4, 8, 16]
  const sweepLabel = (n) => t(Number(n) === 4 ? 'arc_quarter' : Number(n) === 8 ? 'arc_half' : 'arc_full')
  const KEYS = { w: 'w', a: 'a', s: 's', d: 'd', q: 'q', e: 'e', shift: 'shift' }
  const LIGHT_PRESETS = [[255, 226, 190], [255, 244, 229], [220, 235, 255], [255, 159, 67], [255, 92, 122], [54, 224, 160], [91, 140, 255], [174, 106, 251]]
  const POINTS = ['entry', 'exit', 'stash', 'wardrobe', 'garage', 'logout']
  const S = { state: null, node: null, parts: {}, sigs: {}, dockTab: null, category: 'seating', search: '', keys: {}, look: null, pan: null, lastMove: 0, moveTimer: null, pendingMove: null, lookAcc: { dx: 0, dy: 0 }, lookTimer: null }

  const st = () => S.state || {}
  const pal = () => st().palette || {}

  const matSelect = (kind, field, value) => G.select(`data-field="${field}"`, value, ((G.catalog.kit.materials || {})[kind] || []).map((m) => ({ value: m.id, label: m.label, pic: G.matThumb(kind, m.id, 0) })), { cls: 'dd-mat' })
  const shapeIcon = (kind) => (kind === 'window' ? 'window' : kind === 'arch' ? 'arch' : kind === 'garage' ? 'garage' : 'door')
  const picImg = (src) => (src ? `<img src="${G.esc(src)}" alt="" onerror="this.remove()">` : '')
  const doorPic = (model) => picImg(`${(G.catalog.furniture || {}).images || 'assets/props'}/${model}.webp`)

  const colourGrid = (field, value, small) => `<div class="sc-colours${small ? ' is-small' : ''}">${(G.catalog.kit.colours || []).map((hex, i) => `<button class="sc-swatch${Number(value) === i ? ' is-on' : ''}" style="background:${hex}" data-${field.startsWith('pal:') ? 'pal' : 'field'}="${field.replace('pal:', '')}" data-value="${i}" title="${i}"></button>`).join('')}</div>`

  const numberField = (field, value, unit, step) => `<label class="field cut sc-num"><input data-num="${field}" value="${G.esc(G.num(value, 3))}" inputmode="decimal" autocomplete="off" spellcheck="false" ${step ? `data-step="${step}"` : ''}>${unit ? `<span class="unit">${unit}</span>` : ''}</label>`

  const toggle = (field, on, title, text, kind = 'field') => `<button class="toggle cut" data-${kind}-toggle="${field}" data-on="${on ? 1 : 0}"><span><b>${title}</b>${text ? `<small>${text}</small>` : ''}</span><i class="switch cut${on ? ' is-on' : ''}"><i></i></i></button>`

  const top = () => {
    const s = st()
    const levels = s.levels || []
    const saved = s.saved ? t('saved_ago', { when: G.ago(s.saved) }) : t('not_saved_yet')
    return `
      <div class="frame sc-topbar"><div class="panel sc-topbar-in">
        <img class="brand" src="assets/solid-icon.png" alt="">
        <button class="sc-title" data-act="rename" title="${t('rename')}"><small>${t('brand')}</small><b>${G.esc(s.shell ? s.shell.label : '')}</b></button>
        <span class="sc-divider"></span>
        <div class="sc-levels">${levels.map((l, i) => `<button class="chip cut${s.level === i ? ' is-on' : ''}" data-level="${i}" title="${G.esc(l.label)}">${icon('levels')}${G.esc(l.label)}</button>`).join('')}
          <button class="ibtn cut" data-act="addLevel" title="${t('add_level')}" ${levels.length >= ((s.limits && s.limits.Levels) || 4) ? 'disabled' : ''}>${icon('plus')}</button>
          ${levels.length > 1 ? `<button class="ibtn cut" data-act="removeLevel" title="${t('remove_level')}">${icon('minus')}</button>` : ''}</div>
        <span class="sc-divider"></span>
        <div class="seg cut"><button class="cut${s.view === 'top' ? ' is-on' : ''}" data-view="top">${icon('map')}${t('view_top')}</button><button class="cut${s.view === '3d' ? ' is-on' : ''}" data-view="3d">${icon('cube')}${t('view_3d')}</button></div>
        <button class="ibtn cut${s.grid ? ' is-on' : ''}" data-toggle="grid" title="${t('toggle_grid')}">${icon('grid')}</button>
        <button class="ibtn cut${s.snap ? ' is-on' : ''}" data-toggle="snap" title="${t('toggle_snap')}">${icon('magnet')}</button>
        <button class="ibtn cut${s.ceilings ? ' is-on' : ''}" data-toggle="ceilings" title="${t('toggle_ceilings')}">${icon('ceiling')}</button>
        <span class="sc-divider"></span>
        <button class="ibtn cut" data-act="undo" ${s.undo ? '' : 'disabled'} title="${t('undo')}">${icon('undo')}</button>
        <button class="ibtn cut" data-act="redo" ${s.redo ? '' : 'disabled'} title="${t('redo')}">${icon('redo')}</button>
        <span class="sc-grow"></span>
        <div class="sc-members">${(s.members || []).slice(0, 5).map((m) => `<span class="sc-avatar hex" title="${G.esc(m.name)}">${G.esc((m.name || '?').slice(0, 1).toUpperCase())}</span>`).join('')}</div>
        <span class="sc-saved">${icon('save')}${saved}</span>
        <button class="btn btn-ghost cut" data-act="save">${icon('save')}${t('save')}</button>
        <button class="btn btn-ghost cut" data-act="walk">${icon('walk')}${t('walk')}</button>
        <button class="btn btn-primary cut" data-act="publish">${icon('upload')}${t('publish')}</button>
        <button class="x cut" data-act="close" title="${t('close')}">${icon('x')}</button>
      </div></div>`
  }

  const rail = () => {
    const s = st()
    return `<div class="frame sc-railbox"><div class="panel">${TOOLS.map(([id, ic, key]) => `<button class="rail-item cut${s.tool === id ? ' is-active' : ''}" data-tool="${id}" title="${t(`tool_${id}_help`)}">${icon(ic)}<b>${t(`tool_${id}`)}</b><em>${key}</em></button>`).join('')}</div></div>`
  }

  const kindTitle = (c) => t(`kind.${c}`)

  const WALL_TYPES = [['wall', 'wall'], ['half', 'half'], ['glasswall', 'glasswall'], ['glass', 'rail_glass'], ['metal', 'rail_metal']]
  const wallTypeOf = (item) => item.rail || (item.gw ? 'glasswall' : item.half ? 'half' : 'wall')
  const trimChoices = () => ['none'].concat(F().trims || [])
  const hasTrims = () => (F().trims || []).length > 0 || !!F().crown
  const trimPalette = () => {
    if (!hasTrims()) return ''
    const tr = pal().trim || {}
    return `<div class="sec">${t('trims')}</div>
      <span class="label">${t('skirting')}</span>${palCards('trim', 's', trimChoices(), tr.s || 'none', (id) => t(`skirt_${id}`), (id) => `skirt_${id}`)}
      ${F().crown ? palToggle('trim', 'cr', !!tr.cr, t('crown'), t('crown_help')) : ''}
      ${tr.s === 'paint' || tr.cr ? `<span class="label">${t('trim_colour')}</span>${colourGrid('pal:trim', tr.c || 0, true)}` : ''}`
  }
  const trimField = (key, trim) => {
    if (!hasTrims()) return ''
    const tr = trim || {}
    return `<span class="label">${t('skirting')}</span>${fieldCards(`${key}.s`, trimChoices(), tr.s || 'none', (id) => t(`skirt_${id}`), (id) => `skirt_${id}`)}
      ${F().crown ? toggle(`${key}.cr`, !!tr.cr, t('crown'), t('crown_help')) : ''}
      ${tr.s === 'paint' || tr.cr ? `<span class="label">${t('trim_colour')}</span>${colourGrid(`${key}.c`, tr.c || 0, true)}` : ''}`
  }
  const COVER_HANGING = { curtains: true, blinds: true }
  const coverChoices = () => ['none'].concat(F().covers || [])
  const coverCards = (cards, value) => `<div class="sc-covers">${cards(coverChoices(), value || 'none', (id) => t(`cover_${id}`), (id) => `cover_${id}`)}</div>`
  const coverPalette = (shape, p) => {
    if (shape.kind !== 'window' || !(F().covers || []).length) return ''
    const cv = p.cv || 'none'
    return `<div class="sec">${t('cover')}</div>
      ${coverCards((list, value, label, thumb) => palCards('opening', 'cv', list, value, label, thumb), cv)}
      ${COVER_HANGING[cv] ? `<span class="label">${t('cover_colour')}</span>${colourGrid('pal:opening', p.c || 0, true)}${palToggle('opening', 'cf', !!p.cf, t('cover_flip'), t('cover_flip_help'))}` : ''}
      ${cv === 'frosted' ? `<p class="sc-help">${t('cover_frosted_help')}</p>` : ''}`
  }
  const coverField = (shape, opening) => {
    if (shape.kind !== 'window' || !(F().covers || []).length) return ''
    const cv = opening.cv || 'none'
    return `<div class="sec">${t('cover')}</div>
      ${coverCards((list, value, label, thumb) => fieldCards('o.cv', list, value, label, thumb), cv)}
      ${COVER_HANGING[cv] ? `<span class="label">${t('cover_colour')}</span>${colourGrid('o.cc', opening.cc || 0, true)}
        <span class="label">${t('cover_side')}<small>${t('cover_side_help')}</small></span>
        <div class="sc-cover-side">${fieldChips('o.cs', ['a', 'b'], opening.cs || 'a', (id) => t(`side_${id}`))}<button class="btn btn-ghost btn-sm cut" data-flag="o.cs">${icon('swap')}${t('cover_flip_btn')}</button></div>` : ''}
      ${cv === 'frosted' ? `<p class="sc-help">${t('cover_frosted_help')}</p>` : ''}`
  }

  const wallTypes = (value, kind) => `<div class="sc-types">${WALL_TYPES.filter(([id]) => id === 'wall' || id === 'half' || (id === 'glasswall' ? F().glasswall : (G.catalog.kit.rails || []).includes(id))).map(([id, thumb]) => {
    const src = G.thumb(thumb) || thumbOf(thumb)
    return `<button class="sc-type cut${value === id ? ' is-on' : ''}" data-${kind}="${id}">${src ? `<img class="thumb" src="${G.esc(src)}" alt="" onerror="this.remove()">` : `<span class="thumb is-icon">${icon(id === 'glasswall' ? 'window' : 'wall')}</span>`}<b>${t(`walltype_${id}`)}</b></button>`
  }).join('')}</div>`

  const selectionPanel = (sel) => {
    const item = sel.item
    const c = sel.c
    const head = `<div class="sc-insp-head"><span class="vic hex">${icon({ walls: 'wall', floors: 'floor', ceilings: 'ceiling', stairs: 'stairs', props: 'sofa', lights: 'bulb', points: 'pin', columns: 'column', arcs: 'arc', kitchens: 'kitchen', roofs: 'roof', pools: 'pool' }[c] || 'cursor')}</span><span><small>${t('selected')}</small><b>${G.esc(c === 'points' ? t(`points.${sel.id}`) : c === 'props' ? item.m : kindTitle(c))}</b></span><button class="ibtn cut" data-act="deselect">${icon('x')}</button></div>`
    let body = ''
    if (c === 'walls') {
      const opening = sel.opening
      if (opening) {
        const shapes = (G.catalog.kit.shapes || [])
        const shape = shapes.find((s) => s.id === opening.s) || {}
        const lift = String(opening.s).startsWith('elevator')
        body += `<div class="sec">${t('opening')}</div>
          <span class="label">${t('opening_shape')}</span>${G.select('data-field="o.s"', opening.s, shapes.map((s) => ({ value: s.id, label: t(`shape_${s.id}`), sub: `${G.num(s.w)} × ${G.num(s.h)} m`, pic: picImg(s.thumb), icon: shapeIcon(s.kind) })), { cls: 'dd-pics' })}
          <span class="label">${t('opening_at')}</span>${numberField('o.at', opening.at, 'm', 0.5)}
          ${shape.kind === 'garage' && F().roller ? toggle('o.r', !!opening.r, t('roller_door'), t('roller_door_help')) : ''}
          ${lift ? toggle('o.flip', !!opening.flip, t('elevator_side'), t('elevator_side_help')) : ''}
          ${shape.kind === 'door' && !lift ? `<span class="label">${t('door_model')}</span>${G.select('data-field="o.d"', opening.d || '', [{ value: '', label: t('no_door'), icon: 'x' }].concat((G.catalog.furniture.doors || []).map((d) => ({ value: d[0], label: d[1], sub: d[0], pic: doorPic(d[0]) }))), { cls: 'dd-pics' })}
          ${toggle('o.flip', opening.flip, t('door_flip'), t('door_flip_help'))}` : ''}
          ${shape.kind !== 'window' ? toggle('o.f', opening.f !== false, t('opening_frame'), t('opening_frame_help')) : ''}
          ${coverField(shape, opening)}
          <div class="actions"><button class="btn btn-ghost cut" data-act="wallBack">${icon('back')}${t('whole_wall')}</button><button class="btn btn-danger cut" data-act="delete">${icon('trash')}${t('remove')}</button></div>`
        return head + body
      }
      body += `<div class="sec">${t('wall')}</div>
        <span class="label">${t('length')}</span>${numberField('length', sel.length, 'm', 0.5)}
        <span class="label">${t('wall_type')}</span>${wallTypes(wallTypeOf(item), 'fieldtype')}
        ${item.gw || item.rail ? '' : `<div class="sec">${t('side_a')}</div>${matSelect('wall', 'sa.m', item.sa.m)}${G.material('wall', item.sa.m) && G.material('wall', item.sa.m).tint ? colourGrid('sa.c', item.sa.c, true) : ''}${trimField('ta', item.ta)}
        <div class="sec">${t('side_b')}</div>${matSelect('wall', 'sb.m', item.sb.m)}${G.material('wall', item.sb.m) && G.material('wall', item.sb.m).tint ? colourGrid('sb.c', item.sb.c, true) : ''}${trimField('tb', item.tb)}`}
        <div class="actions"><button class="btn btn-ghost cut" data-flag="swap">${icon('swap')}${t('swap_sides')}</button></div>
        ${(item.o || []).length ? `<div class="sec">${t('openings')}</div><div class="picklist">${item.o.map((o, i) => `<button class="pick cut" data-sub="${i + 1}">${icon(o.s.startsWith('window') ? 'window' : o.s.startsWith('arch') ? 'arch' : o.s.startsWith('garage') ? 'garage' : 'door')}${t(`shape_${o.s}`)}<small>${G.num(o.at)} m${o.cv ? ` · ${t(`cover_${o.cv}`)}` : ''}</small></button>`).join('')}</div>` : ''}`
    } else if (c === 'floors' || c === 'ceilings') {
      const kind = c === 'floors' ? 'floor' : 'ceiling'
      body += `<div class="sec">${t('material')}</div>${matSelect(kind, 'm', item.m)}${G.material(kind, item.m) && G.material(kind, item.m).tint ? colourGrid('c', item.c, true) : ''}
        <div class="sec">${t('area')} · ${G.num(sel.area)} m²</div>
        <div class="grid2">${['x', 'y', 'w', 'h'].map((k, i) => `<div><span class="label">${t(`rect_${k}`)}</span>${numberField(k, item.r[i], 'm', 0.5)}</div>`).join('')}</div>`
    } else if (c === 'stairs') {
      const types = F().stairs || []
      body += `${types.length > 1 ? `<span class="label">${t('stair_type')}</span>${G.select('data-field="t"', item.t, types.map((s) => ({ value: s.id, label: t(`stairtype_${s.id}`), pic: picImg(s.thumb), icon: 'stairs' })), { cls: 'dd-pics' })}` : ''}
        <div class="sec">${t('material')}</div>${matSelect('floor', 'm', item.m)}${colourGrid('c', item.c || 0, true)}
        <div class="grid2"><div><span class="label">X</span>${numberField('x', item.p[0], 'm', 0.5)}</div><div><span class="label">Y</span>${numberField('y', item.p[1], 'm', 0.5)}</div></div>
        <div class="actions"><button class="btn btn-ghost cut" data-act="rotate">${icon('rotate')}${t('rotate')}</button></div>`
    } else if (c === 'columns') {
      const cols = F().columns || {}
      body += `<span class="label">${t('column_shape')}</span>${fieldCards('s', cols.shapes || [], item.s, (id) => t(`column_${id}`), (id) => `column_${id}`)}
        <span class="label">${t('material')}</span>${fieldCards('m', cols.mats || [], item.m, (id) => t(`colmat_${id}`), (id) => `colmat_${id}`)}
        ${colourGrid('c', item.c || 0, true)}
        <div class="grid2"><div><span class="label">X</span>${numberField('x', item.p[0], 'm', 0.25)}</div><div><span class="label">Y</span>${numberField('y', item.p[1], 'm', 0.25)}</div></div>`
    } else if (c === 'arcs') {
      body += `<span class="label">${t('arc_radius')}</span>${fieldChips('r', F().arcs || [], item.r, (id) => `${id} m`)}
        <span class="label">${t('arc_sweep')}</span>${fieldChips('n', SWEEPS, item.n, sweepLabel)}
        <div class="sec">${t('arc_inside')}</div>${matSelect('wall', 'si.m', item.si.m)}${colourGrid('si.c', item.si.c || 0, true)}
        <div class="sec">${t('arc_outside')}</div>${matSelect('wall', 'so.m', item.so.m)}${colourGrid('so.c', item.so.c || 0, true)}
        ${toggle('f', !!item.f, t('arc_floor'), t('arc_floor_help'))}${item.f ? matSelect('floor', 'f.m', item.f.m) : ''}
        ${toggle('cl', !!item.cl, t('arc_ceiling'), t('arc_ceiling_help'))}${item.cl ? matSelect('ceiling', 'cl.m', item.cl.m) : ''}
        <div class="actions"><button class="btn btn-ghost cut" data-act="rotate">${icon('rotate')}${t('rotate')}</button></div>`
    } else if (c === 'kitchens') {
      const offsets = []
      for (let o = 0; o <= (item.len || 0) - 1; o += 0.5) offsets.push(o)
      const spot = (field, value) => G.select(`data-field="${field}"`, offsets.includes(Number(value)) ? Number(value) : -1, [{ value: -1, label: t('kitchen_none'), icon: 'x' }].concat(offsets.map((o) => ({ value: o, label: `${G.num(o)} m` }))))
      body += `<span class="label">${t('kitchen_top')}</span>${fieldCards('top', F().kitchen || [], item.top, (id) => t(`top_${id}`), (id) => `top_${id}`)}
        <span class="label">${t('kitchen_fronts')}</span>${colourGrid('c', item.c || 0, true)}
        <div class="grid2"><div><span class="label">${t('kitchen_sink')}</span>${spot('sink', item.sink)}</div><div><span class="label">${t('kitchen_hob')}</span>${spot('hob', item.hob)}</div></div>
        ${F().cabinets ? toggle('up', item.up !== false, t('kitchen_upper'), t('kitchen_upper_help')) : ''}
        ${toggle('ca', !!item.ca, t('kitchen_corner_a'), '')}${toggle('cb', !!item.cb, t('kitchen_corner_b'), '')}
        <div class="grid2"><div><span class="label">${t('kitchen_at')}</span>${numberField('at', item.at, 'm', 0.5)}</div><div><span class="label">${t('length')}</span>${numberField('len', item.len, 'm', 0.5)}</div></div>
        <div class="actions"><button class="btn btn-ghost cut" data-flag="side">${icon('swap')}${t('kitchen_side')}</button></div>`
    } else if (c === 'roofs') {
      body += `<span class="label">${t('roof_material')}</span>${fieldCards('m', F().roofs || [], item.m, (id) => t(`roofmat_${id}`), (id) => `roof_${id}`)}
        <span class="label">${t('roof_attic')}</span>${colourGrid('c', item.c || 0, true)}
        ${toggle('v', item.v !== false, t('roof_vault'), t('roof_vault_help'))}${toggle('g', item.g !== false, t('roof_gables'), t('roof_gables_help'))}
        <div class="grid2">${['x', 'y', 'w', 'h'].map((k, i) => `<div><span class="label">${t(`rect_${k}`)}</span>${numberField(k, item.r[i], 'm', 1)}</div>`).join('')}</div>
        <div class="actions"><button class="btn btn-ghost cut" data-flag="ax">${icon('rotate')}${t('roof_turn')}</button></div>`
    } else if (c === 'pools') {
      body += `<p class="sc-help">${t('pool_note')}</p><div class="grid2">${['x', 'y', 'w', 'h'].map((k, i) => `<div><span class="label">${t(`rect_${k}`)}</span>${numberField(k, item.r[i], 'm', 1)}</div>`).join('')}</div>`
    } else if (c === 'props') {
      body += `<div class="sec">${t('position')}</div>
        <div class="grid3">${['x', 'y', 'z'].map((k, i) => `<div><span class="label">${k.toUpperCase()}</span>${numberField(k, item.p[i], 'm', 0.05)}</div>`).join('')}</div>
        <div class="sec">${t('rotation')}</div>
        <div class="grid3">${['rx', 'ry', 'rz'].map((k, i) => `<div><span class="label">${k.toUpperCase()}</span>${numberField(k, item.r[i], '°', 15)}</div>`).join('')}</div>
        ${toggle('nc', !!item.nc, t('no_collision'), t('no_collision_help'))}
        <div class="actions"><button class="btn btn-ghost cut" data-flag="ground">${icon('download')}${t('to_floor')}</button><button class="btn btn-ghost cut" data-act="rotate">${icon('rotate')}</button><button class="btn btn-ghost cut" data-act="duplicate">${icon('copy')}</button></div>`
    } else if (c === 'lights') {
      body += `<div class="sec">${t('light_colour')}</div>
        <div class="sc-presets">${LIGHT_PRESETS.map((p) => `<button class="sc-swatch${String(p) === String(item.col) ? ' is-on' : ''}" style="background:rgb(${p.join(',')})" data-lightcol="${p.join(',')}"></button>`).join('')}</div>
        <div class="grid3">${['r', 'g', 'b'].map((k, i) => `<div><span class="label">${k.toUpperCase()}</span>${numberField(k, item.col[i], '', 1)}</div>`).join('')}</div>
        <div class="grid2"><div><span class="label">${t('light_range')}</span>${numberField('rng', item.rng, 'm', 0.5)}</div><div><span class="label">${t('light_intensity')}</span>${numberField('int', item.int, '', 0.1)}</div></div>
        ${toggle('sh', item.sh !== false, t('light_shadows'), t('light_shadows_help'))}
        <div class="grid3">${['x', 'y', 'z'].map((k, i) => `<div><span class="label">${k.toUpperCase()}</span>${numberField(k, item.p[i], 'm', 0.05)}</div>`).join('')}</div>
        <div class="actions"><button class="btn btn-ghost cut" data-act="duplicate">${icon('copy')}${t('duplicate')}</button></div>`
    } else if (c === 'points') {
      body += `<div class="grid2">${['x', 'y', 'z', 'h'].map((k, i) => `<div><span class="label">${k === 'h' ? t('heading') : k.toUpperCase()}</span>${numberField(k, item[i], k === 'h' ? '°' : 'm', k === 'h' ? 15 : 0.05)}</div>`).join('')}</div>
        <div class="actions"><button class="btn btn-ghost cut" data-act="rotate">${icon('rotate')}${t('rotate')}</button></div>`
    }
    if (!(c === 'points' && sel.id === 'entry')) body += `<div class="actions"><button class="btn btn-danger cut btn-wide" data-act="delete">${icon('trash')}${t('delete')}</button></div>`
    return head + body
  }

  const toolPanel = () => {
    const s = st()
    const p = pal()
    const title = `<div class="sc-insp-head"><span class="vic hex">${icon((TOOLS.find((x) => x[0] === s.tool) || TOOLS[0])[1])}</span><span><small>${t('tool')}</small><b>${t(`tool_${s.tool}`)}</b></span></div><p class="sc-help">${t(`tool_${s.tool}_help`)}</p>`
    let body = ''
    if (s.tool === 'select') {
      const set = s.settings || {}
      body += `<div class="sec">${t('shell_settings')}</div>
        <span class="label">${t('shell_name')}</span><label class="field cut"><input data-label value="${G.esc(s.shell ? s.shell.label : '')}"></label>
        ${toggle('noWeather', set.noWeather !== false, t('no_weather'), t('no_weather_help'), 'set')}
        <div class="grid2"><div><span class="label">${t('inside_hour')}<small>${t('inside_hour_hint')}</small></span><label class="field cut sc-num"><input data-setting="hour" value="${G.esc(set.hour === undefined ? -1 : set.hour)}"></label></div>
        <div><span class="label">${t('timecycle')}<small>${t('timecycle_hint')}</small></span><label class="field cut"><input data-setting="timecycle" value="${G.esc(set.timecycle || '')}"></label></div></div>
        <div class="sec">${t('stats')}</div>
        <div class="sc-statgrid">${[['walls', 'wall'], ['floors', 'floor'], ['props', 'sofa'], ['lights', 'bulb'], ['stairs', 'stairs'], ['area', 'room']].map(([k, ic]) => `<div class="stat cut"><span>${icon(ic)}${t(`stat_${k}`)}</span><b>${(s.stats || {})[k] || 0}${k === 'area' ? '<small>m²</small>' : ''}</b></div>`).join('')}</div>
        <div class="sec">${t('points_title')}</div>
        <div class="picklist">${POINTS.map((n) => `<button class="pick cut" data-pointsel="${n}" ${(s.points || {})[n] ? '' : 'disabled'}>${icon('pin')}${t(`points.${n}`)}<small>${(s.points || {})[n] ? t('set') : t('not_set')}</small></button>`).join('')}</div>`
    } else if (s.tool === 'room') {
      body += `${toggle('floor', p.room && p.room.floor, t('room_floor'), t('room_floor_help'), 'room')}${toggle('ceiling', p.room && p.room.ceiling, t('room_ceiling'), t('room_ceiling_help'), 'room')}
        <div class="sc-current">${G.matThumb('wall', p.wall && p.wall.m, p.wall && p.wall.c)}<span><small>${t('inside_walls')}</small><b>${G.esc((G.material('wall', p.wall && p.wall.m) || {}).label || '')}</b></span></div>
        <div class="sc-current">${G.matThumb('floor', p.floor && p.floor.m, 0)}<span><small>${t('floor')}</small><b>${G.esc((G.material('floor', p.floor && p.floor.m) || {}).label || '')}</b></span></div>
        <div class="sc-current">${G.matThumb('ceiling', p.ceiling && p.ceiling.m, p.ceiling && p.ceiling.c)}<span><small>${t('ceiling')}</small><b>${G.esc((G.material('ceiling', p.ceiling && p.ceiling.m) || {}).label || '')}</b></span></div>
        ${trimPalette()}`
    } else if (s.tool === 'wall') {
      const type = wallTypeOf(p)
      body += `<span class="label">${t('wall_type')}</span>${wallTypes(type, 'paltype')}
        <div class="sc-current">${G.matThumb('wall', p.wall && p.wall.m, p.wall && p.wall.c)}<span><small>${t('both_sides')}</small><b>${G.esc((G.material('wall', p.wall && p.wall.m) || {}).label || '')}</b></span></div>
        ${type === 'wall' || type === 'half' ? trimPalette() : ''}`
    } else if (s.tool === 'floor') {
      body += `<div class="seg seg-fill cut"><button class="cut${p.surface !== 'ceiling' ? ' is-on' : ''}" data-surface="floor">${icon('floor')}${t('floor')}</button><button class="cut${p.surface === 'ceiling' ? ' is-on' : ''}" data-surface="ceiling">${icon('ceiling')}${t('ceiling')}</button></div>
        ${toggle('erase', p.erase, t('erase_mode'), t('erase_mode_help'), 'palflag')}`
    } else if (s.tool === 'stairs') {
      const types = F().stairs || []
      const current = (p.stair && p.stair.t) || 'straight_100'
      const stairThumb = G.thumb('stair_straight_100')
      body += `${types.length > 1 ? `<span class="label">${t('stair_type')}</span><div class="sc-types sc-stairtypes">${types.map((x) => `<button class="sc-type cut${current === x.id ? ' is-on' : ''}" data-pgroup="stair" data-pkey="t" data-pval="${x.id}">${x.thumb ? `<img class="thumb" src="${G.esc(x.thumb)}" alt="" onerror="this.remove()">` : `<span class="thumb is-icon">${icon('stairs')}</span>`}<b>${t(`stairtype_${x.id}`)}</b></button>`).join('')}</div>` : (stairThumb ? `<img class="sc-hero-thumb" src="${G.esc(stairThumb)}" alt="" onerror="this.remove()">` : '')}<div class="sc-current">${G.matThumb('floor', p.floor && p.floor.m, p.floor && p.floor.c)}<span><small>${t('rotation')}</small><b>${(p.stair && p.stair.h) || 0}°</b></span><button class="btn btn-ghost btn-sm cut" data-act="stairRotate" style="margin-left:auto">${icon('rotate')}R</button></div>
        <div class="notice is-info cut">${icon('info')}<span>${t('stairs_note')}</span></div>`
    } else if (s.tool === 'light') {
      const l = p.light || {}
      body += `<div class="sec">${t('light_colour')}</div>
        <div class="sc-presets">${LIGHT_PRESETS.map((c) => `<button class="sc-swatch${String(c) === String(l.col) ? ' is-on' : ''}" style="background:rgb(${c.join(',')})" data-pallight="${c.join(',')}"></button>`).join('')}</div>
        <div class="grid2"><div><span class="label">${t('light_range')}</span><label class="field cut sc-num"><input data-pallnum="rng" value="${G.esc(l.rng)}"><span class="unit">m</span></label></div><div><span class="label">${t('light_intensity')}</span><label class="field cut sc-num"><input data-pallnum="int" value="${G.esc(l.int)}"></label></div></div>`
    } else if (s.tool === 'point') {
      body += `<div class="picklist">${POINTS.map((n) => `<button class="pick cut${p.point === n ? ' is-sel' : ''}" data-paltpoint="${n}">${icon('pin')}${t(`points.${n}`)}<small>${(s.points || {})[n] ? t('set') : t('not_set')}</small></button>`).join('')}</div>
        <p class="sc-help">${t('points_help')}</p>`
    } else if (s.tool === 'furniture') {
      body += s.placing ? `<div class="sc-current"><span class="vic hex">${icon('sofa')}</span><span><small>${t('placing')}</small><b>${G.esc(s.placing)}</b></span></div><p class="sc-help">${t('placing_help')}</p>` : `<p class="sc-help">${t('furniture_pick')}</p>`
    } else if (s.tool === 'opening') {
      const shape = (G.catalog.kit.shapes || []).find((x) => x.id === (p.opening && p.opening.s)) || {}
      const lift = String(shape.id || '').startsWith('elevator')
      body += `<div class="sc-current"><span class="vic hex">${icon(lift ? 'elevator' : 'door')}</span><span><small>${t('opening_shape')}</small><b>${t(`shape_${shape.id}`)}</b></span><span class="tag cut">${G.num(shape.w)} × ${G.num(shape.h)} m</span></div>
        ${shape.kind === 'garage' && F().roller ? palToggle('opening', 'r', !p.opening || p.opening.r !== false, t('roller_door'), t('roller_door_help')) : ''}
        ${lift ? `${palToggle('opening', 'flip', !!(p.opening && p.opening.flip), t('elevator_side'), t('elevator_side_help'))}<div class="notice is-info cut">${icon('info')}<span>${t('elevator_note')}</span></div>` : ''}
        ${coverPalette(shape, p.opening || {})}`
    } else if (s.tool === 'build') {
      const f = F()
      const modes = [['column', 'column', ((f.columns || {}).shapes || []).length], ['arc', 'arc', (f.arcs || []).length], ['kitchen', 'kitchen', (f.kitchen || []).length], ['roof', 'roof', (f.roofs || []).length], ['pool', 'pool', f.pool]].filter((m) => m[2])
      const mode = modes.find((m) => m[0] === p.build) ? p.build : (modes[0] || [])[0]
      if (!modes.length) {
        body += `<div class="notice is-info cut">${icon('info')}<span>${t('build_missing')}</span></div>`
      } else {
        body += `<div class="sc-modes">${modes.map(([id, ic]) => `<button class="sc-mode cut${mode === id ? ' is-on' : ''}" data-build="${id}">${thumbOf(id) ? `<img src="${G.esc(thumbOf(id))}" alt="" onerror="this.remove()">` : icon(ic)}<b>${t(`build_${id}`)}</b></button>`).join('')}</div><p class="sc-help">${t(`build_${mode}_help`)}</p>`
        if (mode === 'column') {
          const c = p.column || {}
          body += `<span class="label">${t('column_shape')}</span>${palCards('column', 's', f.columns.shapes, c.s || 'round', (id) => t(`column_${id}`), (id) => `column_${id}`)}
            <span class="label">${t('material')}</span>${palCards('column', 'm', f.columns.mats || [], c.m || 'plaster', (id) => t(`colmat_${id}`), (id) => `colmat_${id}`)}
            ${colourGrid('pal:column', c.c || 0, true)}`
        } else if (mode === 'arc') {
          const a = p.arc || {}
          body += `<span class="label">${t('arc_radius')}</span>${palChips('arc', 'r', f.arcs, a.r || 3, (id) => `${id} m`)}
            <span class="label">${t('arc_sweep')}</span>${palChips('arc', 'n', SWEEPS, a.n || 16, sweepLabel)}
            ${palToggle('arc', 'floor', a.floor !== false, t('arc_floor'), t('arc_floor_help'))}${palToggle('arc', 'ceiling', a.ceiling !== false, t('arc_ceiling'), t('arc_ceiling_help'))}
            <div class="notice is-info cut">${icon('rotate')}<span>${t('arc_rotate_hint')}</span></div>`
        } else if (mode === 'kitchen') {
          const k = p.kitchen || {}
          body += `<span class="label">${t('kitchen_top')}</span>${palCards('kitchen', 'top', f.kitchen, k.top || 'marble', (id) => t(`top_${id}`), (id) => `top_${id}`)}
            <span class="label">${t('kitchen_fronts')}</span>${colourGrid('pal:kitchen', k.c || 0, true)}
            ${f.cabinets ? palToggle('kitchen', 'up', k.up !== false, t('kitchen_upper'), t('kitchen_upper_help')) : ''}`
        } else if (mode === 'roof') {
          const r = p.roof || {}
          body += `<span class="label">${t('roof_material')}</span>${palCards('roof', 'm', f.roofs, r.m || 'tiles_red', (id) => t(`roofmat_${id}`), (id) => `roof_${id}`)}
            <span class="label">${t('roof_axis')}</span>${palChips('roof', 'ax', ['x', 'y'], r.ax || 'x', (id) => t(`roof_axis_${id}`))}
            ${palToggle('roof', 'v', r.v !== false, t('roof_vault'), t('roof_vault_help'))}${palToggle('roof', 'g', r.g !== false, t('roof_gables'), t('roof_gables_help'))}
            <span class="label">${t('roof_attic')}</span>${colourGrid('pal:roof', r.c || 0, true)}
            <div class="notice is-info cut">${icon('info')}<span>${t('roof_note')}</span></div>`
        } else if (mode === 'pool') {
          body += `<div class="notice is-info cut">${icon('info')}<span>${t('pool_note')}</span></div>`
        }
      }
    } else if (s.tool === 'paint') {
      body += `<div class="sc-current">${G.matThumb('wall', p.wall && p.wall.m, p.wall && p.wall.c)}<span><small>${t('walls')}</small><b>${G.esc((G.material('wall', p.wall && p.wall.m) || {}).label || '')}</b></span></div>
        <div class="sc-current">${G.matThumb('floor', p.floor && p.floor.m, 0)}<span><small>${t('floor')}</small><b>${G.esc((G.material('floor', p.floor && p.floor.m) || {}).label || '')}</b></span></div>`
    }
    return title + body
  }

  const inspector = () => {
    const s = st()
    const inner = s.sel ? selectionPanel(s.sel) : toolPanel()
    return `<div class="frame sc-inspbox"><div class="panel"><div class="sc-insp-scroll">${inner}</div></div></div>`
  }

  const DOCK_TABS = { room: ['wall', 'floor', 'ceiling'], wall: ['wall'], paint: ['wall', 'floor', 'ceiling'], floor: null, stairs: ['floor'] }

  const materialsDock = (tabs) => {
    const p = pal()
    let tab = S.dockTab && tabs.includes(S.dockTab) ? S.dockTab : tabs[0]
    if (st().tool === 'floor') tab = p.surface === 'ceiling' ? 'ceiling' : 'floor'
    S.dockTab = tab
    const current = p[tab] || {}
    const list = (G.catalog.kit.materials || {})[tab] || []
    const mat = G.material(tab, current.m)
    return `
      <div class="sc-dock-head">${tabs.length > 1 ? `<div class="seg cut">${tabs.map((k) => `<button class="cut${tab === k ? ' is-on' : ''}" data-dock="${k}">${icon(k === 'wall' ? 'wall' : k === 'floor' ? 'floor' : 'ceiling')}${t(`${k}s_tab`)}</button>`).join('')}</div>` : `<span class="label" style="margin:0">${t(`${tab}s_tab`)}</span>`}
        <span class="sc-grow"></span><span class="sc-dock-hint">${t('alt_pick')}</span></div>
      <div class="sc-mats">${list.map((m) => `<button class="sc-matbtn cut${m.id === current.m ? ' is-on' : ''}" data-pal="${tab}" data-mat="${m.id}">${G.matThumb(tab, m.id, m.id === current.m ? current.c : 0)}<b>${G.esc(m.label)}</b></button>`).join('')}</div>
      ${mat && mat.tint ? colourGrid(`pal:${tab}`, current.c) : ''}`
  }

  const openingDock = () => {
    const p = pal().opening || {}
    const shapes = G.catalog.kit.shapes || []
    const shape = shapes.find((x) => x.id === p.s) || {}
    return `
      <div class="sc-dock-head"><span class="label" style="margin:0">${t('opening_shapes')}</span></div>
      <div class="sc-shapes">${shapes.map((x) => `<button class="sc-shape cut${x.id === p.s ? ' is-on' : ''}" data-shape="${x.id}">${x.thumb ? `<img class="thumb" src="${G.esc(x.thumb)}" alt="" onerror="this.remove()">` : icon(x.kind === 'window' ? 'window' : x.kind === 'arch' ? 'arch' : x.kind === 'garage' ? 'garage' : 'door')}<b>${t(`shape_${x.id}`)}</b><small>${G.num(x.w)} × ${G.num(x.h)} m</small></button>`).join('')}</div>
      ${shape.kind === 'door' && !String(shape.id || '').startsWith('elevator') ? `<div class="sc-dock-head"><span class="label" style="margin:0">${t('door_model')}</span></div><div class="chips sc-doors"><button class="chip cut${!p.d ? ' is-on' : ''}" data-door="">${t('no_door')}</button>${(G.catalog.furniture.doors || []).map((d) => `<button class="chip cut${d[0] === p.d ? ' is-on' : ''}" data-door="${d[0]}">${G.esc(d[1])}</button>`).join('')}</div>` : ''}`
  }

  const CATEGORY_ICONS = { lighting: 'bulb', decor: 'sparkles', seating: 'sofa', beds: 'bed', tables: 'square', storage: 'layers', kitchen: 'home', bathroom: 'eye', electronics: 'keyboard', office: 'briefcase', garage: 'wrench', gym: 'user', bar: 'store' }

  const furnitureDock = () => {
    const f = G.catalog.furniture || {}
    const query = S.search.trim().toLowerCase()
    const all = (f.items || []).filter((it) => (query ? (it[0].includes(query) || String(it[2]).toLowerCase().includes(query)) : it[1] === S.category))
    const items = all.slice(0, 180)
    const placing = st().placing
    const base = f.images || 'assets/props'
    return `
      <div class="sc-dock-head">
        <label class="search cut sc-fsearch">${icon('search')}<input data-fsearch value="${G.esc(S.search)}" placeholder="${t('search_furniture', { n: (f.items || []).length })}" autocomplete="off" spellcheck="false"></label>
        <div class="chips sc-cats">${(f.categories || []).map((c) => `<button class="chip cut${!query && S.category === c.id ? ' is-on' : ''}" data-cat="${c.id}">${icon(CATEGORY_ICONS[c.id] || 'square')}${G.esc(t(`cat_${c.id}`))}</button>`).join('')}</div>
      </div>
      <div class="sc-items sc-pics">${items.map((it) => `<button class="sc-pic cut${placing === it[0] ? ' is-on' : ''}" data-model="${it[0]}" title="${G.esc(it[2])} · ${it[0]}${it[3] ? ` · ${G.num(it[3], 1)} × ${G.num(it[4], 1)} × ${G.num(it[5], 1)} m` : ''}"><span class="pic">${icon(CATEGORY_ICONS[it[1]] || 'square')}<img loading="lazy" src="${G.esc(base)}/${it[0]}.webp" alt="" onerror="this.remove()"></span><b>${G.esc(it[2])}</b></button>`).join('') || `<div class="empty">${t('no_results')}</div>`}</div>
      <div class="sc-dock-foot">${t('results_n', { n: all.length, shown: items.length })}</div>`
  }

  const dock = () => {
    const s = st()
    if (s.sel) return ''
    let inner = ''
    if (s.tool === 'furniture') inner = furnitureDock()
    else if (s.tool === 'opening') inner = openingDock()
    else if (s.tool === 'build') inner = (pal().build || 'column') === 'arc' ? materialsDock(['wall', 'floor', 'ceiling']) : ''
    else if (s.tool === 'floor') inner = materialsDock([pal().surface === 'ceiling' ? 'ceiling' : 'floor'])
    else if (DOCK_TABS[s.tool]) inner = materialsDock(DOCK_TABS[s.tool])
    if (!inner) return ''
    return `<div class="frame sc-dockbox${s.tool === 'furniture' ? ' is-tall' : ''}"><div class="panel">${inner}</div></div>`
  }

  const status = () => {
    const s = st()
    const c = s.cursor
    return `<div class="sc-statusbar cut">
      <span class="sc-hint">${icon('info')}${G.esc(s.hover || t(`hint_${s.tool}`))}</span>
      ${c ? `<span class="sc-coord">X ${G.num(c[0], 1)} · Y ${G.num(c[1], 1)}</span>` : ''}
      <span class="sc-coord">${t('level_short', { n: (s.level || 0) + 1 })}</span>
      ${s.missing ? `<span class="tag tag-held cut">${icon('alert')}${t('kit_missing_n', { n: s.missing })}</span>` : ''}
    </div>`
  }

  const SIGS = {
    top: (s) => JSON.stringify([s.shell, s.levels, s.level, s.view, s.grid, s.snap, s.ceilings, s.undo, s.redo, s.members, s.saved && Math.floor((Date.now() / 1000 - s.saved) / 60)]),
    rail: (s) => s.tool,
    insp: (s) => JSON.stringify([s.tool, s.sel, s.palette, s.settings, s.stats, s.points, s.placing, s.shell && s.shell.label]),
    dock: (s) => JSON.stringify([s.tool, !!s.sel, s.palette, s.placing, S.dockTab, S.category, S.search]),
    status: (s) => JSON.stringify([s.hover, s.tool, s.cursor, s.level, s.missing]),
  }
  const RENDER = { top, rail, insp: inspector, dock, status }

  const paint = (force) => {
    const s = st()
    Object.keys(RENDER).forEach((part) => {
      const host = S.parts[part]
      if (!host) return
      const sig = SIGS[part](s)
      if (!force && S.sigs[part] === sig) return
      if (part === 'insp' && !force && host.contains(document.activeElement) && G.typing()) return
      if (part === 'dock' && !force && host.contains(document.activeElement) && G.typing() && document.activeElement.dataset.fsearch === undefined) return
      S.sigs[part] = sig
      const scroller = host.querySelector('.sc-insp-scroll, .sc-items')
      const top = scroller ? scroller.scrollTop : 0
      host.innerHTML = RENDER[part]()
      const next = host.querySelector('.sc-insp-scroll, .sc-items')
      if (next) next.scrollTop = top
    })
    S.node.classList.toggle('is-walking', !!s.walking)
  }

  const norm = (e) => ({ x: e.clientX / window.innerWidth, y: e.clientY / window.innerHeight })
  const mods = (e) => ({ shift: e.shiftKey, ctrl: e.ctrlKey, alt: e.altKey })

  const sendMove = () => {
    S.moveTimer = null
    if (!S.pendingMove) return
    const body = S.pendingMove
    S.pendingMove = null
    S.lastMove = Date.now()
    ed('pointer', body)
  }

  const flushLook = () => {
    S.lookTimer = null
    const { dx, dy } = S.lookAcc
    if (!dx && !dy) return
    S.lookAcc = { dx: 0, dy: 0 }
    ed(S.pan ? 'pan' : 'look', { dx, dy })
  }

  const bindViewport = (vp) => {
    vp.addEventListener('contextmenu', (e) => e.preventDefault())
    vp.addEventListener('pointerdown', (e) => {
      if (document.activeElement && document.activeElement !== document.body) document.activeElement.blur()
      vp.setPointerCapture(e.pointerId)
      const p = norm(e)
      if (e.button === 0) ed('pointer', Object.assign({ phase: 'down', button: 0 }, p, mods(e)))
      else if (e.button === 2) S.look = { x: e.clientX, y: e.clientY, moved: false }
      else if (e.button === 1) { S.pan = { x: e.clientX, y: e.clientY }; e.preventDefault() }
    })
    vp.addEventListener('pointermove', (e) => {
      if (S.look || S.pan) {
        const ref = S.look || S.pan
        const dx = e.clientX - ref.x
        const dy = e.clientY - ref.y
        ref.x = e.clientX
        ref.y = e.clientY
        if (S.look && Math.abs(dx) + Math.abs(dy) > 0) S.look.moved = true
        S.lookAcc.dx += dx
        S.lookAcc.dy += dy
        if (!S.lookTimer) S.lookTimer = setTimeout(flushLook, 16)
        return
      }
      S.pendingMove = Object.assign({ phase: 'move' }, norm(e), mods(e))
      if (!S.moveTimer) S.moveTimer = setTimeout(sendMove, Math.max(0, 33 - (Date.now() - S.lastMove)))
    })
    vp.addEventListener('pointerup', (e) => {
      if (e.button === 0) {
        if (S.moveTimer) { clearTimeout(S.moveTimer); sendMove() }
        ed('pointer', Object.assign({ phase: 'up', button: 0 }, norm(e), mods(e)))
      } else if (e.button === 2) {
        const clicked = S.look && !S.look.moved
        S.look = null
        flushLook()
        if (clicked) ed('context')
      } else if (e.button === 1) {
        S.pan = null
        flushLook()
      }
    })
    vp.addEventListener('wheel', (e) => { e.preventDefault(); ed('wheel', { delta: Math.sign(e.deltaY) }) }, { passive: false })
  }

  const setKey = (key, down) => {
    if (S.keys[key] === down) return
    S.keys[key] = down
    ed('keys', { keys: S.keys })
  }

  const releaseKeys = () => {
    if (!Object.values(S.keys).some(Boolean)) return
    S.keys = {}
    ed('keys', { keys: {} })
  }

  const keyHandler = (e) => {
    if (G.screen !== 'editor' || st().walking) return
    const key = e.key.toLowerCase()
    if (e.type === 'keyup') {
      if (key === 'shift') setKey('shift', false)
      else if (KEYS[key]) setKey(key, false)
      return
    }
    if (G.typing()) {
      if (e.key === 'Escape') document.activeElement.blur()
      return
    }
    if (G.layer.firstElementChild) return
    if (e.ctrlKey && key === 'z') { e.preventDefault(); return ed(e.shiftKey ? 'redo' : 'undo') }
    if (e.ctrlKey && key === 'y') { e.preventDefault(); return ed('redo') }
    if (e.ctrlKey && key === 's') { e.preventDefault(); return ed('save').then((r) => G.result(r, t('saved'))) }
    if (key === 'shift') return setKey('shift', true)
    if (!e.ctrlKey && KEYS[key]) return setKey(key, true)
    const tool = TOOLS.find((x) => x[2] === e.key)
    if (tool && !e.ctrlKey) return ed('tool', { tool: tool[0] })
    if (key === 't') return ed('view', { view: st().view === 'top' ? '3d' : 'top' })
    if (key === 'g' && !e.ctrlKey) return ed('toggle', { key: 'grid' })
    if (['delete', 'backspace', 'escape', 'r', 'f', 'arrowup', 'arrowdown', 'arrowleft', 'arrowright', 'pageup', 'pagedown', '[', ']'].includes(key) || (e.ctrlKey && key === 'd')) {
      e.preventDefault()
      ed('key', { key, shift: e.shiftKey, ctrl: e.ctrlKey, alt: e.altKey })
    }
  }

  const fieldValue = (el) => {
    const raw = el.value
    if (el.dataset.num !== undefined) return Number(raw)
    return raw
  }

  const bind = (node) => {
    bindViewport(node.querySelector('.sc-vp'))
    G.on(node, 'click', '[data-tool]', (b) => ed('tool', { tool: b.dataset.tool }))
    G.on(node, 'click', '[data-view]', (b) => ed('view', { view: b.dataset.view }))
    G.on(node, 'click', '[data-level]', (b) => ed('level', { level: Number(b.dataset.level) }))
    G.on(node, 'click', '[data-toggle]', (b) => ed('toggle', { key: b.dataset.toggle }))
    G.on(node, 'click', '[data-dock]', (b) => { S.dockTab = b.dataset.dock; paint() })
    G.on(node, 'click', '[data-cat]', (b) => { S.category = b.dataset.cat; S.search = ''; paint() })
    G.on(node, 'input', '[data-fsearch]', (input) => {
      S.search = input.value
      const host = S.parts.dock
      S.sigs.dock = null
      host.innerHTML = dock()
      const again = host.querySelector('[data-fsearch]')
      again.focus()
      again.setSelectionRange(again.value.length, again.value.length)
    })
    G.on(node, 'click', '[data-model]', (b) => ed('furniture', { model: b.dataset.model }).then((r) => { if (r && r.ok === false) G.result(r) }))
    G.on(node, 'click', '[data-shape]', (b) => ed('palette', { group: 'opening', value: { s: b.dataset.shape } }))
    G.on(node, 'click', '[data-door]', (b) => ed('palette', { group: 'opening', value: { d: b.dataset.door } }))
    G.on(node, 'click', '[data-mat]', (b) => ed('palette', { group: b.dataset.pal, value: { m: b.dataset.mat } }))
    G.on(node, 'click', '[data-pal][data-value]', (b) => ed('palette', { group: b.dataset.pal, value: { c: Number(b.dataset.value) } }))
    G.on(node, 'click', '[data-surface]', (b) => ed('palette', { group: 'surface', value: b.dataset.surface }))
    G.on(node, 'click', '[data-paltpoint]', (b) => ed('palette', { group: 'point', value: b.dataset.paltpoint }))
    G.on(node, 'click', '[data-pallight]', (b) => ed('palette', { group: 'light', value: { col: b.dataset.pallight.split(',').map(Number) } }))
    G.on(node, 'change', '[data-pallnum]', (input) => ed('palette', { group: 'light', value: { [input.dataset.pallnum]: Number(input.value) || 1 } }))
    G.on(node, 'click', '[data-paltype]', (b) => ed('palette', { group: 'walltype', value: b.dataset.paltype }))
    G.on(node, 'click', '[data-pgroup]', (b) => ed('palette', { group: b.dataset.pgroup, value: { [b.dataset.pkey]: parseVal(b.dataset.pval) } }))
    G.on(node, 'click', '[data-fchip]', (b) => ed('field', { field: b.dataset.fchip, value: parseVal(b.dataset.fval) }))
    G.on(node, 'click', '[data-ptg]', (b) => ed('palette', { group: b.dataset.ptg, value: { [b.dataset.ptk]: b.dataset.on !== '1' } }))
    G.on(node, 'click', '[data-build]', (b) => ed('palette', { group: 'build', value: b.dataset.build }))
    G.on(node, 'click', '[data-fieldtype]', (b) => ed('field', { field: 'type', value: b.dataset.fieldtype }))
    G.on(node, 'click', '[data-palflag-toggle]', (b) => ed('palette', { group: b.dataset.palflagToggle, value: b.dataset.on !== '1' }))
    G.on(node, 'click', '[data-room-toggle]', (b) => ed('palette', { group: 'room', value: { [b.dataset.roomToggle]: b.dataset.on !== '1' } }))
    G.on(node, 'click', '[data-field-toggle]', (b) => ed('field', { field: b.dataset.fieldToggle, value: b.dataset.on !== '1' }))
    G.on(node, 'click', '[data-set-toggle]', (b) => ed('settings', { value: { [b.dataset.setToggle]: b.dataset.on !== '1' } }))
    G.on(node, 'click', '[data-field][data-value]', (b) => ed('field', { field: b.dataset.field, value: Number(b.dataset.value) }))
    G.on(node, 'change', 'input[type="hidden"][data-field]', (el) => ed('field', { field: el.dataset.field, value: el.value }))
    G.on(node, 'change', '[data-num]', (el) => ed('field', { field: el.dataset.num, value: fieldValue(el) }))
    G.on(node, 'change', '[data-setting]', (el) => ed('settings', { value: { [el.dataset.setting]: el.dataset.setting === 'hour' ? Number(el.value) : el.value } }))
    G.on(node, 'change', '[data-label]', (el) => ed('label', { value: el.value }))
    G.on(node, 'click', '[data-lightcol]', (b) => ed('field', { field: 'col', value: b.dataset.lightcol.split(',').map(Number) }))
    G.on(node, 'click', '[data-flag]', (b) => ed('field', { field: b.dataset.flag, value: true }))
    G.on(node, 'click', '[data-sub]', (b) => { const s = st().sel; ed('select', { c: s.c, id: s.id, sub: Number(b.dataset.sub) }) })
    G.on(node, 'click', '[data-pointsel]', (b) => ed('select', { c: 'points', id: b.dataset.pointsel }))
    G.on(node, 'keydown', '[data-num]', (el, e) => {
      if (e.key !== 'ArrowUp' && e.key !== 'ArrowDown') return
      e.preventDefault()
      const step = Number(el.dataset.step) || 0.1
      el.value = String(Math.round(((Number(el.value) || 0) + (e.key === 'ArrowUp' ? step : -step)) * 1000) / 1000)
      el.dispatchEvent(new Event('change', { bubbles: true }))
    })
    G.on(node, 'keydown', 'input', (el, e) => { if (e.key === 'Enter') el.blur() })
    G.on(node, 'click', '[data-act]', async (b) => {
      const act = b.dataset.act
      if (act === 'close') return ed('close')
      if (act === 'deselect') return ed('key', { key: 'escape' })
      if (act === 'wallBack') { const s = st().sel; return ed('select', { c: s.c, id: s.id }) }
      if (act === 'stairRotate') return ed('key', { key: 'r' })
      if (act === 'rotate') return ed('rotate', { amount: 15 })
      if (act === 'rename') {
        const input = S.parts.insp.querySelector('[data-label]')
        if (input) { input.focus(); input.select() } else ed('tool', { tool: 'select' })
        return
      }
      if (act === 'walk') {
        const r = await ed('walk', { on: true })
        return r && r.ok === false && r.error ? G.result(r) : null
      }
      if (act === 'save') return G.result(await G.busy(b, ed('save')), t('saved'))
      if (act === 'publish') return G.result(await G.busy(b, ed('publish')), t('published'))
      const r = await ed(act)
      if (r && r.ok === false && r.error) G.result(r)
    })
  }

  const remember = () => {
    if (G.screen !== 'editor' || !S.node) return
    const insp = S.node.querySelector('.sc-insp-scroll')
    const items = S.node.querySelector('.sc-items')
    S.kept = { id: st().shell && st().shell.id, tool: st().tool, insp: insp ? insp.scrollTop : 0, items: items ? items.scrollTop : 0 }
  }

  const open = (data) => {
    G.screen = 'editor'
    G.shade(false)
    S.state = data
    S.sigs = {}
    S.keys = {}
    S.node = G.mount(`
      <div class="sc-ed">
        <div class="sc-vp"></div>
        <div class="sc-part sc-top" data-part="top"></div>
        <div class="sc-part sc-rail" data-part="rail"></div>
        <div class="sc-part sc-insp" data-part="insp"></div>
        <div class="sc-part sc-dock" data-part="dock"></div>
        <div class="sc-part sc-status" data-part="status"></div>
        <div class="sc-walkbar cut">${icon('walk')}<span>${t('walking')}</span><span class="kc cut">BACKSPACE</span></div>
      </div>`)
    S.node.querySelectorAll('[data-part]').forEach((el) => { S.parts[el.dataset.part] = el })
    G.keyHandler = keyHandler
    bind(S.node)
    paint(true)
    const kept = S.kept
    if (kept && data.shell && kept.id === data.shell.id && kept.tool === data.tool) {
      const insp = S.node.querySelector('.sc-insp-scroll')
      const items = S.node.querySelector('.sc-items')
      if (insp) insp.scrollTop = kept.insp
      if (items) items.scrollTop = kept.items
    }
  }

  const update = (data) => {
    if (G.screen !== 'editor') return
    S.state = data
    paint(false)
  }

  const walk = (on) => {
    if (G.screen !== 'editor') return
    S.state = Object.assign({}, S.state, { walking: on })
    if (on) releaseKeys()
    paint(false)
  }

  window.addEventListener('keyup', (e) => { if (G.screen === 'editor') keyHandler(e) })
  window.addEventListener('blur', releaseKeys)

  return { open, update, walk, releaseKeys, remember }
})()
