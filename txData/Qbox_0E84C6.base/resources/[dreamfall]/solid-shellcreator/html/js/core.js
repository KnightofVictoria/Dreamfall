window.G = (() => {
  const inGame = typeof window.GetParentResourceName === 'function'
  const resource = inGame ? window.GetParentResourceName() : 'solid-shellcreator'
  let root = document.getElementById('root')
  const layer = document.getElementById('layer')
  const shade = document.getElementById('shade')
  const toasts = document.getElementById('toasts')

  const G = {
    inGame,
    resource,
    root,
    layer,
    mock: null,
    strings: { nui: {}, error: {} },
    catalog: { kit: { colours: [], materials: {}, shapes: [] }, furniture: { categories: [], items: [], doors: [] }, layouts: [] },
    screen: null,
    keyHandler: null,
  }

  G.nui = async (name, body = {}) => {
    if (!inGame) {
      if (G.mock && G.mock[name]) return G.mock[name](body)
      return { ok: true }
    }
    try {
      const response = await fetch(`https://${resource}/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(body),
      })
      return await response.json()
    } catch {
      return { ok: false, error: 'failed' }
    }
  }

  G.setStrings = (strings) => {
    if (!strings) return
    G.strings = { nui: strings.nui || G.strings.nui, error: strings.error || G.strings.error }
  }

  G.setCatalog = (msg) => {
    if (msg.kit) G.catalog.kit = msg.kit
    if (msg.furniture) G.catalog.furniture = msg.furniture
    if (msg.layouts) G.catalog.layouts = msg.layouts
    G.setStrings(msg.strings)
  }

  const fill = (text, params) => String(text).replace(/%\{(\w+)\}/g, (all, key) => (params && params[key] !== undefined ? params[key] : all))

  G.t = (key, params) => {
    const text = G.strings.nui[key]
    return fill(text === undefined ? key : text, params)
  }

  G.errorText = (result) => {
    const key = result && result.error ? result.error : 'failed'
    const text = G.strings.error[key]
    return fill(text === undefined ? key : text, result && result.params)
  }

  G.esc = (value) => String(value === undefined || value === null ? '' : value)
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/'/g, '&#39;')

  G.date = (seconds) => {
    if (!seconds) return ''
    const date = new Date(seconds * 1000)
    const pad = (n) => String(n).padStart(2, '0')
    return `${pad(date.getDate())}.${pad(date.getMonth() + 1)}.${date.getFullYear()} ${pad(date.getHours())}:${pad(date.getMinutes())}`
  }

  G.ago = (seconds) => {
    if (!seconds) return ''
    const diff = Math.max(0, Math.floor(Date.now() / 1000 - seconds))
    if (diff < 60) return G.t('ago_now')
    if (diff < 3600) return G.t('ago_minutes', { n: Math.floor(diff / 60) })
    if (diff < 86400) return G.t('ago_hours', { n: Math.floor(diff / 3600) })
    return G.t('ago_days', { n: Math.floor(diff / 86400) })
  }

  G.num = (value, digits = 2) => (Number(value) || 0).toFixed(digits).replace(/\.?0+$/, '') || '0'

  G.toast = (text, kind = 'ok') => {
    const node = document.createElement('div')
    node.className = `toast cut${kind === 'error' ? ' is-error' : ''}`
    node.innerHTML = `${icon(kind === 'error' ? 'alert' : 'check')}<span>${G.esc(text)}</span>`
    toasts.appendChild(node)
    setTimeout(() => node.remove(), 3600)
  }

  G.result = (result, success) => {
    if (result && result.ok) {
      if (success) G.toast(success)
      return true
    }
    G.toast(G.errorText(result), 'error')
    return false
  }

  G.shade = (mode) => {
    shade.hidden = !mode
    shade.classList.toggle('is-center', mode === 'center')
  }

  const fresh = () => {
    const next = root.cloneNode(false)
    root.replaceWith(next)
    root = next
    G.root = next
    return next
  }

  let mounted = null
  let settle = 0
  const kept = {}

  const keep = () => {
    root.querySelectorAll('[data-keep]').forEach((el) => { kept[el.dataset.keep] = el.scrollTop })
  }

  G.restore = (node) => {
    node.querySelectorAll('[data-keep]').forEach((el) => {
      const top = kept[el.dataset.keep]
      if (top) el.scrollTop = top
    })
  }

  G.forget = (key) => { delete kept[key] }

  G.mount = (html) => {
    keep()
    const node = fresh()
    const same = mounted !== null && mounted === G.screen
    mounted = G.screen
    clearTimeout(settle)
    node.classList.toggle('is-steady', same)
    if (!same) settle = setTimeout(() => node.classList.add('is-steady'), 800)
    node.innerHTML = html
    G.restore(node)
    return node
  }

  const dd = { pop: null, host: null, active: -1, frame: 0, natural: 0, hooks: [] }

  const ddFace = (o, placeholder) => {
    if (!o) return `<span class="dd-copy"><b class="dd-none">${G.esc(placeholder || '')}</b></span>`
    const lead = o.pic ? `<span class="dd-pic">${o.pic}</span>` : o.icon ? `<span class="dd-ic">${icon(o.icon)}</span>` : ''
    return `${lead}<span class="dd-copy"><b>${G.esc(o.label)}</b>${o.sub ? `<small>${G.esc(o.sub)}</small>` : ''}</span>`
  }

  G.select = (attrs, value, options, opts = {}) => {
    const list = options || []
    const current = list.find((o) => String(o.value) === String(value))
    const shown = current ? current.value : (value === undefined || value === null ? '' : value)
    const search = opts.search !== undefined ? opts.search : list.length > 9
    return `<div class="dd${opts.cls ? ` ${opts.cls}` : ''}" data-dd${search ? ' data-ddsearch' : ''}${opts.width ? ` data-ddw="${opts.width}"` : ''}><input type="hidden" ${attrs} value="${G.esc(shown)}"><button type="button" class="dd-btn field cut" data-ddopen>${ddFace(current, opts.placeholder)}${icon('chevron', 'dd-chev')}</button><template>${list.map((o) => `<button type="button" class="dd-opt cut" data-ddv="${G.esc(o.value)}" data-ddt="${G.esc(`${o.label} ${o.sub || ''}`.toLowerCase())}"${o.disabled ? ' disabled' : ''}>${ddFace(o)}</button>`).join('')}</template></div>`
  }

  const ddClose = () => {
    cancelAnimationFrame(dd.frame)
    if (dd.pop) dd.pop.remove()
    if (dd.host) dd.host.classList.remove('is-open')
    dd.pop = null
    dd.host = null
    dd.active = -1
  }

  const ddPlace = () => {
    if (!dd.pop) return
    if (!dd.host || !dd.host.isConnected) return ddClose()
    const r = dd.host.querySelector('[data-ddopen]').getBoundingClientRect()
    if (!r.width) return ddClose()
    const rem = parseFloat(getComputedStyle(document.documentElement).fontSize) || 10
    const width = Math.min(window.innerWidth - 16, Math.max(r.width, (Number(dd.host.dataset.ddw) || 0) * rem))
    const left = Math.max(8, Math.min(r.left, window.innerWidth - width - 8))
    const below = window.innerHeight - r.bottom - 12
    const above = r.top - 12
    const want = Math.min(dd.natural, 52 * rem)
    const down = below >= want || below >= above
    const height = Math.min(want, down ? below : above)
    dd.pop.style.left = `${left}px`
    dd.pop.style.width = `${width}px`
    dd.pop.style.maxHeight = `${height}px`
    dd.pop.style.top = `${down ? r.bottom + 4 : r.top - 4 - height}px`
    dd.pop.classList.toggle('is-up', !down)
  }

  const ddLoop = () => {
    ddPlace()
    if (dd.pop) dd.frame = requestAnimationFrame(ddLoop)
  }

  const ddMark = () => {
    if (!dd.pop) return
    const opts = [...dd.pop.querySelectorAll('.dd-opt:not([hidden])')]
    opts.forEach((o, i) => o.classList.toggle('is-hot', i === dd.active))
    if (opts[dd.active]) opts[dd.active].scrollIntoView({ block: 'nearest' })
  }

  const ddOpen = (host) => {
    ddClose()
    const input = host.querySelector('input[type="hidden"]')
    const tpl = host.querySelector('template')
    if (!input || !tpl) return
    const pop = document.createElement('div')
    pop.className = ['dd-pop', 'cut'].concat([...host.classList].filter((name) => name !== 'dd' && name !== 'is-open')).join(' ')
    const searching = host.dataset.ddsearch !== undefined
    pop.innerHTML = `${searching ? `<label class="search cut dd-find">${icon('search')}<input data-ddfind placeholder="${G.esc(G.t('dd_search'))}" autocomplete="off" spellcheck="false"></label>` : ''}<div class="dd-list">${tpl.innerHTML}</div>`
    const opts = [...pop.querySelectorAll('.dd-opt')]
    opts.forEach((o, i) => {
      const on = o.dataset.ddv === input.value
      o.classList.toggle('is-on', on)
      if (on) dd.active = i
    })
    document.body.appendChild(pop)
    dd.pop = pop
    dd.host = host
    host.classList.add('is-open')
    dd.natural = pop.scrollHeight
    ddPlace()
    ddMark()
    dd.hooks.forEach((fn) => fn(pop))
    const find = pop.querySelector('[data-ddfind]')
    if (find) {
      find.addEventListener('input', () => {
        const query = find.value.trim().toLowerCase()
        pop.querySelectorAll('.dd-opt').forEach((o) => { o.hidden = !!query && !o.dataset.ddt.includes(query) })
        dd.active = 0
        ddMark()
      })
      setTimeout(() => find.focus(), 0)
    }
    dd.frame = requestAnimationFrame(ddLoop)
  }

  const ddPick = (value) => {
    const host = dd.host
    const opt = dd.pop && [...dd.pop.querySelectorAll('.dd-opt')].find((o) => o.dataset.ddv === value)
    ddClose()
    if (!host || !opt) return
    const input = host.querySelector('input[type="hidden"]')
    host.querySelector('[data-ddopen]').innerHTML = `${opt.innerHTML}${icon('chevron', 'dd-chev')}`
    if (input.value === value) return
    input.value = value
    input.dispatchEvent(new Event('change', { bubbles: true }))
  }

  G.ddHook = (fn) => { dd.hooks.push(fn) }

  G.ddKey = (e) => {
    if (!dd.pop) return false
    const opts = [...dd.pop.querySelectorAll('.dd-opt:not([hidden]):not(:disabled)')]
    const all = [...dd.pop.querySelectorAll('.dd-opt:not([hidden])')]
    if (e.key === 'Escape') {
      e.preventDefault()
      ddClose()
    } else if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
      e.preventDefault()
      const at = Math.max(-1, opts.indexOf(all[dd.active]))
      const next = opts[Math.max(0, Math.min(opts.length - 1, at + (e.key === 'ArrowDown' ? 1 : -1)))]
      dd.active = all.indexOf(next)
      ddMark()
    } else if (e.key === 'Enter') {
      e.preventDefault()
      if (all[dd.active] && !all[dd.active].disabled) ddPick(all[dd.active].dataset.ddv)
    }
    return true
  }

  G.ddClose = ddClose

  document.addEventListener('click', (e) => {
    const opener = e.target.closest('[data-ddopen]')
    if (opener) {
      e.preventDefault()
      const host = opener.closest('[data-dd]')
      if (dd.host === host) ddClose()
      else ddOpen(host)
      return
    }
    const opt = e.target.closest('.dd-opt')
    if (opt && dd.pop && dd.pop.contains(opt)) {
      if (!opt.disabled) ddPick(opt.dataset.ddv)
    }
  })

  document.addEventListener('pointerdown', (e) => {
    if (!dd.pop || dd.pop.contains(e.target) || (dd.host && dd.host.contains(e.target))) return
    ddClose()
  }, true)

  window.addEventListener('resize', ddClose)

  G.modal = (html) => {
    ddClose()
    layer.innerHTML = html ? `<div class="modal">${html}</div>` : ''
    const node = layer.firstElementChild
    if (node) setTimeout(() => node.classList.add('is-steady'), 800)
    return node
  }

  G.clear = () => {
    ddClose()
    keep()
    clearTimeout(settle)
    mounted = null
    fresh().classList.remove('is-steady')
    G.modal('')
    G.shade(false)
    G.screen = null
    G.keyHandler = null
  }

  G.on = (node, event, selector, fn) => {
    node.addEventListener(event, (e) => {
      const target = e.target.closest(selector)
      if (target && node.contains(target)) fn(target, e)
    })
  }

  G.busy = (button, promise) => {
    if (button) button.disabled = true
    return Promise.resolve(promise).finally(() => {
      if (button && button.isConnected) button.disabled = false
    })
  }

  G.copyText = (text) => {
    const area = document.createElement('textarea')
    area.value = text
    area.style.position = 'fixed'
    area.style.opacity = '0'
    document.body.appendChild(area)
    area.select()
    let ok = false
    try { ok = document.execCommand('copy') } catch { ok = false }
    area.remove()
    G.toast(ok ? G.t('copied') : G.t('copy_manual'), ok ? 'ok' : 'error')
    return ok
  }

  G.typing = () => {
    const active = document.activeElement
    return !!active && (active.tagName === 'INPUT' || active.tagName === 'TEXTAREA' || active.tagName === 'SELECT' || active.isContentEditable)
  }

  G.material = (kind, id) => ((G.catalog.kit.materials || {})[kind] || []).find((m) => m.id === id)

  G.colour = (index) => (G.catalog.kit.colours || [])[Number(index) || 0] || '#e9e6e1'

  G.swatch = (kind, id, tint) => {
    const mat = G.material(kind, id)
    if (mat && mat.tint && Number(tint) > 0) return G.colour(tint)
    return (mat && mat.swatch) || (mat && mat.tint ? G.colour(tint) : '#8f8a99')
  }

  G.matThumb = (kind, id, tint, extra = '') => {
    const mat = G.material(kind, id) || { id, label: id }
    const colour = Number(tint) > 0 ? G.colour(tint) : null
    const bg = mat.swatch || colour || '#8f8a99'
    const img = mat.thumb ? `<img src="${G.esc(mat.thumb)}" alt="" onerror="this.remove()">` : ''
    const tinted = colour ? `<i style="background:${colour}"></i>` : ''
    return `<span class="mat ${extra}" style="background:${bg}">${img}${tinted}</span>`
  }

  G.thumb = (key) => ((G.catalog.kit.thumbs || {})[key]) || null

  return G
})()
