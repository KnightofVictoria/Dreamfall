window.Templates = (() => {
  const t = (key, params) => G.t(key, params)
  const CATEGORIES = ['apartment', 'house', 'garage', 'office', 'shop', 'club', 'other']
  const CATEGORY_ICONS = { apartment: 'building', house: 'home', garage: 'garage', office: 'briefcase', shop: 'store', club: 'sparkles', other: 'square' }
  const S = { list: null, loading: false, sel: null, open: null, search: '', cat: 'all', src: 'all', thumbs: {}, fetching: {} }
  const tcall = (action, ...args) => G.nui('templates', { action, args, count: args.length })
  let api = null
  let photoRequest = 0
  const photoWaits = {}

  const img = {
    load: (src) => new Promise((resolve, reject) => {
      const image = new Image()
      image.crossOrigin = 'anonymous'
      image.onload = () => resolve(image)
      image.onerror = reject
      image.src = src
    }),
    resize: async (src, width, height, quality = 0.82) => {
      const image = await img.load(src)
      const canvas = document.createElement('canvas')
      canvas.width = width
      canvas.height = height
      const ctx = canvas.getContext('2d')
      const scale = Math.max(width / image.naturalWidth, height / image.naturalHeight)
      const w = image.naturalWidth * scale
      const h = image.naturalHeight * scale
      ctx.fillStyle = '#0a090e'
      ctx.fillRect(0, 0, width, height)
      ctx.drawImage(image, (width - w) / 2, (height - h) / 2, w, h)
      return canvas.toDataURL('image/jpeg', quality)
    },
    fromFile: (file) => new Promise((resolve, reject) => {
      if (!file || !/^image\/(jpeg|png|webp)$/.test(file.type) || file.size > 12000000) return reject(new Error('bad_image'))
      const reader = new FileReader()
      reader.onload = () => resolve(reader.result)
      reader.onerror = reject
      reader.readAsDataURL(file)
    }),
    fromUrl: async (url) => {
      const response = await fetch(url)
      if (!response.ok) throw new Error('bad_image')
      const blob = await response.blob()
      return new Promise((resolve, reject) => {
        const reader = new FileReader()
        reader.onload = () => resolve(reader.result)
        reader.onerror = reject
        reader.readAsDataURL(blob)
      })
    },
  }

  const photoBar = (() => {
    let node = null
    return (on, shutter) => {
      document.documentElement.classList.toggle('is-photo', !!on)
      document.documentElement.classList.toggle('is-shutter', !!shutter)
      if (!on) {
        if (node) node.remove()
        node = null
        return
      }
      if (node) return
      node = document.createElement('div')
      node.className = 'sc-photobar cut'
      node.innerHTML = `${icon('camera')}<b>${t('photo_title')}</b>${[['W A S D', 'photo_move'], ['Q / E', 'photo_updown'], [t('mouse_wheel'), 'photo_zoom'], ['Shift', 'photo_fast'], ['Enter', 'photo_take'], ['Backspace', 'photo_cancel']].map(([k, label]) => `<span class="ed-key"><span class="kc cut">${G.esc(k)}</span><span>${t(label)}</span></span>`).join('')}`
      document.body.appendChild(node)
    }
  })()

  window.addEventListener('message', (event) => {
    const msg = event.data
    if (!msg || typeof msg !== 'object') return
    if (msg.action === 'photoMode') {
      const data = msg.data || {}
      photoBar(data.on, data.shutter)
    }
    if (msg.action === 'photo') {
      const data = msg.data || {}
      const wait = photoWaits[data.request]
      if (!wait) return
      delete photoWaits[data.request]
      photoBar(false)
      if (data.error) G.toast(G.errorText({ error: data.error }), 'error')
      wait(data.image || null)
    }
  })

  const photo = async (source) => {
    photoRequest += 1
    const request = photoRequest
    const started = new Promise((resolve) => { photoWaits[request] = resolve })
    const result = await G.nui('photo', Object.assign({ request }, source))
    if (!result || !result.ok) {
      delete photoWaits[request]
      G.result(result)
      return null
    }
    return started
  }

  const uploadThumb = async (key, dataUrl) => {
    const size = 11000
    const total = Math.ceil(dataUrl.length / size)
    let result = null
    for (let index = 1; index <= total; index += 1) {
      result = await tcall('thumbPart', key, index, total, dataUrl.slice((index - 1) * size, index * size))
      if (!result || !result.ok) return G.result(result)
    }
    S.thumbs[key] = dataUrl
    return true
  }

  const thumbOf = (item) => {
    if (!item || !item.thumb) return null
    if (item.builtin) return typeof item.thumb === 'string' ? item.thumb : null
    if (S.thumbs[item.key] !== undefined) return S.thumbs[item.key]
    if (!S.fetching[item.key]) {
      S.fetching[item.key] = true
      tcall('thumb', item.key).then((result) => {
        S.thumbs[item.key] = result && result.ok && result.image ? result.image : false
        delete S.fetching[item.key]
        if (api && api.M.view === 'templates') api.render()
        const grid = document.querySelector('[data-tgrid]')
        if (grid) grid.dispatchEvent(new Event('thumbs'))
      })
    }
    return null
  }

  const known = (key, fallback) => {
    const text = t(key)
    return text === key ? fallback : text
  }
  const labelOf = (item) => (item.builtin ? item.label || known(`layout_${item.layout}`, item.layout) : item.label)
  const textOf = (item) => (item.builtin ? item.description || known(`layout_${item.layout}_text`, '') : item.description)

  const linkOk = (url) => typeof url === 'string' && url.length <= 500 && /^https:\/\/[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+(:\d{1,5})?([/?#][^\s"'`<>\\]*)?$/.test(url)

  const picture = (item, cls = '') => {
    if (isBlank(item)) return `<span class="tp-pic is-blank ${cls}">${icon('plus')}<small>${t('tpl_blank_pic')}</small></span>`
    const src = thumbOf(item)
    const plan = api ? api.plan(item, 140) : ''
    if (src && /^https:/.test(src)) return `<span class="tp-pic ${cls}"><img src="${G.esc(src)}" alt="" onerror="this.parentNode.classList.add('is-plan');this.nextElementSibling.hidden=false;this.remove()"><span class="tp-fallback" hidden>${plan}</span></span>`
    if (src) return `<span class="tp-pic ${cls}"><img src="${G.esc(src)}" alt=""></span>`
    return `<span class="tp-pic is-plan ${cls}">${plan}</span>`
  }

  const tags = (item) => [
    `<span class="tag cut">${icon(CATEGORY_ICONS[item.category] || 'square')}${t(`category_${item.category}`)}</span>`,
    item.source === 'builtin' ? `<span class="tag tag-away cut">${t('tpl_builtin')}</span>` : '',
    item.source === 'community' ? `<span class="tag tag-shared cut">${icon('globe')}${t('tpl_community')}</span>` : '',
    item.source === 'saved' ? `<span class="tag tag-here cut">${t('tpl_saved')}</span>` : '',
  ].join('')

  const isBlank = (item) => item.builtin && item.layout === 'blank'
  const ordered = () => (S.list || []).filter((item) => !item.builtin).concat((S.list || []).filter((item) => item.builtin && !isBlank(item)), (S.list || []).filter(isBlank))

  const items = () => ordered().filter((item) => (S.cat === 'all' || item.category === S.cat) && matches(item))

  const selected = () => (S.list || []).find((item) => item.key === (S.open || S.sel)) || null

  const load = async (keep) => {
    if (S.loading) return
    S.loading = true
    const result = await tcall('list')
    S.loading = false
    if (!result || !result.ok) {
      G.result(result)
      S.list = S.list || []
    } else {
      S.list = result.list || []
    }
    if (keep !== undefined && keep !== null) {
      S.sel = keep
      S.open = keep
      G.forget('tpl-detail')
    }
    if (S.open && !(S.list || []).some((item) => item.key === S.open)) S.open = null
    if (!selected() && ordered()[0]) S.sel = ordered()[0].key
    if (api) api.render()
  }

  const chips = (current, attr, withAll = true) => `<div class="chips tp-cats">${(withAll ? ['all'] : []).concat(CATEGORIES).map((id) => `<button class="chip cut${current === id ? ' is-on' : ''}" data-${attr}="${id}">${id === 'all' ? t('all') : t(`category_${id}`)}</button>`).join('')}</div>`

  const SOURCES = ['all', 'builtin', 'saved', 'community']
  const SOURCE_ICONS = { all: 'layers', builtin: 'sparkles', saved: 'save', community: 'globe' }
  const sourceOf = (item) => (item.builtin ? 'builtin' : item.source === 'community' ? 'community' : 'saved')
  const matches = (item) => {
    if (S.src !== 'all' && sourceOf(item) !== S.src) return false
    const query = S.search.trim().toLowerCase()
    if (!query) return true
    return labelOf(item).toLowerCase().includes(query) || (textOf(item) || '').toLowerCase().includes(query) || (item.author || '').toLowerCase().includes(query)
  }
  const floorsText = (n) => t(Number(n) === 1 ? 'tpl_floor_one' : 'tpl_floors', { n })
  const categoryOptions = () => CATEGORIES.map((id) => ({ value: id, label: t(`category_${id}`), icon: CATEGORY_ICONS[id] || 'square' }))

  const cats = () => {
    const pool = ordered().filter(matches)
    const count = (id) => (id === 'all' ? pool.length : pool.filter((item) => item.category === id).length)
    const bySource = (id) => ordered().filter((item) => id === 'all' || sourceOf(item) === id).length
    return `
      <div class="tg-label">${t('tpl_categories')}</div>
      <div class="tg-cats">${['all'].concat(CATEGORIES).map((id) => `<button class="tg-cat cut${S.cat === id ? ' is-on' : ''}" data-tcat="${id}">${icon(id === 'all' ? 'grid4' : CATEGORY_ICONS[id] || 'square')}<span>${id === 'all' ? t('tpl_all') : t(`category_${id}`)}</span><em>${S.list === null ? '' : count(id)}</em></button>`).join('')}</div>
      <div class="tg-label">${t('tpl_source')}</div>
      <div class="tg-cats">${SOURCES.map((id) => `<button class="tg-cat cut${S.src === id ? ' is-on' : ''}" data-tsrc="${id}">${icon(SOURCE_ICONS[id])}<span>${t(`tpl_src_${id}`)}</span><em>${S.list === null ? '' : bySource(id)}</em></button>`).join('')}</div>`
  }

  const side = () => `
    <aside class="tg-side">
      <label class="search cut">${icon('search')}<input data-tinput="search" placeholder="${t('search_templates')}" value="${G.esc(S.search)}" autocomplete="off" spellcheck="false"></label>
      <button class="btn btn-primary cut tg-new" data-tact="new">${icon('plus')}${t('tpl_new')}</button>
      <div class="tg-scroll" data-keep="tpl-side">${cats()}</div>
    </aside>`

  const card = (item, i) => `
    <button class="tg-card cut" data-topen="${G.esc(item.key)}" style="animation-delay:${Math.min(i, 12) * 25}ms">
      <span class="tg-card-pic">${picture(item, 'is-wide')}<span class="tg-badge tag cut tg-src-${sourceOf(item)}">${icon(SOURCE_ICONS[sourceOf(item)])}${t(`tpl_src_${sourceOf(item)}`)}</span></span>
      <span class="tg-copy"><b>${G.esc(labelOf(item))}</b><small>${icon(CATEGORY_ICONS[item.category] || 'square')}<span>${t(`category_${item.category}`)}</span><i class="sep"></i><span>${t('stat_area_short', { n: item.stats.area })}</span><i class="sep"></i><span>${floorsText(item.stats.levels)}</span></small></span>
    </button>`

  const grid = () => {
    if (S.list === null) return `<div class="empty">${icon('clock')}<b>${t('loading')}</b></div>`
    const list = items()
    const title = S.cat === 'all' ? t('tpl_all') : t(`category_${S.cat}`)
    return `
      <div class="tg-head"><span class="vic hex">${icon(S.cat === 'all' ? 'grid4' : CATEGORY_ICONS[S.cat] || 'square')}</span><div><h2>${title}</h2><small>${t('tpl_count', { n: list.length })}${S.src !== 'all' ? ` · ${t(`tpl_src_${S.src}`)}` : ''}</small></div></div>
      ${list.length ? `<div class="tg-grid">${list.map(card).join('')}</div>` : `<div class="empty">${icon('layers')}<b>${t('no_templates')}</b><span>${t('no_templates_hint')}</span></div>`}`
  }

  const plans = (item) => {
    const levels = Math.max(1, Number(item.stats.levels) || 1)
    if (!api || !api.plan) return ''
    return `<div class="sec">${t('tpl_plans')}</div>
      <div class="tg-plans">${Array.from({ length: levels }, (_, level) => `<div class="tg-plan cut"><span class="tg-plan-tag">${t('level_short', { n: level + 1 })}</span>${api.plan(item, 220, level)}</div>`).join('')}</div>`
  }

  const detail = (item) => {
    const saved = !item.builtin
    const list = items()
    const index = list.findIndex((entry) => entry.key === item.key)
    const prev = index > 0 ? list[index - 1] : null
    const next = index >= 0 && index < list.length - 1 ? list[index + 1] : null
    const origin = item.remote ? t('tpl_from', { author: G.esc(item.remote.author || '-'), server: G.esc(item.remote.server || '-') }) : item.builtin ? t('tpl_builtin_text') : t('tpl_saved_by', { name: G.esc(item.author || '-'), when: G.ago(item.updated) })
    return `
      <div class="tg-detail">
        <div class="tg-bar">
          <button class="btn btn-ghost btn-sm cut" data-tback>${icon('back')}${t('tpl_back')}</button>
          <span class="tg-crumb">${icon(CATEGORY_ICONS[item.category] || 'square')}${t(`category_${item.category}`)}${index >= 0 ? `<i class="sep"></i>${index + 1} / ${list.length}` : ''}</span>
          <span class="grow"></span>
          <button class="ibtn cut" data-tstep="${prev ? G.esc(prev.key) : ''}" title="${t('tpl_prev')}" ${prev ? '' : 'disabled'}>${icon('prev')}</button>
          <button class="ibtn cut" data-tstep="${next ? G.esc(next.key) : ''}" title="${t('tpl_next')}" ${next ? '' : 'disabled'}>${icon('next')}</button>
        </div>
        <div class="tg-hero">
          <div class="tg-shot cut">${picture(item, 'is-large')}${saved ? `<button class="btn btn-ghost btn-sm cut tp-shot" data-tact="photo">${icon('camera')}${t(thumbOf(item) ? 'photo_retake' : 'photo_take_btn')}</button>` : ''}</div>
          <div class="tg-info">
            <h2>${G.esc(labelOf(item))}</h2>
            <div class="tags tp-tags">${tags(item)}</div>
            <p class="lead tp-desc">${G.esc(textOf(item) || t('tpl_no_description'))}</p>
            <div class="stats">
              <div class="stat cut"><span>${t('stat_levels')}</span><b>${item.stats.levels}</b></div>
              <div class="stat cut"><span>${t('stat_area')}</span><b>${item.stats.area}<small>m²</small></b></div>
              <div class="stat cut"><span>${t('stat_props')}</span><b>${item.stats.props}</b></div>
              <div class="stat cut"><span>${t('stat_walls')}</span><b>${item.stats.walls}</b></div>
            </div>
            <div class="tg-acts">
              <button class="btn btn-primary btn-lg cut" data-tact="use">${icon('plus')}${t('tpl_use')}</button>
              ${saved ? `<button class="btn btn-ghost btn-lg cut" data-tact="shareCommunity">${icon('globe')}${t('tpl_share_community')}</button>` : ''}
            </div>
            <div class="sc-meta">${origin}</div>
          </div>
        </div>
        ${plans(item)}
        <div class="sec">${t('sec_manage')}</div>
        <div class="sc-tools">
          ${saved ? `<button class="btn btn-ghost cut" data-tact="edit">${icon('pencil')}${t('tpl_edit')}</button>` : ''}
          <button class="btn btn-ghost cut" data-tact="code">${icon('share')}${t('share_code')}</button>
          ${saved ? `<label class="btn btn-ghost cut">${icon('upload')}${t('pic_upload')}<input type="file" accept="image/jpeg,image/png,image/webp" data-tfile hidden></label>` : ''}
          ${saved ? `<button class="btn btn-ghost cut" data-tact="link">${icon('globe')}${t('pic_link')}</button>` : ''}
          ${saved && thumbOf(item) ? `<button class="btn btn-ghost cut" data-tact="clearPhoto">${icon('x')}${t('photo_remove')}</button>` : ''}
          ${saved ? `<button class="btn btn-danger cut" data-tact="delete">${icon('trash')}${t('delete')}</button>` : ''}
        </div>
      </div>`
  }

  const opened = () => (S.open ? (S.list || []).find((item) => item.key === S.open) || null : null)

  const html = (managerApi) => {
    api = managerApi
    if (S.list === null && !S.loading) setTimeout(() => load(), 0)
    if (S.open && S.list && !opened()) S.open = null
    const item = opened()
    return `<div class="tg">${side()}<div class="tg-main" data-keep="${item ? 'tpl-detail' : 'tpl-grid'}">${item ? detail(item) : grid()}</div></div>`
  }

  const show = (key) => {
    if (key && key !== S.open) G.forget('tpl-detail')
    S.open = key || null
    if (key) S.sel = key
    if (api) api.render()
  }

  const takePhoto = async (item) => {
    const shot = await photo({ source: 'template', key: item.key })
    if (!shot) return false
    const small = await img.resize(shot, 640, 360, 0.8)
    const ok = await uploadThumb(item.key, small)
    if (ok) {
      item.thumb = true
      G.toast(t('photo_saved'))
    }
    return ok
  }

  const field = (name, value, placeholder) => `<label class="field cut"><input data-sf="${name}" value="${G.esc(value || '')}" placeholder="${G.esc(placeholder || '')}" autocomplete="off" spellcheck="false"></label>`

  const saveModal = (preset = {}) => new Promise((resolve) => {
    const shellList = api ? api.shells() : []
    let from = preset.code ? 'code' : 'shell'
    let cat = preset.category || 'apartment'
    let withPhoto = true
    const node = G.modal(`<div class="frame card tp-save"><div class="panel">
      <header class="head"><span class="head-copy"><span class="eyebrow">${t('brand')}</span><span class="title">${t('tpl_save_title')}</span><span class="sub">${t('tpl_save_sub')}</span></span><button class="x cut" data-s="cancel">${icon('x')}</button></header>
      <div class="body" data-sbody></div></div></div>`)
    const host = node.querySelector('[data-sbody]')
    const values = () => {
      const out = {}
      host.querySelectorAll('[data-sf]').forEach((input) => { out[input.dataset.sf] = input.value })
      return out
    }
    const draw = (keep) => {
      const v = keep || {}
      host.innerHTML = `
        <div class="seg seg-fill cut"><button class="cut${from === 'shell' ? ' is-on' : ''}" data-sfrom="shell">${t('tpl_from_shell')}</button><button class="cut${from === 'code' ? ' is-on' : ''}" data-sfrom="code">${t('from_code')}</button></div>
        ${from === 'shell' ? `<span class="label">${t('tpl_source_shell')}</span>${G.select('data-sf="shell"', v.shell || preset.shell || (shellList[0] && shellList[0].id), shellList.map((s) => api.shellOption(s)), { cls: 'dd-big', placeholder: t('tp_shell_pick') })}`
    : `<label class="field cut"><textarea data-sf="code" placeholder="${t('code_hint')}">${G.esc(v.code || preset.code || '')}</textarea></label>`}
        <div class="grid2"><div><span class="label">${t('tpl_name')}</span>${field('label', v.label !== undefined ? v.label : preset.label, t('tpl_name_hint'))}</div>
        <div><span class="label">${t('tpl_category')}</span>${G.select('data-sf="category"', cat, categoryOptions())}</div></div>
        <span class="label">${t('tpl_description')}</span><label class="field cut"><textarea data-sf="description" maxlength="400" placeholder="${t('tpl_description_hint')}">${G.esc(v.description || preset.description || '')}</textarea></label>
        <button class="toggle cut" data-stoggle><span><b>${t('tpl_with_photo')}</b><small>${t('tpl_with_photo_help')}</small></span><i class="switch cut${withPhoto ? ' is-on' : ''}"><i></i></i></button>
        <div class="actions"><button class="btn btn-ghost cut" data-s="cancel">${t('cancel')}</button><button class="btn btn-primary btn-lg cut" data-s="save">${icon('save')}${t('tpl_save_btn')}</button></div>`
      if (from === 'shell' && !shellList.length) host.querySelector('[data-s="save"]').disabled = true
    }
    draw()
    const done = (value) => { G.modal(''); resolve(value) }
    G.on(node, 'click', '[data-sfrom]', (btn) => { const v = values(); from = btn.dataset.sfrom; draw(v) })
    G.on(node, 'click', '[data-stoggle]', () => { const v = values(); withPhoto = !withPhoto; draw(v) })
    G.on(node, 'change', '[data-sf="category"]', (input) => { cat = input.value })
    G.on(node, 'click', '[data-s="cancel"]', () => done(null))
    G.on(node, 'click', '[data-s="save"]', async (btn) => {
      const v = values()
      const payload = { label: (v.label || '').trim(), category: v.category || cat, description: (v.description || '').trim() }
      if (from === 'shell') payload.shell = Number(v.shell)
      else payload.code = (v.code || '').trim()
      if (!payload.label) {
        const source = shellList.find((s) => String(s.id) === String(v.shell))
        payload.label = source ? source.label : t('tpl_name_hint')
      }
      if (from === 'code' && !payload.code) return G.toast(G.errorText({ error: 'bad_code' }), 'error')
      const result = await G.busy(btn, tcall('save', payload))
      if (!G.result(result, t('tpl_saved_toast'))) return
      done({ template: result.template, photo: withPhoto && !result.template.thumb })
    })
  })

  const editModal = (item) => new Promise((resolve) => {
    let cat = item.category
    const node = G.modal(`<div class="frame card tp-save"><div class="panel">
      <header class="head"><span class="head-copy"><span class="eyebrow">${t('brand')}</span><span class="title">${t('tpl_edit')}</span></span><button class="x cut" data-e="cancel">${icon('x')}</button></header>
      <div class="body">
        <div class="grid2"><div><span class="label">${t('tpl_name')}</span>${field('label', item.label, t('tpl_name_hint'))}</div>
        <div><span class="label">${t('tpl_category')}</span>${G.select('data-sf="category"', cat, categoryOptions())}</div></div>
        <span class="label">${t('tpl_description')}</span><label class="field cut"><textarea data-sf="description" maxlength="400" placeholder="${t('tpl_description_hint')}">${G.esc(item.description || '')}</textarea></label>
        <div class="actions"><button class="btn btn-ghost cut" data-e="cancel">${t('cancel')}</button><button class="btn btn-primary btn-lg cut" data-e="save">${icon('check')}${t('save')}</button></div>
      </div></div></div>`)
    G.on(node, 'change', '[data-sf="category"]', (input) => { cat = input.value })
    G.on(node, 'click', '[data-e="cancel"]', () => { G.modal(''); resolve(null) })
    G.on(node, 'click', '[data-e="save"]', async (btn) => {
      const label = node.querySelector('[data-sf="label"]').value.trim()
      const description = node.querySelector('[data-sf="description"]').value.trim()
      const result = await G.busy(btn, tcall('update', item.key, { label, description, category: cat }))
      if (!G.result(result, t('saved'))) return
      G.modal('')
      resolve(result.template)
    })
  })

  const saveFlow = async (preset) => {
    const saved = await saveModal(preset)
    if (!saved) return
    S.list = null
    await load(saved.template.key)
    if (saved.photo) {
      const item = selected()
      if (item) await takePhoto(item)
      if (api) api.render()
    }
  }

  const createModal = (managerApi) => {
    api = managerApi
    let mode = 'template'
    let cat = 'all'
    let pick = 'b:apartment'
    let query = ''
    const node = G.modal(`<div class="frame card sc-create tp-create"><div class="panel">
      <header class="head"><span class="head-copy"><span class="eyebrow">${t('brand')}</span><span class="title">${t('create_title')}</span><span class="sub">${t('create_sub')}</span></span><button class="x cut" data-c="cancel">${icon('x')}</button></header>
      <div class="body" data-cbody></div></div></div>`)
    const host = node.querySelector('[data-cbody]')
    const grid = () => {
      const all = ordered().filter((item) => (cat === 'all' || item.category === cat) && (!query || labelOf(item).toLowerCase().includes(query.toLowerCase())))
      if (S.list === null) return `<div class="empty">${icon('clock')}<b>${t('loading')}</b></div>`
      return `<div class="tp-grid" data-tgrid>${all.map((item) => `
        <button class="tp-card cut${pick === item.key ? ' is-on' : ''}" data-pick="${G.esc(item.key)}">
          ${picture(item, 'is-card')}
          <span class="tp-card-copy"><b>${G.esc(labelOf(item))}</b><small>${t(`category_${item.category}`)} · ${t('stat_area_short', { n: item.stats.area })}${item.source === 'community' ? ` · ${t('tpl_community')}` : item.builtin ? '' : ` · ${t('tpl_saved')}`}</small></span>
        </button>`).join('') || `<div class="empty">${icon('layers')}<b>${t('no_templates')}</b></div>`}</div>`
    }
    const draw = () => {
      const label = host.querySelector('[data-c="label"]')
      const kept = label ? label.value : ''
      host.innerHTML = `
        <span class="label">${t('shell_name')}</span>
        <label class="field cut"><input data-c="label" placeholder="${t('shell_name_hint')}" autocomplete="off" spellcheck="false" value="${G.esc(kept)}"></label>
        <div class="seg seg-fill cut"><button class="cut${mode === 'template' ? ' is-on' : ''}" data-cmode="template">${t('from_template')}</button><button class="cut${mode === 'code' ? ' is-on' : ''}" data-cmode="code">${t('from_code')}</button></div>
        ${mode === 'code' ? `<label class="field cut"><textarea data-c="code" placeholder="${t('code_hint')}"></textarea></label>` : `
          <div class="inline"><label class="search cut" style="flex:1">${icon('search')}<input data-c="query" placeholder="${t('search_templates')}" value="${G.esc(query)}" autocomplete="off" spellcheck="false"></label></div>
          ${chips(cat, 'ccat')}
          <div data-cgrid>${grid()}</div>`}
        <div class="actions"><button class="btn btn-ghost cut" data-c="cancel">${t('cancel')}</button><button class="btn btn-primary btn-lg cut" data-c="create">${icon('plus')}${t('create')}</button></div>`
    }
    draw()
    if (S.list === null) load().then(() => { const box = host.querySelector('[data-cgrid]'); if (box) box.innerHTML = grid() })
    host.addEventListener('thumbs', () => { const box = host.querySelector('[data-cgrid]'); if (box) box.innerHTML = grid() }, true)
    setTimeout(() => { const input = host.querySelector('[data-c="label"]'); if (input) input.focus() }, 30)
    G.on(node, 'click', '[data-cmode]', (btn) => { mode = btn.dataset.cmode; draw() })
    G.on(node, 'click', '[data-ccat]', (btn) => { cat = btn.dataset.ccat; draw() })
    G.on(node, 'click', '[data-pick]', (btn) => {
      pick = btn.dataset.pick
      host.querySelectorAll('[data-pick]').forEach((card) => card.classList.toggle('is-on', card.dataset.pick === pick))
    })
    G.on(node, 'input', '[data-c="query"]', (input) => {
      query = input.value
      const box = host.querySelector('[data-cgrid]')
      if (box) box.innerHTML = grid()
    })
    G.on(node, 'click', '[data-c="cancel"]', () => G.modal(''))
    G.on(node, 'click', '[data-c="create"]', async (btn) => {
      const item = (S.list || []).find((entry) => entry.key === pick)
      const typed = host.querySelector('[data-c="label"]').value.trim()
      const label = typed || (item ? labelOf(item) : t('layout_blank'))
      let result
      if (mode === 'code') {
        const code = host.querySelector('[data-c="code"]').value.trim()
        if (!code) return G.toast(G.errorText({ error: 'bad_code' }), 'error')
        result = await G.busy(btn, api.call('create', label, 'blank', code))
      } else if (!item) {
        return G.toast(t('pick_template'), 'error')
      } else if (item.builtin) {
        result = await G.busy(btn, api.call('create', label, item.layout, ''))
      } else {
        result = await G.busy(btn, tcall('use', item.key, label))
      }
      if (!G.result(result, t('created'))) return
      G.modal('')
      api.M.view = 'shells'
      await api.refresh(result.shell.id)
    })
  }

  const bind = (node, managerApi) => {
    api = managerApi
    if (api.M.view !== 'templates') return
    G.on(node, 'click', '[data-topen]', (btn) => show(btn.dataset.topen))
    G.on(node, 'click', '[data-tstep]', (btn) => { if (btn.dataset.tstep) show(btn.dataset.tstep) })
    G.on(node, 'click', '[data-tback]', () => show(null))
    G.on(node, 'click', '[data-tcat]', (btn) => { S.cat = btn.dataset.tcat; S.open = null; G.forget('tpl-grid'); api.render() })
    G.on(node, 'click', '[data-tsrc]', (btn) => { S.src = btn.dataset.tsrc; S.open = null; G.forget('tpl-grid'); api.render() })
    G.on(node, 'input', '[data-tinput="search"]', (input) => {
      S.search = input.value
      S.open = null
      G.forget('tpl-grid')
      const main = node.querySelector('.tg-main')
      main.dataset.keep = 'tpl-grid'
      main.innerHTML = grid()
      main.scrollTop = 0
      node.querySelector('.tg-scroll').innerHTML = cats()
    })
    G.on(node, 'change', '[data-tfile]', async (input) => {
      const item = selected()
      const file = input.files && input.files[0]
      input.value = ''
      if (!item || !file) return
      let small
      try {
        small = await img.resize(await img.fromFile(file), 640, 360, 0.8)
      } catch {
        return G.toast(G.errorText({ error: 'bad_image' }), 'error')
      }
      if (await uploadThumb(item.key, small)) {
        item.thumb = true
        G.toast(t('photo_saved'))
        api.render()
      }
    })
    G.on(node, 'click', '[data-tact]', async (btn) => {
      const act = btn.dataset.tact
      const item = selected()
      if (act === 'new') return saveFlow({})
      if (!item) return
      if (act === 'use') {
        const values = await api.ask(t('tpl_use'), `<p class="lead">${t('tpl_use_text', { label: G.esc(labelOf(item)) })}</p>`, [{ name: 'label', value: labelOf(item), placeholder: t('shell_name_hint') }], t('create'))
        if (!values) return
        const label = (values.label || '').trim() || labelOf(item)
        const result = item.builtin ? await api.call('create', label, item.layout, '') : await tcall('use', item.key, label)
        if (!G.result(result, t('created'))) return
        api.M.view = 'shells'
        return api.refresh(result.shell.id)
      }
      if (act === 'code') {
        const result = await G.busy(btn, tcall('export', item.key))
        if (!G.result(result)) return
        const values = await api.ask(t('share_code'), `<p class="lead">${t('share_text')}</p>`, [{ name: 'code', value: result.code, area: true, readonly: true }], t('copy'))
        if (values) G.copyText(result.code)
        return
      }
      if (act === 'photo') {
        await takePhoto(item)
        return api.render()
      }
      if (act === 'link') {
        const current = /^https:/.test(S.thumbs[item.key] || '') ? S.thumbs[item.key] : ''
        const values = await api.ask(t('pic_link_title'), `<p class="lead">${t('pic_link_text')}</p>`, [{ name: 'url', value: current, placeholder: t('pic_link_hint') }], t('save'))
        if (!values) return
        const url = (values.url || '').trim()
        if (!linkOk(url)) return G.toast(G.errorText({ error: 'bad_link' }), 'error')
        const result = await tcall('thumbPart', item.key, 1, 1, url)
        if (!G.result(result, t('pic_saved'))) return
        item.thumb = true
        S.thumbs[item.key] = url
        return api.render()
      }
      if (act === 'clearPhoto') {
        const result = await tcall('thumbPart', item.key, 0, 0, '')
        if (!G.result(result, t('photo_removed'))) return
        item.thumb = false
        S.thumbs[item.key] = false
        return api.render()
      }
      if (act === 'edit') {
        const updated = await editModal(item)
        if (!updated) return
        Object.assign(item, updated)
        return api.render()
      }
      if (act === 'shareCommunity') {
        if (window.Community) return Community.share(api, item)
        return
      }
      if (act === 'delete') {
        const ok = await api.ask(t('tpl_delete'), `<p class="lead">${t('tpl_delete_text', { label: G.esc(item.label) })}</p>`, [], t('delete'))
        if (!ok) return
        const result = await tcall('delete', item.key)
        if (!G.result(result, t('deleted'))) return
        S.list = S.list.filter((entry) => entry.key !== item.key)
        S.sel = S.list[0] ? S.list[0].key : null
        S.open = null
        api.render()
      }
    })
  }

  const shellTool = (s) => `<button class="btn btn-ghost cut" data-tplfrom="${s.id}">${icon('layers')}${t('tpl_save_from_shell')}</button>`

  const bindShellTool = (node, managerApi) => {
    if (managerApi.M.view !== 'shells') return
    G.on(node, 'click', '[data-tplfrom]', async (btn) => {
      api = managerApi
      const s = managerApi.shells().find((entry) => String(entry.id) === btn.dataset.tplfrom)
      await saveFlow({ shell: s ? s.id : null, label: s ? s.label : '' })
      if (S.list && api.M.view === 'shells') {
        api.M.view = 'templates'
        api.render()
      }
    })
  }

  Manager.register({
    id: 'templates',
    icon: 'layers',
    html,
    bind: (node, managerApi) => { bind(node, managerApi); bindShellTool(node, managerApi) },
    escape: () => {
      if (!S.open) return false
      show(null)
      return true
    },
    create: createModal,
    shellTool,
  })

  return {
    CATEGORIES,
    CATEGORY_ICONS,
    img,
    photo,
    tcall,
    uploadThumb,
    reload: (key) => { S.list = null; return load(key) },
    list: () => S.list || [],
    thumbOf,
    select: (key) => { S.sel = key; S.open = key },
    categoryOptions,
    labelOf,
  }
})()
