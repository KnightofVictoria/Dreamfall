window.Community = (() => {
  const t = (key, params) => G.t(key, params)
  const SORTS = ['new', 'rating', 'downloads']
  const SORT_ICONS = { new: 'clock', rating: 'star', downloads: 'download' }
  const C = { query: '', category: 'all', sort: 'new', page: 1, mine: false, data: null, loading: false, error: null, identity: null }
  const ccall = (operation, payload = {}) => G.nui('community', Object.assign({ operation }, payload))
  let api = null
  let searchTimer = null

  const unwrap = (result) => {
    if (result && result.ok) return result.data
    G.toast(G.errorText(result), 'error')
    return null
  }

  const stars = (value, interactive, mine) => `<span class="cm-stars${interactive ? ' is-live' : ''}">${[1, 2, 3, 4, 5].map((n) => `<${interactive ? 'button' : 'i'} class="cm-star${n <= Math.round(value) ? ' is-on' : ''}${mine && n <= mine ? ' is-mine' : ''}" ${interactive ? `data-rate="${n}" title="${n}"` : ''}>${icon('star')}</${interactive ? 'button' : 'i'}>`).join('')}</span>`

  const load = async () => {
    C.loading = true
    C.error = null
    if (api && api.M.view === 'community') api.render()
    const result = await ccall('browse', { query: C.query, category: C.category, sort: C.sort, page: C.page, mine: C.mine })
    C.loading = false
    if (result && result.ok) {
      C.data = result.data
    } else {
      C.error = G.errorText(result)
      C.data = C.data || { items: [], total: 0, page: 1, pages: 1 }
    }
    if (api && api.M.view === 'community') api.render()
  }

  const card = (item, i) => `
    <button class="tg-card cm-card cut" data-cpost="${G.esc(item.id)}" style="animation-delay:${Math.min(i, 12) * 25}ms">
      <span class="tg-card-pic"><span class="tp-pic is-wide">${item.images && item.images[0] ? `<img src="${G.esc(item.images[0])}" alt="" loading="lazy" onerror="this.remove()">` : icon('globe')}</span><span class="tg-badge tag cut">${icon(Templates.CATEGORY_ICONS[item.category] || 'square')}${t(`category_${item.category}`)}</span>${item.mine ? `<span class="tag tag-here cut cm-mine">${t('cm_mine_tag')}</span>` : ''}</span>
      <span class="tg-copy">
        <b>${G.esc(item.title)}</b>
        <small><span>${t('cm_by', { author: G.esc(item.author), server: G.esc(item.server) })}</span></small>
        <span class="cm-meta">${stars(item.rating)}<em>${item.ratings ? G.num(item.rating, 1) : '-'}</em><i class="sep"></i>${icon('download')}<em>${item.downloads}</em><i class="sep"></i>${icon('eye')}<em>${item.views}</em></span>
      </span>
    </button>`

  const html = (managerApi) => {
    api = managerApi
    if (!C.identity) {
      C.identity = { pending: true }
      ccall('identity').then((result) => { C.identity = result && result.ok ? result.data : {} })
    }
    if (!C.data && !C.loading) setTimeout(load, 0)
    const data = C.data || { items: [], total: 0, page: 1, pages: 1 }
    const title = C.category === 'all' ? t('cm_title') : t(`category_${C.category}`)
    return `
      <div class="tg cm-view">
        <aside class="tg-side">
          <label class="search cut">${icon('search')}<input data-cinput="query" placeholder="${t('cm_search')}" value="${G.esc(C.query)}" autocomplete="off" spellcheck="false"></label>
          <button class="btn btn-primary cut tg-new" data-cact="share">${icon('upload')}${t('cm_share')}</button>
          <div class="tg-scroll" data-keep="cm-side">
            <div class="tg-label">${t('tpl_categories')}</div>
            <div class="tg-cats">${['all'].concat(Templates.CATEGORIES).map((id) => `<button class="tg-cat cut${C.category === id ? ' is-on' : ''}" data-ccat="${id}">${icon(id === 'all' ? 'grid4' : Templates.CATEGORY_ICONS[id] || 'square')}<span>${id === 'all' ? t('tpl_all') : t(`category_${id}`)}</span></button>`).join('')}</div>
            <div class="tg-label">${t('cm_sort')}</div>
            <div class="tg-cats">${SORTS.map((id) => `<button class="tg-cat cut${C.sort === id ? ' is-on' : ''}" data-csort="${id}">${icon(SORT_ICONS[id])}<span>${t(`cm_sort_${id}`)}</span></button>`).join('')}</div>
            <div class="tg-label">${t('cm_show')}</div>
            <div class="tg-cats"><button class="tg-cat cut${C.mine ? '' : ' is-on'}" data-cmine="0">${icon('globe')}<span>${t('cm_everyone')}</span></button><button class="tg-cat cut${C.mine ? ' is-on' : ''}" data-cmine="1">${icon('user')}<span>${t('cm_mine')}</span></button></div>
          </div>
        </aside>
        <div class="tg-main" data-keep="cm-grid">
          <div class="tg-head"><span class="vic hex">${icon(C.category === 'all' ? 'globe' : Templates.CATEGORY_ICONS[C.category] || 'square')}</span><div><h2>${title}</h2><small>${C.data ? t('cm_count', { n: data.total }) : t('cm_lead')}</small></div></div>
          ${C.error ? `<div class="notice cut">${icon('alert')}<span>${G.esc(C.error)}</span><button class="btn btn-ghost btn-sm cut" data-cact="retry" style="margin-left:auto">${icon('rotate')}${t('cm_retry')}</button></div>` : ''}
          ${C.loading && !C.data ? `<div class="empty">${icon('clock')}<b>${t('loading')}</b></div>` : data.items.length ? `<div class="tg-grid">${data.items.map(card).join('')}</div>` : !C.error ? `<div class="empty">${icon('globe')}<b>${t(C.mine ? 'cm_empty_mine' : 'cm_empty')}</b><span>${t('cm_empty_hint')}</span></div>` : ''}
          ${data.pages > 1 ? `<div class="cm-pages"><button class="ibtn cut" data-cpage="-1" ${data.page <= 1 ? 'disabled' : ''}>${icon('prev')}</button><span>${t('cm_page', { page: data.page, pages: data.pages, total: data.total })}</span><button class="ibtn cut" data-cpage="1" ${data.page >= data.pages ? 'disabled' : ''}>${icon('next')}</button></div>` : ''}
        </div>
      </div>`
  }

  const detail = async (id) => {
    const result = await ccall('details', { id })
    const item = unwrap(result)
    if (!item) return
    let shown = 0
    let rating = item.myRating || 0
    const node = G.modal(`<div class="frame card cm-detail"><div class="panel">
      <header class="head"><span class="head-copy"><span class="eyebrow">${t('cm_title')}</span><span class="title">${G.esc(item.title)}</span><span class="sub">${t('cm_by', { author: G.esc(item.author), server: G.esc(item.server) })}</span></span><button class="x cut" data-d="close">${icon('x')}</button></header>
      <div class="body" data-dbody></div></div></div>`)
    const host = node.querySelector('[data-dbody]')
    const draw = () => {
      host.innerHTML = `
        <div class="cm-detail-grid">
          <div class="cm-gallery">
            <div class="cm-main cut">${item.images[shown] ? `<img src="${G.esc(item.images[shown])}" alt="">` : `<span class="tp-pic is-plan is-large">${api.plan(item, 300)}</span>`}</div>
            <div class="cm-thumbs">${item.images.map((src, i) => `<button class="cm-thumb cut${i === shown ? ' is-on' : ''}" data-shot="${i}"><img src="${G.esc(src)}" alt=""></button>`).join('')}<button class="cm-thumb is-plan cut${shown === item.images.length ? ' is-on' : ''}" data-shot="${item.images.length}">${icon('map')}</button></div>
          </div>
          <div class="cm-info">
            <div class="tags tp-tags"><span class="tag cut">${icon(Templates.CATEGORY_ICONS[item.category] || 'square')}${t(`category_${item.category}`)}</span><span class="tag tag-away cut">${G.date(item.created)}</span>${item.mine ? `<span class="tag tag-here cut">${t('cm_mine_tag')}</span>` : ''}</div>
            <p class="lead cm-desc">${G.esc(item.description)}</p>
            <div class="stats cm-stats">
              <div class="stat cut"><span>${t('stat_levels')}</span><b>${item.stats.levels}</b></div>
              <div class="stat cut"><span>${t('stat_area')}</span><b>${item.stats.area}<small>m²</small></b></div>
              <div class="stat cut"><span>${t('stat_props')}</span><b>${item.stats.props}</b></div>
              <div class="stat cut"><span>${t('cm_downloads')}</span><b>${item.downloads}</b></div>
            </div>
            <div class="cm-rate cut"><span class="cm-score"><b>${item.ratings ? G.num(item.rating, 1) : '-'}</b><small>${t('cm_ratings', { n: item.ratings })}</small></span><span class="cm-vote">${item.mine ? `<small class="cm-rate-note">${t('cm_rate_own')}</small>` : `${stars(rating, true, rating)}<small class="cm-rate-note">${rating ? t('cm_rated', { n: rating }) : t('cm_rate_hint')}</small>`}</span></div>
            <div class="actions">
              ${item.mine ? `<button class="btn btn-danger cut" data-d="remove">${icon('trash')}${t('cm_remove')}</button>` : `<button class="btn btn-ghost cut" data-d="report">${icon('flag')}${t('cm_report')}</button>`}
              <button class="btn btn-primary btn-lg cut" data-d="download">${icon('download')}${t('cm_download')}</button>
            </div>
          </div>
        </div>`
    }
    draw()
    G.on(node, 'click', '[data-shot]', (btn) => { shown = Number(btn.dataset.shot); draw() })
    G.on(node, 'click', '[data-d="close"]', () => G.modal(''))
    G.on(node, 'click', '[data-rate]', async (btn) => {
      const value = Number(btn.dataset.rate)
      const updated = unwrap(await ccall('rate', { id: item.id, stars: value }))
      if (!updated) return
      Object.assign(item, updated)
      rating = value
      G.toast(t('cm_rated_toast'))
      draw()
      load()
    })
    G.on(node, 'click', '[data-d="report"]', async () => {
      G.modal('')
      const values = await api.ask(t('cm_report'), `<p class="lead">${t('cm_report_text', { title: G.esc(item.title) })}</p>`, [{ name: 'reason', area: true, placeholder: t('cm_report_hint') }], t('cm_report'))
      if (!values || !values.reason.trim()) return
      if (unwrap(await ccall('report', { id: item.id, reason: values.reason.trim() }))) G.toast(t('cm_reported'))
    })
    G.on(node, 'click', '[data-d="remove"]', async () => {
      G.modal('')
      const ok = await api.ask(t('cm_remove'), `<p class="lead">${t('cm_remove_text', { title: G.esc(item.title) })}</p>`, [], t('cm_remove'))
      if (!ok) return
      if (unwrap(await ccall('remove', { id: item.id }))) {
        G.toast(t('cm_removed'))
        load()
      }
    })
    G.on(node, 'click', '[data-d="download"]', async (btn) => {
      const data = unwrap(await G.busy(btn, ccall('download', { id: item.id })))
      if (!data || !data.template) return
      const key = data.template.key
      if (item.images[0]) {
        try {
          const source = await Templates.img.fromUrl(item.images[0])
          const small = await Templates.img.resize(source, 640, 360, 0.8)
          await Templates.uploadThumb(key, small)
        } catch {
          G.toast(t('cm_thumb_failed'), 'error')
        }
      }
      G.modal('')
      G.toast(t('cm_downloaded', { label: G.esc(data.template.label) }))
      await Templates.reload(key)
      api.show('templates')
    })
  }

  const share = async (managerApi, preset) => {
    api = managerApi
    if (!Templates.list().length) await Templates.reload()
    const saved = Templates.list().filter((item) => !item.builtin)
    if (!C.identity || C.identity.pending) {
      const result = await ccall('identity')
      C.identity = result && result.ok ? result.data : {}
    }
    let pick = preset && !preset.builtin ? preset.key : (saved[0] && saved[0].key)
    const current = () => saved.find((item) => item.key === pick) || null
    const photos = []
    let category = current() ? current().category : 'other'
    const node = G.modal(`<div class="frame card cm-share"><div class="panel">
      <header class="head"><span class="head-copy"><span class="eyebrow">${t('cm_title')}</span><span class="title">${t('cm_share')}</span><span class="sub">${t('cm_share_sub')}</span></span><button class="x cut" data-sh="cancel">${icon('x')}</button></header>
      <div class="body" data-shbody></div></div></div>`)
    const host = node.querySelector('[data-shbody]')
    const values = () => {
      const out = {}
      host.querySelectorAll('[data-shf]').forEach((input) => { out[input.dataset.shf] = input.value })
      return out
    }
    const draw = (keep) => {
      const v = keep || {}
      const item = current()
      if (!saved.length) {
        host.innerHTML = `<div class="notice is-info cut">${icon('layers')}<span>${t('cm_share_none')}</span></div><div class="actions"><button class="btn btn-ghost cut" data-sh="cancel">${t('cancel')}</button></div>`
        return
      }
      host.innerHTML = `
        <div class="grid2">
          <div><span class="label">${t('cm_share_template')}</span>${G.select('data-shf="template"', pick, saved.map((entry) => ({ value: entry.key, label: entry.label, sub: `${t(`category_${entry.category}`)} · ${t('stat_area_short', { n: entry.stats.area })}`, pic: Templates.thumbOf(entry) ? `<img src="${G.esc(Templates.thumbOf(entry))}" alt="" onerror="this.remove()">` : `<span class="tp-pic is-plan">${api.plan(entry, 48)}</span>` })), { cls: 'dd-big' })}</div>
          <div><span class="label">${t('tpl_category')}</span>${G.select('data-shf="category"', category, Templates.categoryOptions())}</div>
        </div>
        <div class="grid2">
          <div><span class="label">${t('cm_share_title')}</span><label class="field cut"><input data-shf="title" maxlength="64" value="${G.esc(v.title !== undefined ? v.title : (item ? item.label : ''))}" autocomplete="off" spellcheck="false"></label></div>
          <div><span class="label">${t('cm_share_author')}</span><label class="field cut"><input data-shf="author" maxlength="64" value="${G.esc(v.author !== undefined ? v.author : (C.identity.author || ''))}" autocomplete="off" spellcheck="false"></label></div>
        </div>
        <span class="label">${t('tpl_description')}<small>${t('cm_share_server', { server: G.esc(C.identity.server || '-') })}</small></span>
        <label class="field cut"><textarea data-shf="description" maxlength="1400" placeholder="${t('cm_share_description_hint')}">${G.esc(v.description !== undefined ? v.description : (item ? item.description || '' : ''))}</textarea></label>
        <span class="label">${t('cm_share_photos')}<small>${t('cm_share_photos_hint')}</small></span>
        <div class="cm-slots">${[0, 1, 2].map((i) => photos[i] ? `<div class="cm-slot cut"><img src="${G.esc(photos[i])}" alt=""><button class="ibtn cut" data-shdel="${i}">${icon('trash')}</button></div>` : i === photos.length ? `<div class="cm-slot is-empty cut">
            <button class="btn btn-ghost btn-sm cut" data-sh="photo">${icon('camera')}${t('photo_take_btn')}</button>
            ${item && Templates.thumbOf(item) ? `<button class="btn btn-ghost btn-sm cut" data-sh="thumb">${icon('image')}${t('cm_use_thumb')}</button>` : ''}
            <label class="btn btn-ghost btn-sm cut">${icon('upload')}${t('cm_choose_file')}<input type="file" accept="image/jpeg,image/png,image/webp" data-shfile hidden></label>
          </div>` : '<div class="cm-slot is-off cut"></div>').join('')}</div>
        <div class="notice is-info cut">${icon('info')}<span>${t('cm_share_rules')}</span></div>
        <div class="actions"><button class="btn btn-ghost cut" data-sh="cancel">${t('cancel')}</button><button class="btn btn-primary btn-lg cut" data-sh="send" ${photos.length ? '' : 'disabled'}>${icon('upload')}${t('cm_share_send')}</button></div>`
    }
    draw()
    const add = async (dataUrl) => {
      if (!dataUrl || photos.length >= 3) return
      try {
        photos.push(await Templates.img.resize(dataUrl, 1280, 720, 0.86))
      } catch {
        G.toast(G.errorText({ error: 'bad_image' }), 'error')
      }
    }
    G.on(node, 'click', '[data-sh="cancel"]', () => G.modal(''))
    G.on(node, 'change', '[data-shf="template"]', (input) => {
      const v = values()
      pick = input.value
      const item = current()
      category = item ? item.category : category
      draw({ author: v.author, description: item ? item.description || '' : '', title: item ? item.label : '' })
    })
    G.on(node, 'change', '[data-shf="category"]', (input) => { category = input.value })
    G.on(node, 'click', '[data-shdel]', (btn) => { const v = values(); photos.splice(Number(btn.dataset.shdel), 1); draw(v) })
    G.on(node, 'change', '[data-shfile]', async (input) => {
      const v = values()
      try {
        await add(await Templates.img.fromFile(input.files[0]))
      } catch {
        G.toast(G.errorText({ error: 'bad_image' }), 'error')
      }
      draw(v)
    })
    G.on(node, 'click', '[data-sh="thumb"]', async () => {
      const v = values()
      const item = current()
      await add(item && Templates.thumbOf(item))
      draw(v)
    })
    G.on(node, 'click', '[data-sh="photo"]', async () => {
      const v = values()
      const item = current()
      if (!item) return
      const html = node.closest('.modal')
      if (html) html.hidden = true
      const shot = await Templates.photo({ source: 'template', key: item.key })
      if (html) html.hidden = false
      await add(shot)
      draw(v)
    })
    G.on(node, 'click', '[data-sh="send"]', async (btn) => {
      const v = values()
      if (!v.description || !v.description.trim()) return G.toast(G.errorText({ error: 'community', params: { reason: t('cm_need_description') } }), 'error')
      btn.disabled = true
      const ids = []
      try {
        for (const dataUrl of photos) {
          const ticket = unwrap(await ccall('uploadTicket'))
          if (!ticket) throw new Error('ticket')
          const response = await fetch(ticket.url, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ image: dataUrl }) })
          const answer = await response.json().catch(() => ({}))
          if (!response.ok || !answer.id) throw new Error(answer.error || t('cm_upload_failed'))
          ids.push(answer.id)
        }
      } catch (error) {
        btn.disabled = false
        if (error && error.message && error.message !== 'ticket') G.toast(error.message, 'error')
        return
      }
      const posted = unwrap(await ccall('share', { template: pick, title: v.title, author: v.author, description: v.description, category, images: ids, requestKey: `${Date.now().toString(36)}${Math.random().toString(36).slice(2, 10)}` }))
      btn.disabled = false
      if (!posted) return
      G.modal('')
      G.toast(t('cm_shared', { title: G.esc(posted.title) }))
      C.mine = true
      C.page = 1
      C.data = null
      api.show('community')
    })
  }

  const bind = (node, managerApi) => {
    api = managerApi
    if (api.M.view !== 'community') return
    G.on(node, 'click', '[data-cpost]', (btn) => detail(btn.dataset.cpost))
    G.on(node, 'click', '[data-csort]', (btn) => { C.sort = btn.dataset.csort; C.page = 1; G.forget('cm-grid'); load() })
    G.on(node, 'click', '[data-ccat]', (btn) => { C.category = btn.dataset.ccat; C.page = 1; G.forget('cm-grid'); load() })
    G.on(node, 'click', '[data-cmine]', (btn) => { C.mine = btn.dataset.cmine === '1'; C.page = 1; G.forget('cm-grid'); load() })
    G.on(node, 'click', '[data-cpage]', (btn) => { C.page = Math.max(1, C.page + Number(btn.dataset.cpage)); G.forget('cm-grid'); load() })
    G.on(node, 'click', '[data-cact]', (btn) => {
      if (btn.dataset.cact === 'share') return share(api, null)
      if (btn.dataset.cact === 'retry') return load()
    })
    G.on(node, 'input', '[data-cinput="query"]', (input) => {
      C.query = input.value
      clearTimeout(searchTimer)
      searchTimer = setTimeout(() => {
        C.page = 1
        load().then(() => {
          const again = document.querySelector('[data-cinput="query"]')
          if (again) {
            again.focus()
            again.setSelectionRange(again.value.length, again.value.length)
          }
        })
      }, 450)
    })
  }

  Manager.register({ id: 'community', icon: 'globe', html, bind })

  return { share, reload: load }
})()
