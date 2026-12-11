window.Manager = (() => {
  const t = (key, params) => G.t(key, params)
  const M = { data: null, view: 'shells', sel: null, search: '', snippet: 'teleporter', tsel: null, tdraft: null, versions: null, picView: 'photo' }
  const LAYOUT_ICONS = { blank: 'square', studio: 'bed', apartment: 'building', house: 'home', garage: 'garage', office: 'briefcase', shop: 'store' }
  const POINT_NAMES = ['entry', 'exit', 'stash', 'wardrobe', 'garage', 'logout']
  const call = (action, ...args) => G.nui('admin', { action, args, count: args.length })
  const shells = () => (M.data && M.data.shells) || []
  const teleporters = () => (M.data && M.data.teleporters) || []
  const shell = () => shells().find((s) => s.id === M.sel) || null
  const copy = (v) => JSON.parse(JSON.stringify(v === undefined ? null : v))
  const extras = []
  const register = (ext) => { extras.push(ext) }

  const fmtPoint = (p) => (p ? `${Number(p.x).toFixed(2)}, ${Number(p.y).toFixed(2)}, ${Number(p.z).toFixed(2)} · ${Math.round(Number(p.w) || 0)}°` : t('not_set'))

  const plan = (s, size = 260, level = 0) => {
    const p = s && s.plan
    if (!p || (!p.walls.length && !p.floors.length)) return `<div class="plan-empty">${icon('room')}<span>${t('plan_empty')}</span></div>`
    let minX = Infinity; let minY = Infinity; let maxX = -Infinity; let maxY = -Infinity
    const grow = (x, y) => { minX = Math.min(minX, x); minY = Math.min(minY, y); maxX = Math.max(maxX, x); maxY = Math.max(maxY, y) }
    p.walls.forEach((w) => { grow(w[0], w[1]); grow(w[2], w[3]) })
    p.floors.forEach((f) => { grow(f[0], f[1]); grow(f[0] + f[2], f[1] + f[3]) })
    if (!Number.isFinite(minX)) return `<div class="plan-empty">${icon('room')}<span>${t('plan_empty')}</span></div>`
    const pad = 1
    const w = Math.max(1, maxX - minX + pad * 2)
    const h = Math.max(1, maxY - minY + pad * 2)
    const sx = (x) => (x - minX + pad).toFixed(2)
    const sy = (y) => (maxY - y + pad).toFixed(2)
    const floors = p.floors.filter((f) => f[4] === level).map((f) => `<rect x="${sx(f[0])}" y="${sy(f[1] + f[3])}" width="${f[2]}" height="${f[3]}" fill="${G.swatch('floor', f[5], 0)}" fill-opacity="0.38"/>`).join('')
    const walls = p.walls.filter((wl) => wl[4] === level).map((wl) => `<line x1="${sx(wl[0])}" y1="${sy(wl[1])}" x2="${sx(wl[2])}" y2="${sy(wl[3])}" stroke="${wl[5] ? '#bdb6cf' : '#f1eff5'}" stroke-width="${wl[5] ? 0.12 : 0.22}" stroke-linecap="square"/>`).join('')
    return `<svg class="plan" viewBox="0 0 ${w.toFixed(2)} ${h.toFixed(2)}" preserveAspectRatio="xMidYMid meet" style="max-height:${size / 10}rem">${floors}${walls}</svg>`
  }

  const PIC_PART = 11000
  const PIC_LIMIT = 220000
  const pics = { cache: {}, loading: {}, queue: [], active: 0, watcher: null }
  const shots = () => (window.Templates && Templates.img && Templates.photo ? Templates : null)
  const linkOk = (url) => typeof url === 'string' && url.length <= 500 && /^https:\/\/[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+(:\d{1,5})?([/?#][^\s"'`<>\\]*)?$/.test(url)

  const picSrc = (s) => {
    const p = s && s.picture
    if (!p) return false
    if (p.kind === 'url') return p.url
    const hit = pics.cache[s.id]
    return hit && hit.v === String(p.v) ? hit.src : undefined
  }

  const slotInner = (s, kind) => {
    const src = picSrc(s)
    const fall = `<span class="sp-fall">${kind === 'hero' ? plan(s) : icon('building')}</span>`
    if (src) return `<img src="${G.esc(src)}" alt="" loading="lazy" decoding="async" onerror="this.parentNode.classList.add('is-broken')">${fall}`
    if (src === undefined) return `<span class="sp-wait">${icon('image')}${kind === 'hero' ? `<small>${t('pic_loading')}</small>` : ''}</span>`
    return fall.replace('sp-fall', 'sp-fall is-on')
  }

  const slot = (s, kind) => {
    const waiting = picSrc(s) === undefined
    return `<span class="${kind === 'hero' ? 'sp-shot' : 'sp-thumb cut'}" data-picslot="${s.id}" data-pickind="${kind}"${waiting ? ` data-picwant="${s.id}"` : ''}>${slotInner(s, kind)}</span>`
  }

  const paint = (id) => {
    const s = shells().find((x) => x.id === id)
    if (!s) return
    document.querySelectorAll(`[data-picslot="${id}"]`).forEach((node) => {
      node.classList.remove('is-broken')
      node.removeAttribute('data-picwant')
      node.innerHTML = slotInner(s, node.dataset.pickind)
    })
  }

  const pump = () => {
    while (pics.active < 2 && pics.queue.length) {
      const job = pics.queue.shift()
      pics.active += 1
      Promise.resolve(call('picture', job.id)).then((result) => {
        pics.cache[job.id] = { v: job.v, src: result && result.ok && result.image ? result.image : false }
      }).finally(() => {
        delete pics.loading[job.id]
        pics.active -= 1
        paint(job.id)
        pump()
      })
    }
  }

  const want = (id) => {
    const s = shells().find((x) => x.id === id)
    const p = s && s.picture
    if (!p || p.kind !== 'data') return
    const v = String(p.v)
    const hit = pics.cache[id]
    if ((hit && hit.v === v) || pics.loading[id] === v) return
    pics.loading[id] = v
    pics.queue.push({ id, v })
    pump()
  }

  const shellThumb = (s) => (s.picture ? slot(s, 'row') : `<span class="sp-thumb cut is-plan">${plan(s, 48)}</span>`)

  const shellOption = (s) => ({
    value: s.id,
    label: s.label,
    sub: `${s.name} · ${t('stat_area_short', { n: s.stats.area })}${s.live ? '' : ` · ${t('tag_draft')}`}`,
    pic: shellThumb(s),
  })

  G.ddHook((pop) => pop.querySelectorAll('[data-picwant]').forEach((el) => want(Number(el.dataset.picwant))))

  const watch = (node) => {
    if (pics.watcher) pics.watcher.disconnect()
    pics.watcher = null
    node.querySelectorAll('[data-picwant][data-pickind="hero"]').forEach((el) => want(Number(el.dataset.picwant)))
    const slots = node.querySelectorAll('[data-picwant][data-pickind="row"]')
    if (!slots.length) return
    if (!('IntersectionObserver' in window)) return slots.forEach((el) => want(Number(el.dataset.picwant)))
    pics.watcher = new IntersectionObserver((entries, observer) => {
      entries.forEach((entry) => {
        if (!entry.isIntersecting) return
        observer.unobserve(entry.target)
        want(Number(entry.target.dataset.picwant))
      })
    }, { rootMargin: '120px' })
    slots.forEach((el) => pics.watcher.observe(el))
  }

  const head = () => `
    <header class="head">
      <img class="brand" src="assets/solid-icon.png" alt="">
      <span class="head-copy">
        <span class="eyebrow">${t('brand')}</span>
        <span class="title">${t('manager_title')}</span>
        <span class="sub">${t('manager_sub', { shells: shells().length, teleporters: teleporters().length })}</span>
      </span>
      ${G.catalog.kit.stub ? `<span class="tag tag-warn cut">${icon('alert')}${t('kit_stub')}</span>` : ''}
      <button class="x cut" data-act="close">${icon('x')}</button>
    </header>`

  const rail = () => `
    <nav class="rail">
      ${[['shells', 'building'], ...extras.map((e) => [e.id, e.icon]), ['teleporters', 'portal'], ['guide', 'book']].map(([id, ic]) => `<button class="rail-item cut${M.view === id ? ' is-active' : ''}" data-view="${id}">${icon(ic)}<b>${t(`view_${id}`)}</b></button>`).join('')}
    </nav>`

  const tags = (s) => [
    s.live ? `<span class="tag tag-here cut">${t('tag_live')}</span>` : `<span class="tag tag-away cut">${t('tag_draft')}</span>`,
    s.changed ? `<span class="tag tag-held cut">${t('tag_changed')}</span>` : '',
    s.model ? `<span class="tag tag-shared cut">${icon('cube')}${t('tag_baked')}</span>` : '',
    s.editing ? `<span class="tag tag-out cut">${icon('users')}${s.editing}</span>` : '',
  ].join('')

  const shellList = () => {
    const query = M.search.trim().toLowerCase()
    const items = shells().filter((s) => !query || s.label.toLowerCase().includes(query) || s.name.includes(query))
    return `
      <div class="tools">
        <div class="inline"><label class="search cut" style="flex:1">${icon('search')}<input data-input="search" placeholder="${t('search_shells')}" value="${G.esc(M.search)}" autocomplete="off" spellcheck="false"></label>
        <button class="btn btn-primary cut" data-act="create">${icon('plus')}${t('new')}</button></div>
      </div>
      <div class="rows sp-rows" data-keep="shells-list">${items.map((s, i) => `
        <button class="row cut${M.sel === s.id ? ' is-sel' : ''}" data-sel="${s.id}" style="animation-delay:${Math.min(i, 10) * 30}ms">
          ${shellThumb(s)}
          <span class="vn"><b><span>${G.esc(s.label)}</span></b><small><span>${G.esc(s.name)}</span><i class="sep"></i><span>${t('stat_area_short', { n: s.stats.area })}</span></small></span>
          <span class="vr">${tags(s)}</span>
        </button>`).join('') || `<div class="empty">${icon('building')}<b>${t('no_shells')}</b><span>${t('no_shells_hint')}</span></div>`}</div>`
  }

  const SNIPPETS = ['teleporter', 'lua', 'qbinterior', 'pshousing', 'qbx', 'esx']

  const offsets = (s) => {
    const entry = (s.points && s.points.entry) || [0, 0, 0, 0]
    return { x: G.num(entry[0]), y: G.num(entry[1]), z: G.num(entry[2]), h: G.num(entry[3], 1) }
  }

  const snippet = (s) => {
    const o = offsets(s)
    const name = s.name
    const model = s.model
    const stash = s.points && s.points.stash
    if (M.snippet === 'teleporter') return null
    if (M.snippet === 'lua') {
      return `-- server side\nexports['solid-shellcreator']:EnterShell(source, '${name}', { instance = 'my_instance', exit = vector4(x, y, z, h) })\nexports['solid-shellcreator']:ExitShell(source)\n\n-- client side\nlocal handle = exports['solid-shellcreator']:SpawnShell('${name}', vector3(x, y, z))\nlocal entry = exports['solid-shellcreator']:GetShellPoint(handle, 'entry')\nexports['solid-shellcreator']:DespawnShell(handle)`
    }
    if (M.snippet === 'qbinterior') {
      return `-- qb-interior/client/main.lua, add at the bottom\nexports('CreateSolid_${name}', function(spawn)\n    local result = exports['solid-shellcreator']:CreateQBInterior('${name}', spawn)\n    return { result[1], result[2] }\nend)\n\n-- qb-houses/client/main.lua, in the tier list of the house\n-- data = exports['qb-interior']:CreateSolid_${name}(coords)`
    }
    if (!model) return { notice: t('snippet_needs_bake') }
    if (M.snippet === 'pshousing') {
      return `-- ps-housing/shared/config.lua > Config.Shells\n['${name}'] = {\n    label = '${s.label.replace(/'/g, "\\'")}',\n    hash = \`${model}\`,\n    doorOffset = { x = ${o.x}, y = ${o.y}, z = ${o.z}, h = ${o.h}, width = 2.0 },\n    stash = { maxweight = 1000000, slots = 50 },\n},`
    }
    if (M.snippet === 'qbx') {
      return `-- qbx_properties/config/shared.lua > interiors\n{\n    label = '${s.label.replace(/'/g, "\\'")}',\n    shell = \`${model}\`,\n    exit = vec4(${o.x}, ${o.y}, ${o.z}, ${o.h}),${stash ? `\n    stash = vec3(${G.num(stash[0])}, ${G.num(stash[1])}, ${G.num(stash[2])}),` : ''}\n},`
    }
    return `-- esx_property/config.lua > Config.Interiors.Shells (or IPL list)\n{\n    label = '${s.label.replace(/'/g, "\\'")}',\n    type = 'shell',\n    value = '${model}',\n    positions = { Wardrobe = vector3(0.0, 0.0, 0.0) },\n    entrance = vector3(${o.x}, ${o.y}, ${o.z}),\n},`
  }

  const hero = (s) => {
    const tag = `<span class="sc-plan-tag">${t('plan_ground')}</span>`
    if (!s.picture) return `<div class="sc-plan cut">${plan(s)}${tag}</div>`
    const photo = M.picView !== 'plan'
    const view = `<div class="seg sp-view cut"><button class="cut${photo ? ' is-on' : ''}" data-picview="photo">${icon('image')}${t('pic_view_photo')}</button><button class="cut${photo ? '' : ' is-on'}" data-picview="plan">${icon('map')}${t('pic_view_plan')}</button></div>`
    if (!photo) return `<div class="sc-plan sp-hero cut">${plan(s)}${tag}${view}</div>`
    return `<div class="sc-plan sp-hero is-photo cut">${slot(s, 'hero')}${view}</div>`
  }

  const pictureTools = (s) => {
    const p = s.picture
    return `
      <div class="sec">${t('sec_picture')}${p ? `<span class="tag cut sp-kind">${icon(p.kind === 'url' ? 'globe' : 'image')}${t(p.kind === 'url' ? 'pic_from_link' : 'pic_from_photo')}</span>` : ''}</div>
      <div class="sc-tools">
        ${shots() ? `<button class="btn btn-ghost cut" data-pact="photo">${icon('camera')}${t(p ? 'pic_retake' : 'pic_take')}</button>` : ''}
        ${shots() ? `<label class="btn btn-ghost cut sp-file">${icon('upload')}${t('pic_upload')}<input type="file" accept="image/jpeg,image/png,image/webp" data-picfile hidden></label>` : ''}
        <button class="btn btn-ghost cut" data-pact="link">${icon('globe')}${t('pic_link')}</button>
        ${p ? `<button class="btn btn-ghost cut" data-pact="remove">${icon('x')}${t('pic_remove')}</button>` : ''}
      </div>
      ${p && p.kind === 'url' ? `<div class="sp-link">${icon('globe')}<code>${G.esc(p.url)}</code></div>` : ''}
      <p class="sc-help">${t(p ? 'pic_help' : 'pic_help_none')}</p>`
  }

  const shellDetail = () => {
    const s = shell()
    if (!s) return `<div class="empty">${icon('building')}<b>${t('pick_shell')}</b></div>`
    const tps = teleporters().filter((tp) => tp.shell === s.id)
    const code = snippet(s)
    return `
      <div class="sc-detail">
        <div class="sc-hero${s.picture ? ' sp-has' : ''}">
          ${hero(s)}
          <div class="sc-hero-copy">
            <div class="d-head"><h2>${G.esc(s.label)}</h2><span class="tags">${tags(s)}</span></div>
            <div class="d-where">${icon('code')}<span>${G.esc(s.name)}</span><i class="sep"></i><span>${t('revision_n', { n: s.revision })}</span>${s.live ? `<i class="sep"></i><span>${t('published_n', { n: s.published })}</span>` : ''}</div>
            <div class="stats">
              <div class="stat cut"><span>${t('stat_levels')}</span><b>${s.stats.levels}</b></div>
              <div class="stat cut"><span>${t('stat_area')}</span><b>${s.stats.area}<small>m²</small></b></div>
              <div class="stat cut"><span>${t('stat_props')}</span><b>${s.stats.props}</b></div>
              <div class="stat cut"><span>${t('stat_walls')}</span><b>${s.stats.walls}</b></div>
            </div>
            <div class="actions">
              <button class="btn btn-primary btn-lg cut" data-act="edit">${icon('pencil')}${t('edit')}</button>
              <button class="btn btn-ghost btn-lg cut" data-act="visit">${icon('walk')}${t('visit')}</button>
              <button class="btn btn-ghost btn-lg cut" data-act="publish">${icon('upload')}${t('publish')}</button>
            </div>
            <div class="sc-meta">${t('edited_by', { name: G.esc(s.author || '-'), when: G.ago(s.updated) })}</div>
          </div>
        </div>

        ${pictureTools(s)}

        <div class="sec">${t('sec_manage')}</div>
        <div class="sc-tools">
          <button class="btn btn-ghost cut" data-act="rename">${icon('pencil')}${t('rename')}</button>
          <button class="btn btn-ghost cut" data-act="duplicate">${icon('copy')}${t('duplicate')}</button>
          <button class="btn btn-ghost cut" data-act="share">${icon('share')}${t('share_code')}</button>
          <button class="btn btn-ghost cut" data-act="versions">${icon('history')}${t('versions')}</button>
          <button class="btn btn-ghost cut" data-act="bake" ${M.data.bake ? '' : 'disabled'} title="${G.esc(M.data.bake ? t('bake_hint') : t('bake_missing'))}">${icon('cube')}${t('bake')}</button>
          ${extras.map((e) => (e.shellTool ? e.shellTool(s) : '')).join('')}
          <button class="btn btn-danger cut" data-act="delete">${icon('trash')}${t('delete')}</button>
        </div>

        <div class="sec">${t('sec_use')}</div>
        <div class="chips">${SNIPPETS.map((id) => `<button class="chip cut${M.snippet === id ? ' is-on' : ''}" data-snippet="${id}">${t(`snippet_${id}`)}</button>`).join('')}</div>
        ${M.snippet === 'teleporter' ? `
          <div class="notice is-info cut">${icon('portal')}<span>${t('snippet_teleporter_text')}</span></div>
          <div class="sc-tplist">${tps.map((tp) => `<div class="pos cut"><span class="vic hex">${icon('portal')}</span><span><b>${G.esc(tp.label)}</b><code>${fmtPoint(tp.data.entrance)}</code></span><span class="acts"><button class="ibtn cut" data-tpopen="${tp.id}" title="${t('edit')}">${icon('pencil')}</button></span></div>`).join('')}</div>
          <button class="btn btn-primary cut" data-act="tpHere">${icon('pin')}${t('teleporter_here')}</button>`
    : code && code.notice ? `<div class="notice is-warn cut">${icon('cube')}<span>${G.esc(code.notice)}</span></div>`
      : `<div class="code cut"><pre>${G.esc(code)}</pre><button class="btn btn-ghost btn-sm cut" data-act="copyCode">${icon('copy')}${t('copy')}</button></div>`}
      </div>`
  }

  const tpShell = (tp) => shells().find((s) => s.id === tp.shell) || null

  const tpList = () => `
    <div class="tools">
      <div class="inline"><span class="label" style="flex:1;margin:0">${t('teleporters_list')}</span>
      <button class="btn btn-primary cut" data-act="tpNew">${icon('plus')}${t('new')}</button></div>
    </div>
    <div class="rows sp-rows" data-keep="tp-list">${teleporters().map((tp, i) => `
      <button class="row cut${M.tsel === tp.id ? ' is-sel' : ''}${tp.enabled ? '' : ' is-dim'}" data-tsel="${tp.id}" style="animation-delay:${Math.min(i, 10) * 30}ms">
        ${tpShell(tp) ? shellThumb(tpShell(tp)) : `<span class="vic hex">${icon('portal')}</span>`}
        <span class="vn"><b><span>${G.esc(tp.label)}</span></b><small><span>${G.esc(tp.shellLabel)}</span><i class="sep"></i><span>${t(`mode_${tp.data.mode}`)}</span></small></span>
        <span class="vr">${tp.data.rules.password ? `<span class="tag cut">${icon('lock')}</span>` : ''}${tp.data.rules.public === false ? `<span class="tag tag-held cut">${t('tag_restricted')}</span>` : `<span class="tag tag-here cut">${t('tag_public')}</span>`}</span>
      </button>`).join('') || `<div class="empty">${icon('portal')}<b>${t('no_teleporters')}</b><span>${t('no_teleporters_hint')}</span></div>`}</div>`

  const blankTp = () => ({
    id: null, label: '', shell: M.sel || (shells()[0] && shells()[0].id) || null, enabled: true,
    data: { entrance: null, exit: null, mode: 'shared', rules: { public: true, jobs: {}, gangs: {}, citizens: [], items: [], password: '' }, blip: { show: false, sprite: 40, colour: 27, label: '' }, interaction: 'auto', marker: true, draft: false },
  })

  const rowsOf = (map) => Object.entries(map || {}).map(([name, grade]) => ({ name, grade }))

  const tpForm = () => {
    const d = M.tdraft
    if (!d) return `<div class="empty">${icon('portal')}<b>${t('pick_teleporter')}</b></div>`
    const r = d.data.rules
    const seg = (field, options, value, prefix) => `<div class="seg seg-fill cut">${options.map((o) => `<button class="cut${value === o ? ' is-on' : ''}" data-tset="${field}" data-value="${o}">${t(`${prefix}${o}`)}</button>`).join('')}</div>`
    const toggle = (field, on, title, text) => `<button class="toggle cut" data-ttoggle="${field}"><span><b>${title}</b><small>${text}</small></span><i class="switch cut${on ? ' is-on' : ''}"><i></i></i></button>`
    const gradeRows = (kind) => `${(d[`${kind}Rows`] || []).map((row, index) => `
      <div class="kv"><label class="field cut"><input data-row="${kind}:${index}:name" value="${G.esc(row.name)}" placeholder="${t(kind === 'jobs' ? 'job_name' : 'gang_name')}"></label><label class="field cut"><input data-row="${kind}:${index}:grade" value="${G.esc(row.grade)}"><span class="unit">${t('min_grade')}</span></label><button class="ibtn cut" data-rowdel="${kind}:${index}">${icon('trash')}</button></div>`).join('')}`
    return `
      <div class="sec">${t('sec_general')}</div>
      <span class="label">${t('tp_label')}</span><label class="field cut"><input data-tfield="label" value="${G.esc(d.label)}" placeholder="${t('tp_label_hint')}"></label>
      <span class="label">${t('tp_shell')}</span>${G.select('data-tfield="shell"', d.shell, shells().map(shellOption), { cls: 'dd-big', placeholder: t('tp_shell_pick') })}
      <div class="sec">${t('sec_positions')}</div>
      <div class="pos cut${d.data.entrance ? '' : ' is-missing'}"><span class="vic hex">${icon('pin')}</span><span><b>${t('tp_entrance')}</b><code>${fmtPoint(d.data.entrance)}</code></span><span class="acts"><button class="btn btn-ghost btn-sm cut" data-tpoint="entrance">${icon('user')}${t('my_position')}</button>${d.data.entrance ? `<button class="ibtn cut" data-tgoto="entrance">${icon('navigate')}</button>` : ''}</span></div>
      <div class="pos cut"><span class="vic hex">${icon('logout')}</span><span><b>${t('tp_exit')}</b><code>${d.data.exit ? fmtPoint(d.data.exit) : t('same_as_entrance')}</code></span><span class="acts"><button class="btn btn-ghost btn-sm cut" data-tpoint="exit">${icon('user')}${t('my_position')}</button>${d.data.exit ? `<button class="ibtn cut" data-tclear="exit">${icon('x')}</button>` : ''}</span></div>
      <div class="sec">${t('sec_instance')}</div>
      ${seg('mode', ['shared', 'private', 'job', 'gang'], d.data.mode, 'mode_')}
      <p class="sc-help">${t(`mode_${d.data.mode}_help`)}</p>
      <div class="sec">${t('sec_access')}</div>
      ${toggle('public', r.public !== false, t('tp_public'), t('tp_public_help'))}
      ${r.public === false ? `
        <div class="sec">${t('jobs')}<button class="btn btn-ghost btn-sm cut" data-rowadd="jobs">${icon('plus')}${t('add')}</button></div>${gradeRows('jobs')}
        <div class="sec">${t('gangs')}<button class="btn btn-ghost btn-sm cut" data-rowadd="gangs">${icon('plus')}${t('add')}</button></div>${gradeRows('gangs')}
        <span class="label">${t('citizens')}<small>${t('citizens_hint')}</small></span><label class="field cut"><textarea data-tfield="citizens">${G.esc((r.citizens || []).join('\n'))}</textarea></label>` : ''}
      <div class="grid2" style="margin-top:1.2rem">
        <div><span class="label">${t('items_needed')}<small>${t('items_hint')}</small></span><label class="field cut"><input data-tfield="items" value="${G.esc((r.items || []).join(', '))}"></label></div>
        <div><span class="label">${t('password')}<small>${t('password_hint')}</small></span><label class="field cut"><input data-tfield="password" value="${G.esc(r.password || '')}"></label></div>
      </div>
      <div class="sec">${t('sec_look')}</div>
      ${seg('interaction', ['auto', 'target', 'text'], d.data.interaction, 'interaction_')}
      <div class="stack" style="margin-top:1.2rem">
        ${toggle('marker', d.data.marker !== false, t('tp_marker'), t('tp_marker_help'))}
        ${toggle('blip', d.data.blip.show, t('tp_blip'), t('tp_blip_help'))}
        ${d.data.blip.show ? `<div class="grid3"><div><span class="label">${t('blip_sprite')}</span><label class="field cut"><input data-tfield="blipSprite" value="${G.esc(d.data.blip.sprite)}"></label></div><div><span class="label">${t('blip_colour')}</span><label class="field cut"><input data-tfield="blipColour" value="${G.esc(d.data.blip.colour)}"></label></div><div><span class="label">${t('blip_label')}</span><label class="field cut"><input data-tfield="blipLabel" value="${G.esc(d.data.blip.label || '')}"></label></div></div>` : ''}
        ${toggle('draft', d.data.draft, t('tp_draft'), t('tp_draft_help'))}
        ${toggle('enabled', d.enabled !== false, t('tp_enabled'), t('tp_enabled_help'))}
      </div>
      <div class="panel-actions">
        ${d.id ? `<button class="btn btn-danger cut" data-act="tpDelete">${icon('trash')}${t('delete')}</button>` : ''}
        <span class="grow"></span>
        <button class="btn btn-primary btn-lg cut" data-act="tpSave">${icon('check')}${t('save')}</button>
      </div>`
  }

  const guide = () => `
    <div class="page sc-guide" data-keep="guide">
      <div class="sc-guide-hero"><span class="vic hex">${icon('sparkles')}</span><div><h2>${t('guide_title')}</h2><p>${t('guide_lead')}</p></div></div>
      <div class="sc-steps">${[1, 2, 3, 4, 5, 6].map((n) => `<div class="sc-step cut"><b>${n}</b><span><strong>${t(`guide_step${n}`)}</strong><small>${t(`guide_step${n}_text`)}</small></span></div>`).join('')}</div>
      <div class="sec">${t('guide_keys')}</div>
      <div class="sc-keys">${[['1-0', 'key_tools'], ['W A S D', 'key_move'], ['Q / E', 'key_updown'], [t('mouse_right'), 'key_look'], [t('mouse_wheel'), 'key_zoom'], ['T', 'key_view'], ['R', 'key_rotate'], ['Ctrl Z / Y', 'key_undo'], ['Delete', 'key_delete'], ['Ctrl D', 'key_duplicate'], ['F', 'key_focus'], ['Alt', 'key_alt'], ['Shift', 'key_shift'], ['Esc', 'key_escape']].map(([k, label]) => `<div class="ed-key"><span>${t(label)}</span><span class="kc cut">${G.esc(k)}</span></div>`).join('')}</div>
    </div>`

  const view = () => {
    const ext = extras.find((e) => e.id === M.view)
    if (ext) return ext.html(api)
    if (M.view === 'teleporters') return `<div class="split"><div class="side">${tpList()}</div><div class="main" data-keep="tp-main">${tpForm()}</div></div>`
    if (M.view === 'guide') return guide()
    return `<div class="split"><div class="side">${shellList()}</div><div class="main" data-keep="shells-main">${shellDetail()}</div></div>`
  }

  const render = () => {
    const node = G.mount(`
      <div class="frame center admin">
        <div class="panel">
          ${head()}
          <div class="a-body">${rail()}<div class="a-view">${view()}</div></div>
        </div>
      </div>`)
    bind(node)
  }

  const refresh = async (select) => {
    const result = await call('overview')
    if (!result || !result.ok) return G.result(result)
    M.data = result
    if (select !== undefined) M.sel = select
    if (!shell() && shells()[0]) M.sel = shells()[0].id
    render()
    return true
  }

  const ask = (title, body, fields, confirmText) => new Promise((resolve) => {
    const node = G.modal(`
      <div class="frame card"><div class="panel">
        <header class="head"><span class="head-copy"><span class="eyebrow">${t('brand')}</span><span class="title">${title}</span></span><button class="x cut" data-m="cancel">${icon('x')}</button></header>
        <div class="body">${body || ''}${(fields || []).map((f) => f.area ? `<label class="field cut"><textarea data-mf="${f.name}" placeholder="${G.esc(f.placeholder || '')}" ${f.readonly ? 'readonly' : ''}>${G.esc(f.value || '')}</textarea></label>` : `<label class="field cut"><input data-mf="${f.name}" value="${G.esc(f.value || '')}" placeholder="${G.esc(f.placeholder || '')}" autocomplete="off" spellcheck="false"></label>`).join('')}
          <div class="actions"><button class="btn btn-ghost cut" data-m="cancel">${t('cancel')}</button>${confirmText ? `<button class="btn btn-primary cut" data-m="ok">${confirmText}</button>` : ''}</div>
        </div>
      </div></div>`)
    const first = node.querySelector('input, textarea')
    if (first) setTimeout(() => first.focus(), 30)
    const done = (ok) => {
      const values = {}
      node.querySelectorAll('[data-mf]').forEach((input) => { values[input.dataset.mf] = input.value })
      G.modal('')
      resolve(ok ? values : null)
    }
    G.on(node, 'click', '[data-m]', (btn) => done(btn.dataset.m === 'ok'))
    node.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') done(false)
      if (e.key === 'Enter' && e.target.tagName !== 'TEXTAREA' && confirmText) done(true)
    })
  })

  const createModal = () => {
    let layout = 'apartment'
    let importing = false
    const body = () => `
      <span class="label">${t('shell_name')}</span>
      <label class="field cut"><input data-c="label" placeholder="${t('shell_name_hint')}" autocomplete="off" spellcheck="false"></label>
      <div class="seg seg-fill cut"><button class="cut${importing ? '' : ' is-on'}" data-cmode="layout">${t('from_layout')}</button><button class="cut${importing ? ' is-on' : ''}" data-cmode="import">${t('from_code')}</button></div>
      ${importing ? `<label class="field cut"><textarea data-c="code" placeholder="${t('code_hint')}"></textarea></label>`
    : `<div class="sc-layouts">${(G.catalog.layouts || []).map((l) => `<button class="sc-layout cut${layout === l.id ? ' is-on' : ''}" data-layout="${l.id}">${icon(LAYOUT_ICONS[l.id] || 'square')}<b>${G.esc(t(`layout_${l.id}`))}</b><small>${t(`layout_${l.id}_text`)}</small></button>`).join('')}</div>`}
      <div class="actions"><button class="btn btn-ghost cut" data-c="cancel">${t('cancel')}</button><button class="btn btn-primary btn-lg cut" data-c="create">${icon('plus')}${t('create')}</button></div>`
    const node = G.modal(`<div class="frame card sc-create"><div class="panel">
      <header class="head"><span class="head-copy"><span class="eyebrow">${t('brand')}</span><span class="title">${t('create_title')}</span><span class="sub">${t('create_sub')}</span></span><button class="x cut" data-c="cancel">${icon('x')}</button></header>
      <div class="body" data-cbody>${body()}</div></div></div>`)
    const host = node.querySelector('[data-cbody]')
    const redraw = () => {
      const label = host.querySelector('[data-c="label"]').value
      host.innerHTML = body()
      host.querySelector('[data-c="label"]').value = label
    }
    setTimeout(() => { const input = host.querySelector('[data-c="label"]'); if (input) input.focus() }, 30)
    G.on(node, 'click', '[data-layout]', (btn) => { layout = btn.dataset.layout; redraw() })
    G.on(node, 'click', '[data-cmode]', (btn) => { importing = btn.dataset.cmode === 'import'; redraw() })
    G.on(node, 'click', '[data-c="cancel"]', () => G.modal(''))
    G.on(node, 'click', '[data-c="create"]', async (btn) => {
      const label = host.querySelector('[data-c="label"]').value.trim() || t(`layout_${layout}`)
      const codeInput = host.querySelector('[data-c="code"]')
      const code = importing && codeInput ? codeInput.value.trim() : ''
      if (importing && !code) return G.toast(G.errorText({ error: 'bad_code' }), 'error')
      const result = await G.busy(btn, call('create', label, importing ? 'blank' : layout, code))
      if (!G.result(result, t('created'))) return
      G.modal('')
      M.view = 'shells'
      await refresh(result.shell.id)
    })
  }

  const versionsModal = async (s) => {
    const result = await call('versions', s.id)
    if (!G.result(result)) return
    const node = G.modal(`<div class="frame card sc-versions"><div class="panel">
      <header class="head"><span class="head-copy"><span class="eyebrow">${G.esc(s.label)}</span><span class="title">${t('versions')}</span><span class="sub">${t('versions_sub')}</span></span><button class="x cut" data-v="close">${icon('x')}</button></header>
      <div class="body"><div class="picklist">${(result.list || []).map((v) => `<div class="pick cut">${icon(v.kind === 'publish' ? 'upload' : v.kind === 'auto' ? 'clock' : 'save')}<span>${t(`version_${v.kind}`)} · ${t('revision_n', { n: v.revision })}<small style="margin-left:1rem">${G.esc(v.author || '')} · ${G.date(v.created)}</small></span><button class="btn btn-ghost btn-sm cut" data-restore="${v.id}" style="margin-left:auto">${icon('rotate')}${t('restore')}</button></div>`).join('') || `<div class="empty">${t('no_versions')}</div>`}</div></div></div></div>`)
    G.on(node, 'click', '[data-v="close"]', () => G.modal(''))
    G.on(node, 'click', '[data-restore]', async (btn) => {
      const restored = await G.busy(btn, call('restore', s.id, Number(btn.dataset.restore)))
      if (G.result(restored, t('restored'))) {
        G.modal('')
        refresh()
      }
    })
  }

  const parseTp = () => {
    const d = M.tdraft
    const fromRows = (rows) => {
      const out = {}
      ;(rows || []).forEach((row) => { if (row.name && row.name.trim()) out[row.name.trim()] = Math.max(0, Math.floor(Number(row.grade) || 0)) })
      return out
    }
    const data = copy(d.data)
    data.rules.jobs = fromRows(d.jobsRows)
    data.rules.gangs = fromRows(d.gangsRows)
    return { id: d.id, label: d.label, shell: Number(d.shell), enabled: d.enabled !== false, data }
  }

  const openTp = (tp) => {
    M.tsel = tp ? tp.id : null
    M.tdraft = tp ? copy(tp) : blankTp()
    M.tdraft.jobsRows = rowsOf(M.tdraft.data.rules.jobs)
    M.tdraft.gangsRows = rowsOf(M.tdraft.data.rules.gangs)
  }

  const applyPicture = (result, image, success) => {
    if (!result || !result.ok || !result.shell) return G.result(result)
    const list = shells()
    const index = list.findIndex((entry) => entry.id === result.shell.id)
    if (index >= 0) list[index] = result.shell
    const p = result.shell.picture
    if (p && p.kind === 'data' && image) pics.cache[result.shell.id] = { v: String(p.v), src: image }
    if (!p) delete pics.cache[result.shell.id]
    M.picView = 'photo'
    G.toast(success)
    render()
    return true
  }

  const compress = async (src) => {
    for (const quality of [0.8, 0.68, 0.55]) {
      const image = await Templates.img.resize(src, 640, 360, quality)
      if (image.length <= PIC_LIMIT) return image
    }
    throw new Error('bad_image')
  }

  const uploadPicture = async (s, src) => {
    let image
    try {
      image = await compress(src)
    } catch {
      return G.toast(G.errorText({ error: 'bad_image' }), 'error')
    }
    const total = Math.ceil(image.length / PIC_PART)
    let result = null
    for (let index = 1; index <= total; index += 1) {
      result = await call('picturePart', s.id, index, total, image.slice((index - 1) * PIC_PART, index * PIC_PART))
      if (!result || !result.ok) return G.result(result)
    }
    return applyPicture(result, image, t('pic_saved'))
  }

  const pictureAction = async (act, btn) => {
    const s = shell()
    if (!s) return
    if (act === 'photo') {
      if (!shots()) return
      const shot = await Templates.photo({ source: 'picture', id: s.id })
      if (shot) await uploadPicture(s, shot)
      return
    }
    if (act === 'link') {
      const current = s.picture && s.picture.kind === 'url' ? s.picture.url : ''
      const values = await ask(t('pic_link_title'), `<p class="lead">${t('pic_link_text')}</p>`, [{ name: 'url', value: current, placeholder: t('pic_link_hint') }], t('save'))
      if (!values) return
      const url = (values.url || '').trim()
      if (!linkOk(url)) return G.toast(G.errorText({ error: 'bad_link' }), 'error')
      return applyPicture(await call('pictureLink', s.id, url), null, t('pic_saved'))
    }
    if (act === 'remove') return applyPicture(await G.busy(btn, call('pictureRemove', s.id)), null, t('pic_removed'))
  }

  const bind = (node) => {
    G.on(node, 'click', '[data-view]', (btn) => {
      M.view = btn.dataset.view
      if (M.view === 'teleporters' && !M.tdraft) openTp(teleporters()[0] || null)
      render()
    })
    G.on(node, 'click', '[data-sel]', (btn) => {
      const id = Number(btn.dataset.sel)
      if (id !== M.sel) M.picView = 'photo'
      M.sel = id
      render()
    })
    G.on(node, 'click', '[data-snippet]', (btn) => { M.snippet = btn.dataset.snippet; render() })
    G.on(node, 'click', '[data-picview]', (btn) => { M.picView = btn.dataset.picview; render() })
    G.on(node, 'click', '[data-pact]', (btn) => pictureAction(btn.dataset.pact, btn))
    G.on(node, 'change', '[data-picfile]', async (input) => {
      const s = shell()
      const file = input.files && input.files[0]
      input.value = ''
      if (!s || !file || !shots()) return
      let src
      try {
        src = await Templates.img.fromFile(file)
      } catch {
        return G.toast(G.errorText({ error: 'bad_image' }), 'error')
      }
      await uploadPicture(s, src)
    })
    G.on(node, 'input', '[data-input="search"]', (input) => {
      M.search = input.value
      const side = node.querySelector('.side')
      side.innerHTML = shellList()
      watch(node)
      const again = side.querySelector('[data-input="search"]')
      again.focus()
      again.setSelectionRange(again.value.length, again.value.length)
    })
    G.on(node, 'click', '[data-tsel]', (btn) => { openTp(teleporters().find((tp) => tp.id === Number(btn.dataset.tsel))); render() })
    G.on(node, 'click', '[data-tpopen]', (btn) => { M.view = 'teleporters'; openTp(teleporters().find((tp) => tp.id === Number(btn.dataset.tpopen))); render() })
    G.on(node, 'click', '[data-tset]', (btn) => { M.tdraft.data[btn.dataset.tset] = btn.dataset.value; render() })
    G.on(node, 'click', '[data-ttoggle]', (btn) => {
      const d = M.tdraft
      const key = btn.dataset.ttoggle
      if (key === 'public') d.data.rules.public = d.data.rules.public === false
      else if (key === 'blip') d.data.blip.show = !d.data.blip.show
      else if (key === 'enabled') d.enabled = d.enabled === false
      else d.data[key] = !d.data[key]
      render()
    })
    G.on(node, 'input', '[data-tfield]', (input) => {
      const d = M.tdraft
      const key = input.dataset.tfield
      const value = input.value
      if (key === 'label') d.label = value
      else if (key === 'shell') d.shell = Number(value)
      else if (key === 'citizens') d.data.rules.citizens = value.split(/\n|,/).map((s) => s.trim()).filter(Boolean)
      else if (key === 'items') d.data.rules.items = value.split(',').map((s) => s.trim()).filter(Boolean)
      else if (key === 'password') d.data.rules.password = value
      else if (key === 'blipSprite') d.data.blip.sprite = Number(value) || 40
      else if (key === 'blipColour') d.data.blip.colour = Number(value) || 0
      else if (key === 'blipLabel') d.data.blip.label = value
    })
    G.on(node, 'change', 'input[type="hidden"][data-tfield="shell"]', (input) => { M.tdraft.shell = Number(input.value) })
    G.on(node, 'input', '[data-row]', (input) => {
      const [kind, index, field] = input.dataset.row.split(':')
      M.tdraft[`${kind}Rows`][Number(index)][field] = input.value
    })
    G.on(node, 'click', '[data-rowadd]', (btn) => { M.tdraft[`${btn.dataset.rowadd}Rows`].push({ name: '', grade: 0 }); render() })
    G.on(node, 'click', '[data-rowdel]', (btn) => {
      const [kind, index] = btn.dataset.rowdel.split(':')
      M.tdraft[`${kind}Rows`].splice(Number(index), 1)
      render()
    })
    G.on(node, 'click', '[data-tpoint]', async (btn) => {
      const result = await G.nui('here')
      if (!result || !result.ok) return
      M.tdraft.data[btn.dataset.tpoint] = result.point
      render()
    })
    G.on(node, 'click', '[data-tclear]', (btn) => { M.tdraft.data[btn.dataset.tclear] = null; render() })
    G.on(node, 'click', '[data-tgoto]', (btn) => { G.nui('goto', { point: M.tdraft.data[btn.dataset.tgoto] }) })
    G.on(node, 'click', '[data-act]', async (btn) => {
      const act = btn.dataset.act
      const s = shell()
      if (act === 'close') return G.nui('close')
      if (act === 'create') {
        const ext = extras.find((e) => e.create)
        return ext ? ext.create(api) : createModal()
      }
      if (act === 'tpNew') { openTp(null); return render() }
      if (act === 'tpSave') {
        const payload = parseTp()
        if (!payload.data.entrance) return G.toast(G.errorText({ error: 'bad_point' }), 'error')
        const result = await G.busy(btn, call('tpSave', payload))
        if (!G.result(result, t('saved'))) return
        await refresh()
        const saved = teleporters().find((tp) => tp.id === (result.teleporter && result.teleporter.id))
        if (saved) openTp(saved)
        return render()
      }
      if (act === 'tpDelete') {
        const ok = await ask(t('delete_teleporter'), `<p class="lead">${t('delete_teleporter_text', { label: G.esc(M.tdraft.label) })}</p>`, [], t('delete'))
        if (!ok) return
        const result = await call('tpDelete', M.tdraft.id)
        if (!G.result(result, t('deleted'))) return
        M.tdraft = null
        M.tsel = null
        return refresh()
      }
      if (act === 'tpHere' && s) {
        const here = await G.nui('here')
        M.view = 'teleporters'
        openTp(null)
        M.tdraft.shell = s.id
        M.tdraft.label = s.label
        if (here && here.ok) M.tdraft.data.entrance = here.point
        return render()
      }
      if (!s) return
      if (act === 'edit') return G.nui('edit', { id: s.id })
      if (act === 'visit') {
        const result = await G.busy(btn, G.nui('visit', { id: s.id, draft: true }))
        return G.result(result)
      }
      if (act === 'publish') {
        const result = await G.busy(btn, call('publish', s.id))
        if (G.result(result, t('published'))) refresh()
        return
      }
      if (act === 'rename') {
        const values = await ask(t('rename'), '', [{ name: 'label', value: s.label, placeholder: t('shell_name_hint') }], t('save'))
        if (!values) return
        const result = await call('rename', s.id, values.label)
        if (G.result(result, t('saved'))) refresh()
        return
      }
      if (act === 'duplicate') {
        const result = await G.busy(btn, call('duplicate', s.id, t('copy_of', { label: s.label })))
        if (G.result(result, t('created'))) refresh(result.shell.id)
        return
      }
      if (act === 'share') {
        const result = await G.busy(btn, call('export', s.id))
        if (!G.result(result)) return
        const values = await ask(t('share_code'), `<p class="lead">${t('share_text')}</p>`, [{ name: 'code', value: result.code, area: true, readonly: true }], t('copy'))
        if (values) G.copyText(result.code)
        return
      }
      if (act === 'versions') return versionsModal(s)
      if (act === 'bake') {
        const result = await G.busy(btn, call('bake', s.id))
        if (G.result(result, t('baked', { model: result && result.model }))) refresh()
        return
      }
      if (act === 'delete') {
        const ok = await ask(t('delete_shell'), `<p class="lead">${t('delete_shell_text', { label: G.esc(s.label) })}</p>`, [], t('delete'))
        if (!ok) return
        const result = await call('delete', s.id)
        if (G.result(result, t('deleted'))) refresh(null)
        return
      }
      if (act === 'copyCode') {
        const code = snippet(s)
        if (typeof code === 'string') G.copyText(code)
      }
    })
    extras.forEach((e) => { if (e.bind) e.bind(node, api) })
    watch(node)
  }

  const api = {
    M,
    t,
    call,
    ask,
    plan,
    refresh,
    shells,
    shell,
    shellOption,
    render: () => render(),
    show: (viewId) => { M.view = viewId; render() },
  }

  const open = (data) => {
    M.data = data
    if (M.view !== 'shells' && M.view !== 'teleporters' && M.view !== 'guide' && !extras.some((e) => e.id === M.view)) M.view = 'shells'
    if (!shell()) M.sel = shells()[0] ? shells()[0].id : null
    if (M.view === 'teleporters' && !M.tdraft) openTp(teleporters()[0] || null)
    G.screen = 'manager'
    G.shade('center')
    G.keyHandler = (e) => {
      if (e.key !== 'Escape' || G.layer.firstElementChild) return
      const ext = extras.find((x) => x.id === M.view)
      if (ext && ext.escape && ext.escape()) return
      G.nui('close')
    }
    render()
  }

  return { open, refresh, POINT_NAMES, register }
})()
