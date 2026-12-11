window.Prompt = (() => {
  let current = null

  const answer = (value, cancel) => {
    if (!current) return
    const id = current
    current = null
    G.modal('')
    G.nui('prompt', { id, value, cancel: cancel === true })
  }

  const show = (msg) => {
    current = msg.id
    const data = msg.data || {}
    const node = G.modal(`
      <div class="frame card"><div class="panel">
        <header class="head"><span class="head-copy"><span class="eyebrow">${G.t('brand')}</span><span class="title">${G.esc(data.label || G.t('password'))}</span><span class="sub">${G.t('password_needed')}</span></span><button class="x cut" data-p="cancel">${icon('x')}</button></header>
        <div class="body">
          <label class="field cut">${icon('lock')}<input type="password" data-p="value" autocomplete="off" spellcheck="false" placeholder="${G.t('password')}"></label>
          <div class="actions"><button class="btn btn-ghost cut" data-p="cancel">${G.t('cancel')}</button><button class="btn btn-primary cut" data-p="ok">${icon('door')}${G.t('enter_btn')}</button></div>
        </div>
      </div></div>`)
    const input = node.querySelector('[data-p="value"]')
    setTimeout(() => input.focus(), 30)
    G.on(node, 'click', '[data-p="cancel"]', () => answer(null, true))
    G.on(node, 'click', '[data-p="ok"]', () => answer(input.value))
    input.addEventListener('keydown', (e) => {
      if (e.key === 'Enter') answer(input.value)
      if (e.key === 'Escape') answer(null, true)
    })
  }

  return { show, active: () => current !== null }
})()

;(() => {
  const handlers = {
    catalog: (msg) => G.setCatalog(msg),
    open: (msg) => {
      G.setStrings(msg.strings)
      if (msg.screen === 'manager') Manager.open(msg.data || {})
      if (msg.screen === 'editor') Editor.open(msg.data || {})
    },
    editor: (msg) => Editor.update(msg.data || {}),
    walk: (msg) => Editor.walk(!!(msg.data && msg.data.on)),
    prompt: (msg) => {
      G.setStrings(msg.strings)
      Prompt.show(msg)
    },
    close: () => {
      Editor.releaseKeys()
      Editor.remember()
      G.clear()
    },
  }

  window.addEventListener('message', (event) => {
    const msg = event.data
    if (!msg || typeof msg !== 'object') return
    const fn = handlers[msg.action]
    if (fn) fn(msg)
  })

  window.addEventListener('keydown', (e) => {
    if (window.Showcase && Showcase.active()) return
    if (G.ddKey(e)) return
    if (Prompt.active()) return
    if (G.keyHandler) G.keyHandler(e)
  })

  if (!G.inGame) {
    const which = new URLSearchParams(window.location.search).get('preview')
    if (which) {
      document.documentElement.classList.add('is-preview')
      const script = document.createElement('script')
      script.src = 'preview.js'
      document.body.appendChild(script)
    }
  }
})()
