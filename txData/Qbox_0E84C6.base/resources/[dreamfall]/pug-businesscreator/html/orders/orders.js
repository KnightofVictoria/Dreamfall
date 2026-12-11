const resourceName = typeof GetParentResourceName === 'function'
  ? GetParentResourceName()
  : 'pug-businesscreator';

const appearanceKey = 'pug_business_tablet_ui_settings_v1';
const supportedThemes = new Set(['creator', 'ember', 'mint', 'signal', 'rose']);
const supportedRadius = new Set(['sharp', 'compact', 'rounded']);
const uiTranslator = window.PugUiTranslator?.create?.() || {
  setConfig(){},
  applyDocumentLanguage(){},
  t: value => String(value ?? ''),
  format(key, vars){
    return String(key ?? '').replace(/\{([a-zA-Z0-9_]+)\}/g, (_, name) => (
      Object.prototype.hasOwnProperty.call(vars || {}, name) ? String(vars[name]) : `{${name}}`
    ));
  },
  label: value => String(value ?? ''),
};

const state = {
  open: false,
  business: '',
  theme: 'creator',
  mode: 'supply',
  entryIndex: null,
  target: null,
  stationName: 'Orders',
  items: [],
  cart: new Map(),
  checkoutBusy: false,
};

const els = {
  app: document.getElementById('ordersApp'),
  shell: document.querySelector('.orders-shell'),
  title: document.getElementById('ordersTitle'),
  subtitle: document.getElementById('ordersSubtitle'),
  kickerText: document.getElementById('ordersKickerText'),
  itemList: document.getElementById('orderItems'),
  cartItems: document.getElementById('cartItems'),
  cartDrop: document.getElementById('cartDropZone'),
  cartHint: document.getElementById('cartHint'),
  cartCount: document.getElementById('cartCount'),
  cartTotal: document.getElementById('cartTotal'),
  noteWrap: document.getElementById('orderNoteWrap'),
  note: document.getElementById('orderNote'),
  checkout: document.getElementById('checkoutBtn'),
  close: document.getElementById('ordersClose'),
  status: document.getElementById('ordersStatus'),
};

function clamp(value, min, max){
  return Math.min(max, Math.max(min, value));
}

function normalizeTheme(value){
  const theme = String(value || 'creator').toLowerCase();
  return supportedThemes.has(theme) ? theme : 'creator';
}

function loadTabletAppearance(){
  try{
    const raw = JSON.parse(localStorage.getItem(appearanceKey) || '{}');
    const radiusProfile = supportedRadius.has(raw.radiusProfile) ? raw.radiusProfile : 'rounded';
    const opacity = clamp(Number(raw.opacity || 1), 0.45, 1);
    return { radiusProfile, opacity };
  } catch (_){
    return { radiusProfile: 'rounded', opacity: 1 };
  }
}

function applyTabletAppearance(theme){
  if (!els.shell) return;
  const appearance = loadTabletAppearance();
  els.shell.dataset.theme = normalizeTheme(theme);
  els.shell.dataset.radius = appearance.radiusProfile;
  els.shell.style.setProperty('--bt-ui-opacity', String(appearance.opacity));
}

function accentStyle(kind){
  if (kind === 'cart') return '--row-accent:var(--orders-cart-accent);--row-accent-rgb:var(--orders-cart-accent-rgb);';
  return '--row-accent:var(--orders-items-accent);--row-accent-rgb:var(--orders-items-accent-rgb);';
}

function money(value){
  const amount = Number(value || 0);
  return `$${amount.toLocaleString('en-US')}`;
}

function escapeHtml(value){
  return String(value ?? '').replace(/[&<>"']/g, ch => ({
    '&':'&amp;',
    '<':'&lt;',
    '>':'&gt;',
    '"':'&quot;',
    "'":'&#39;',
  }[ch]));
}

function post(name, payload = {}){
  return fetch(`https://${resourceName}/${name}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(payload),
  }).then(resp => resp.json().catch(() => ({}))).catch(() => ({}));
}

function t(key){
  return uiTranslator.t(key);
}

function tf(key, vars){
  return uiTranslator.format(key, vars);
}

function tl(value){
  return uiTranslator.label(value);
}

function setStatus(text, tone){
  els.status.textContent = text ? t(text) : '';
  els.status.className = `orders-status${tone ? ` ${tone}` : ''}`;
}

function setIconText(el, iconClass, text){
  if (!el) return;
  el.innerHTML = `<i class="${iconClass}"></i> ${escapeHtml(text)}`;
}

function priceForAmountHtml(price, amount){
  const token = '__PRICE__';
  return escapeHtml(tf('{price} for {amount}', { price: token, amount }))
    .replace(token, `<span class="price">${escapeHtml(money(price))}</span>`);
}

function applyOrderTranslations(){
  uiTranslator.applyDocumentLanguage();
  document.title = t('Business Orders');
  els.close.setAttribute('aria-label', t('Close'));
  const cartTitle = document.querySelector('.cart-panel .panel-head h2 span');
  if (cartTitle) cartTitle.textContent = t('Cart');
  const totalLabel = document.querySelector('.cart-footer span');
  if (totalLabel) setIconText(totalLabel, 'fa-solid fa-wallet', t('Total'));
  const itemTitle = document.querySelector('.items-panel .panel-head h2 span');
  if (itemTitle) itemTitle.textContent = t('Items');
  const itemHint = document.querySelector('.items-panel .panel-head p');
  if (itemHint) itemHint.textContent = t('Available order items.');
  const noteLabel = document.querySelector('label[for="orderNote"]');
  if (noteLabel) noteLabel.textContent = t('Order Notes');
  if (els.note) els.note.placeholder = t('Name, phone, pickup details, or RP notes');
}

function closeOrders(){
  state.open = false;
  state.cart.clear();
  state.checkoutBusy = false;
  els.app.hidden = true;
  post('BusinessOrdersClose', {});
}

function itemByName(name){
  const key = String(name || '').toLowerCase();
  return state.items.find(item => String(item.item || '').toLowerCase() === key);
}

function addToCart(name){
  const item = itemByName(name);
  if (!item || state.checkoutBusy) return;

  const key = String(item.item);
  const current = state.cart.get(key) || { item, quantity: 0 };
  current.quantity += 1;
  state.cart.set(key, current);
  renderCart();
}

function changeQty(name, delta){
  const current = state.cart.get(name);
  if (!current || state.checkoutBusy) return;
  current.quantity += delta;
  if (current.quantity <= 0){
    state.cart.delete(name);
  } else {
    state.cart.set(name, current);
  }
  renderCart();
}

function renderItems(){
  if (!state.items.length){
    els.itemList.innerHTML = `<div class="empty-state">${escapeHtml(t('No order items have been configured.'))}</div>`;
    return;
  }

  els.itemList.innerHTML = state.items.map(item => {
    const key = escapeHtml(item.item);
    const translatedLabel = tl(item.label || item.item);
    const label = escapeHtml(translatedLabel);
    const amount = Number(item.amount || 1);
    const price = Number(item.price || 0);
    const image = item.image ? `<img src="${escapeHtml(item.image)}" alt="" onerror="this.remove()">` : '<i class="fa-solid fa-box"></i>';
    const priceLabel = priceForAmountHtml(price, amount);

    return `
      <article class="item-card" draggable="true" data-item="${key}" style="${accentStyle('items')}">
        <div class="item-img">${image}</div>
        <div>
          <div class="item-title">${label}</div>
          <div class="item-meta">${priceLabel}</div>
        </div>
        <button class="add-btn" type="button" data-add="${key}" title="${escapeHtml(t('Add'))} ${label}">
          <i class="fa-solid fa-plus"></i>
        </button>
      </article>
    `;
  }).join('');
}

function renderCart(){
  let count = 0;
  let total = 0;
  const rows = [];

  for (const [name, row] of state.cart.entries()){
    const qty = Number(row.quantity || 0);
    const item = row.item || {};
    const price = Number(item.price || 0);
    const amount = Number(item.amount || 1);
    count += qty;
    total += price * qty;

    rows.push(`
      <div class="cart-row" style="${accentStyle('cart')}">
        <div>
          <div class="cart-row-title">${escapeHtml(tl(item.label || item.item))}</div>
          <div class="cart-row-sub">${escapeHtml(tf('{qty} orders - {items} items - {total}', { qty, items: amount * qty, total: money(price * qty) }))}</div>
        </div>
        <div class="cart-controls">
          <button class="qty-btn" type="button" data-dec="${escapeHtml(name)}"><i class="fa-solid fa-minus"></i></button>
          <strong>${qty}</strong>
          <button class="qty-btn" type="button" data-inc="${escapeHtml(name)}"><i class="fa-solid fa-plus"></i></button>
          <button class="remove-btn" type="button" data-remove="${escapeHtml(name)}"><i class="fa-solid fa-trash"></i></button>
        </div>
      </div>
    `);
  }

  els.cartCount.textContent = String(count);
  els.cartTotal.textContent = money(total);
  els.checkout.disabled = count < 1 || state.checkoutBusy;
  els.cartItems.innerHTML = rows.length ? rows.join('') : `<div class="empty-state"><i class="fa-solid fa-box-open"></i><span>${escapeHtml(t('Your cart is empty.'))}</span></div>`;
}

function openOrders(data){
  uiTranslator.setConfig(data.uiTranslation || {});
  applyOrderTranslations();
  state.open = true;
  state.business = String(data.business || data.job || '');
  state.theme = normalizeTheme(data.theme);
  state.mode = String(data.mode || '').toLowerCase() === 'customer' ? 'customer' : 'supply';
  state.entryIndex = data.entryIndex || null;
  state.target = data.target || null;
  state.stationName = String(data.stationName || data.businessLabel || 'Orders');
  state.items = Array.isArray(data.items) ? data.items : [];
  state.cart.clear();
  state.checkoutBusy = false;

  applyTabletAppearance(state.theme);
  els.title.textContent = tl(state.stationName);
  els.kickerText.textContent = state.mode === 'customer' ? t('Customer Order Request') : t('Business Account Checkout');
  els.subtitle.textContent = state.mode === 'customer'
    ? tf('{business} order requests are sent to staff.', { business: state.business || t('Business') })
    : tf('{business} orders use the business account.', { business: state.business || t('Business') });
  els.cartHint.textContent = state.mode === 'customer' ? t('Items requested by the customer.') : t('Selected order items.');
  els.checkout.innerHTML = state.mode === 'customer'
    ? `<i class="fa-solid fa-paper-plane"></i> ${escapeHtml(t('Submit Order'))}`
    : `<i class="fa-solid fa-check"></i> ${escapeHtml(t('Checkout'))}`;
  if (els.noteWrap) els.noteWrap.hidden = state.mode !== 'customer';
  if (els.note) els.note.value = '';
  els.app.hidden = false;
  setStatus('', '');
  renderItems();
  renderCart();
}

async function checkout(){
  if (state.checkoutBusy || state.cart.size < 1) return;

  state.checkoutBusy = true;
  els.checkout.disabled = true;
  setStatus(state.mode === 'customer' ? 'Submitting order request...' : 'Checking business funds...', '');

  const cart = Array.from(state.cart.values()).map(row => ({
    item: row.item.item,
    quantity: row.quantity,
  }));

  const result = await post(state.mode === 'customer' ? 'BusinessCustomerOrdersSubmit' : 'BusinessOrdersCheckout', {
    business: state.business,
    entryIndex: state.entryIndex,
    target: state.target,
    cart,
    note: state.mode === 'customer' ? String(els.note?.value || '').trim() : '',
  });

  if (result && result.ok){
    setStatus(result.message || (state.mode === 'customer' ? 'Order submitted.' : 'Order placed. Grab it from the pickup box.'), 'success');
    state.cart.clear();
    renderCart();
    setTimeout(() => {
      els.app.hidden = true;
    }, 700);
  } else {
    state.checkoutBusy = false;
    setStatus((result && result.message) || 'Unable to place this order.', 'error');
    renderCart();
  }
}

els.close.addEventListener('click', closeOrders);
els.checkout.addEventListener('click', checkout);

els.itemList.addEventListener('click', event => {
  const btn = event.target.closest('[data-add]');
  if (btn) addToCart(btn.dataset.add);
});

els.itemList.addEventListener('dragstart', event => {
  const card = event.target.closest('[data-item]');
  if (!card) return;
  event.dataTransfer.setData('text/plain', card.dataset.item);
  event.dataTransfer.effectAllowed = 'copy';
});

els.cartDrop.addEventListener('dragover', event => {
  event.preventDefault();
  els.cartDrop.classList.add('drag-over');
});

els.cartDrop.addEventListener('dragleave', event => {
  if (!els.cartDrop.contains(event.relatedTarget)){
    els.cartDrop.classList.remove('drag-over');
  }
});

els.cartDrop.addEventListener('drop', event => {
  event.preventDefault();
  els.cartDrop.classList.remove('drag-over');
  addToCart(event.dataTransfer.getData('text/plain'));
});

els.cartItems.addEventListener('click', event => {
  const inc = event.target.closest('[data-inc]');
  const dec = event.target.closest('[data-dec]');
  const remove = event.target.closest('[data-remove]');

  if (inc) changeQty(inc.dataset.inc, 1);
  if (dec) changeQty(dec.dataset.dec, -1);
  if (remove){
    state.cart.delete(remove.dataset.remove);
    renderCart();
  }
});

window.addEventListener('keydown', event => {
  if (event.key === 'Escape' && state.open) closeOrders();
});

window.addEventListener('message', event => {
  const data = event.data || {};
  if (data.type !== 'businessOrders') return;

  if (data.action === 'close'){
    state.open = false;
    els.app.hidden = true;
    return;
  }

  if (data.action === 'open'){
    openOrders(data);
  }
});
