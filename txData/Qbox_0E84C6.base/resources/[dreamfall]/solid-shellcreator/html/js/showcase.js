window.Showcase = (() => {
  const root = document.documentElement
  const S = { on: false, cursor: null, block: null, x: 0, y: 0, typing: 0 }

  const make = () => {
    if (S.cursor) return
    S.block = document.createElement('div')
    S.block.className = 'scx-block'
    S.cursor = document.createElement('div')
    S.cursor.className = 'scx-cursor'
    S.cursor.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 2.5l15.5 9.2-6.9 1.3 3.9 7.4-3 1.5-3.9-7.4-4.7 5.1z"/></svg><i></i>'
    document.body.appendChild(S.block)
    document.body.appendChild(S.cursor)
  }

  const drop = () => {
    if (S.cursor) S.cursor.remove()
    if (S.block) S.block.remove()
    S.cursor = null
    S.block = null
  }

  const place = (x, y, ms) => {
    if (!S.cursor) return
    S.x = x
    S.y = y
    S.cursor.style.transitionDuration = `${Math.max(0, ms || 0)}ms`
    S.cursor.style.transform = `translate(${x}px, ${y}px)`
  }

  const target = (selector, skip) => [...document.querySelectorAll(selector)].find((el) => {
    const r = el.getBoundingClientRect()
    return r.width > 0 && r.height > 0 && !(skip && el.querySelector(skip))
  }) || null

  const centre = (el) => {
    const r = el.getBoundingClientRect()
    return { x: r.left + r.width * 0.5, y: r.top + r.height * 0.55 }
  }

  const press = (el) => {
    if (S.cursor) {
      S.cursor.classList.remove('is-press')
      void S.cursor.offsetWidth
      S.cursor.classList.add('is-press')
    }
    if (el) {
      el.classList.add('scx-hit')
      setTimeout(() => el.classList.remove('scx-hit'), 260)
    }
  }

  const type = (el, text, ms) => {
    clearInterval(S.typing)
    el.focus()
    el.value = ''
    el.dispatchEvent(new Event('input', { bubbles: true }))
    let i = 0
    const step = Math.max(30, (ms || 600) / Math.max(1, text.length))
    S.typing = setInterval(() => {
      const input = document.querySelector(el.dataset.fsearch !== undefined ? '[data-fsearch]' : 'input:focus') || el
      i += 1
      input.value = text.slice(0, i)
      input.dispatchEvent(new Event('input', { bubbles: true }))
      if (i >= text.length) {
        clearInterval(S.typing)
        const again = document.querySelector('[data-fsearch]')
        if (again) again.blur()
      }
    }, step)
  }

  const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms))

  const glideClick = async (el, ms) => {
    const c = centre(el)
    place(c.x, c.y, ms)
    await wait(ms + 40)
    const live = el.isConnected ? el : null
    if (!live) return false
    press(live)
    live.click()
    return true
  }

  const pick = async (model, ms, search) => {
    const item = ((G.catalog.furniture || {}).items || []).find((it) => it[0] === model)
    if (!item) return
    let el = search ? null : target(`[data-model="${model}"]`)
    if (!el && !search) {
      const chip = target(`[data-cat="${item[1]}"]`)
      if (chip && !chip.classList.contains('is-on')) {
        await glideClick(chip, ms)
        await wait(260)
      }
      el = target(`[data-model="${model}"]`)
    }
    if (!el) {
      const box = target('[data-fsearch]')
      if (!box) return
      const c = centre(box)
      place(c.x, c.y, ms)
      await wait(ms + 40)
      press(box)
      const words = String(item[2]).toLowerCase()
      type(box, words, 520)
      await wait(700)
      el = target(`[data-model="${model}"]`)
      if (!el) return
    }
    el.scrollIntoView({ block: 'nearest', behavior: 'smooth' })
    await wait(320)
    await glideClick(el, ms)
  }

  const choose = async (selector, value, ms) => {
    const input = document.querySelector(selector)
    const host = input && input.closest('[data-dd]')
    const opener = host && host.querySelector('[data-ddopen]')
    if (!opener) return
    await glideClick(opener, ms)
    await wait(360)
    const opts = [...document.querySelectorAll('.dd-pop .dd-opt:not([hidden]):not(:disabled)')]
    const opt = (value === 'pic' ? opts.find((o) => o.querySelector('img')) : value !== '*' && opts.find((o) => o.dataset.ddv === String(value))) || opts[0]
    if (!opt) return
    opt.scrollIntoView({ block: 'nearest' })
    await wait(220)
    await glideClick(opt, ms)
  }

  const handle = (data) => {
    if (!data || typeof data !== 'object') return
    if (data.mode !== undefined) {
      S.on = !!data.mode
      root.classList.toggle('is-showcase', S.on)
      if (S.on) make()
      else drop()
    }
    if (data.clean !== undefined) root.classList.toggle('is-scclean', !!data.clean)
    if (data.hidden !== undefined && S.cursor) S.cursor.classList.toggle('is-hidden', !!data.hidden)
    if (data.down !== undefined && S.cursor) S.cursor.classList.toggle('is-down', !!data.down)
    if (data.scroll) {
      const el = target(data.scroll)
      if (el) el.scrollIntoView({ block: 'center', behavior: 'smooth' })
    }
    if (data.at) place(data.at.x * window.innerWidth, data.at.y * window.innerHeight, data.ms)
    if (data.to) {
      const el = target(data.to, data.skip)
      if (!el) return
      const c = centre(el)
      place(c.x, c.y, data.ms)
      if (data.click || data.type) {
        setTimeout(() => {
          const live = el.isConnected ? el : target(data.to, data.skip)
          if (!live) return
          press(live)
          if (data.type) type(live, String(data.type), data.typeMs)
          else live.click()
        }, Math.max(0, data.ms || 0) + 40)
      }
    }
    if (data.press) press(null)
    if (data.pick) pick(data.pick, data.ms || 450, !!data.search)
    if (data.dd) choose(data.dd, data.value === undefined ? '*' : data.value, data.ms || 450)
  }

  window.addEventListener('message', (event) => {
    const msg = event.data
    if (msg && msg.action === 'showcase') handle(msg.data)
  })

  return { active: () => S.on }
})()
