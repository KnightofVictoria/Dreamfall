const resourceName = typeof GetParentResourceName === 'function'
  ? GetParentResourceName()
  : 'pug-businesscreator';

const appearanceKey = 'pug_business_tablet_ui_settings_v1';
const supportedRadius = new Set(['sharp', 'compact', 'rounded']);
const supportedThemes = new Set(['creator', 'ember', 'mint', 'signal', 'rose']);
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
  job: '',
  label: 'Cash Register',
  items: [],
  discounts: [],
  currency: 'cash',
  cart: new Map(),
  selectedDiscounts: new Set(),
  busy: false,
};

const els = {
  app: document.getElementById('registerApp'),
  shell: document.querySelector('.register-shell'),
  title: document.getElementById('registerTitle'),
  subtitle: document.getElementById('registerSubtitle'),
  close: document.getElementById('registerClose'),
  itemList: document.getElementById('businessItems'),
  cartItems: document.getElementById('cartItems'),
  saleCount: document.getElementById('saleCount'),
  discountOptions: document.getElementById('discountOptions'),
  itemsTotal: document.getElementById('itemsTotal'),
  discountTotal: document.getElementById('discountTotal'),
  manualTotal: document.getElementById('manualTotal'),
  finalTotal: document.getElementById('finalTotal'),
  submit: document.getElementById('submitSale'),
  status: document.getElementById('registerStatus'),
};

function clamp(value, min, max){
  return Math.min(max, Math.max(min, value));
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

function money(value){
  const amount = Number(value || 0);
  return `$${Math.max(0, Math.floor(amount)).toLocaleString('en-US')}`;
}

function normalizeItemImageSrc(image){
  const src = String(image || '').trim();
  if (!src) return '';

  const embeddedUrl = src.match(/^https:\/\/cfx-nui-[^/]+\/.+\/(https?:\/\/.+)$/)
    || src.match(/^nui:\/\/[^/]+\/.+\/(https?:\/\/.+)$/);
  if (embeddedUrl) return embeddedUrl[1];

  const nuiUrl = src.match(/^nui:\/\/([^/]+)\/(.+)$/);
  if (nuiUrl) return `https://cfx-nui-${nuiUrl[1]}/${nuiUrl[2]}`;

  return src;
}

function imageCandidateList(image){
  const input = Array.isArray(image) ? image : [image];
  const seen = new Set();
  const candidates = [];

  input.forEach(value => {
    const src = normalizeItemImageSrc(value);
    if (!src || seen.has(src)) return;
    seen.add(src);
    candidates.push(src);
  });

  return candidates;
}

function handleItemImageError(img){
  if (!img) return;

  let candidates = [];
  try{
    candidates = JSON.parse(img.dataset.fallbacks || '[]');
  } catch (_){
    candidates = [];
  }

  const next = candidates.shift();
  if (next){
    img.dataset.fallbacks = JSON.stringify(candidates);
    img.src = next;
    return;
  }

  img.hidden = true;
}

window.PugBusinessRegisterImageError = handleItemImageError;

function renderItemImage(image, icon = 'fa-box'){
  const candidates = imageCandidateList(image);
  const src = candidates.shift() || '';
  const fallback = `<i class="fa-solid ${escapeHtml(icon)} item-image-fallback" aria-hidden="true"></i>`;
  if (!src) return fallback;
  const fallbacks = escapeHtml(JSON.stringify(candidates));
  return `<img src="${escapeHtml(src)}" alt="" loading="lazy" referrerpolicy="no-referrer" data-fallbacks="${fallbacks}" onerror="window.PugBusinessRegisterImageError(this)">${fallback}`;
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
  els.status.className = `register-status${tone ? ` ${tone}` : ''}`;
}

function setIconText(el, iconClass, text){
  if (!el) return;
  el.innerHTML = `<i class="${iconClass}"></i> ${escapeHtml(text)}`;
}

function applyRegisterTranslations(){
  uiTranslator.applyDocumentLanguage();
  document.title = t('Business Register');
  els.close.setAttribute('aria-label', t('Close'));

  const kicker = document.querySelector('.register-kicker span');
  if (kicker) kicker.textContent = t('Register Sale');

  const paymentLabel = document.querySelector('.checkout-grid .field > span');
  if (paymentLabel) setIconText(paymentLabel, 'fa-solid fa-credit-card', t('Payment'));

  const paymentGroup = document.querySelector('.segmented[aria-label]');
  if (paymentGroup) paymentGroup.setAttribute('aria-label', t('Payment type'));

  const cashButton = document.querySelector('[data-currency="cash"]');
  if (cashButton) setIconText(cashButton, 'fa-solid fa-money-bill', t('Cash'));

  const cardButton = document.querySelector('[data-currency="card"]');
  if (cardButton) setIconText(cardButton, 'fa-solid fa-building-columns', t('Card'));

  const itemsTitle = document.querySelector('.items-panel .panel-head h2 span');
  if (itemsTitle) itemsTitle.textContent = t('Items');

  const saleTitle = document.querySelector('.sale-summary h2 span');
  if (saleTitle) saleTitle.textContent = t('Sale');

  const discountTitle = document.querySelector('.discount-title span');
  if (discountTitle) discountTitle.textContent = t('Discounts');

  const totalsLabels = document.querySelectorAll('.totals-box > div span, .totals-box label span');
  const keys = ['Items', 'Discount', 'Override', 'Final'];
  totalsLabels.forEach((span, index) => {
    if (keys[index]) span.textContent = t(keys[index]);
  });

  if (els.manualTotal) els.manualTotal.placeholder = t('Auto');
  els.submit.innerHTML = `<i class="fa-solid fa-paper-plane"></i> ${escapeHtml(t('Send Sale'))}`;
}

function normalizeTheme(value){
  const theme = String(value || 'creator').toLowerCase();
  return supportedThemes.has(theme) ? theme : 'creator';
}

function loadAppearance(){
  try{
    const raw = JSON.parse(localStorage.getItem(appearanceKey) || '{}');
    const radiusProfile = supportedRadius.has(raw.radiusProfile) ? raw.radiusProfile : 'rounded';
    const opacity = clamp(Number(raw.opacity || 1), 0.45, 1);
    return { radiusProfile, opacity };
  } catch (_){
    return { radiusProfile: 'rounded', opacity: 1 };
  }
}

function applyAppearance(theme){
  if (!els.shell) return;
  const appearance = loadAppearance();
  els.shell.dataset.theme = normalizeTheme(theme);
  els.shell.dataset.radius = appearance.radiusProfile;
  els.shell.style.setProperty('--bt-ui-opacity', String(appearance.opacity));
}

function itemByName(name){
  const key = String(name || '').toLowerCase();
  return state.items.find(item => String(item.item || '').toLowerCase() === key);
}

function cartTotals(){
  let count = 0;
  let subtotal = 0;

  for (const row of state.cart.values()){
    count += row.quantity;
    subtotal += row.quantity * (Number(row.item.price) || 0);
  }

  let discountPercent = 0;
  for (const key of state.selectedDiscounts){
    const discount = state.discounts.find(row => String(row.key) === String(key));
    discountPercent += Number(discount?.percent || 0);
  }
  discountPercent = clamp(discountPercent, 0, 100);

  const discount = Math.floor(subtotal * (discountPercent / 100));
  const autoTotal = Math.max(0, subtotal - discount);
  const manualValue = els.manualTotal.value === '' ? null : Math.max(0, Math.floor(Number(els.manualTotal.value) || 0));
  const final = manualValue === null ? autoTotal : manualValue;

  return { count, subtotal, discount, autoTotal, manualValue, final };
}

function updateSubmitState(){
  const totals = cartTotals();
  els.submit.disabled = state.busy || totals.final <= 0;
}

function renderDiscounts(){
  if (!state.discounts.length){
    els.discountOptions.innerHTML = `<div class="empty-state">${escapeHtml(t('No discounts configured.'))}</div>`;
    return;
  }

  els.discountOptions.innerHTML = state.discounts.map(discount => {
    const key = escapeHtml(discount.key);
    const label = escapeHtml(tl(discount.label || discount.key));
    const icon = escapeHtml(discount.icon || 'fa-solid fa-percent');
    const percent = Math.max(0, Math.floor(Number(discount.percent) || 0));
    const checked = state.selectedDiscounts.has(String(discount.key)) ? 'checked' : '';
    return `
      <label class="discount-option">
        <input type="checkbox" data-discount="${key}" ${checked}>
        <i class="${icon}"></i>
        <span>${label} ${percent}%</span>
      </label>
    `;
  }).join('');
}

function renderItems(){
  if (!state.items.length){
    els.itemList.innerHTML = `<div class="empty-state"><span>${escapeHtml(t('No business items have been configured in the tablet.'))}</span></div>`;
    return;
  }

  els.itemList.innerHTML = state.items.map(item => {
    const key = escapeHtml(item.item);
    const translatedLabel = tl(item.label || item.item);
    const label = escapeHtml(translatedLabel);
    const price = Number(item.price || 0);
    const amount = Math.max(0, Math.floor(Number(item.amount) || 0));
    const available = amount > 0;
    const imageHtml = renderItemImage([item.image].concat(item.imageCandidates || item.image_candidates || []));

    return `
      <div class="item-row ${available ? '' : 'unavailable'}" data-item="${key}">
        <div class="item-img">${imageHtml}</div>
        <div>
          <span class="row-title">${label}</span>
          <span class="row-sub">${escapeHtml(tf('{price} each', { price: money(price) }))}</span>
        </div>
        <div class="item-actions">
          <span class="stock-pill">${amount}x</span>
          <button class="add-btn" type="button" data-add="${key}" ${available ? '' : 'disabled'} aria-label="${escapeHtml(t('Add'))} ${label}">
            <i class="fa-solid fa-plus"></i>
          </button>
        </div>
      </div>
    `;
  }).join('');
}

function renderCart(){
  const rows = [];

  for (const [key, row] of state.cart.entries()){
    const item = row.item;
    const amount = Math.max(0, Math.floor(Number(item.amount) || 0));
    rows.push(`
      <div class="cart-row" style="--row-accent:var(--good)">
        <div>
          <span class="row-title">${escapeHtml(tl(item.label || item.item))}</span>
          <span class="row-sub">${row.quantity} x ${money(item.price)} = ${money(row.quantity * (Number(item.price) || 0))}</span>
        </div>
        <div class="qty-controls">
          <button class="qty-btn" type="button" data-qty="${escapeHtml(key)}" data-delta="-1"><i class="fa-solid fa-minus"></i></button>
          <span class="qty-number">${row.quantity}</span>
          <button class="qty-btn" type="button" data-qty="${escapeHtml(key)}" data-delta="1" ${row.quantity >= amount ? 'disabled' : ''}><i class="fa-solid fa-plus"></i></button>
          <button class="remove-btn" type="button" data-remove="${escapeHtml(key)}"><i class="fa-solid fa-xmark"></i></button>
        </div>
      </div>
    `);
  }

  const totals = cartTotals();
  els.saleCount.textContent = String(totals.count);
  els.itemsTotal.textContent = money(totals.subtotal);
  els.discountTotal.textContent = `-${money(totals.discount)}`;
  els.finalTotal.textContent = money(totals.final);
  els.cartItems.innerHTML = rows.length ? rows.join('') : `<div class="empty-state"><i class="fa-solid fa-receipt"></i><span>${escapeHtml(t('No items selected.'))}</span></div>`;
  updateSubmitState();
}

function addToCart(name){
  if (state.busy) return;
  const item = itemByName(name);
  if (!item) return;

  const amount = Math.max(0, Math.floor(Number(item.amount) || 0));
  if (amount <= 0) return;

  const key = String(item.item);
  const current = state.cart.get(key) || { item, quantity: 0 };
  if (current.quantity >= amount) return;
  current.quantity += 1;
  state.cart.set(key, current);
  renderCart();
}

function changeQty(name, delta){
  const current = state.cart.get(String(name));
  if (!current || state.busy) return;

  const amount = Math.max(0, Math.floor(Number(current.item.amount) || 0));
  current.quantity = clamp(current.quantity + delta, 0, amount);
  if (current.quantity <= 0){
    state.cart.delete(String(name));
  } else {
    state.cart.set(String(name), current);
  }
  renderCart();
}

function openRegister(data){
  const payload = data.payload || data;
  uiTranslator.setConfig(data.uiTranslation || payload.uiTranslation || {});
  applyRegisterTranslations();
  state.open = true;
  state.busy = false;
  state.job = String(payload.job || '');
  state.label = String(payload.label || payload.job || 'Cash Register');
  state.discounts = Array.isArray(payload.discounts) ? payload.discounts : [];
  state.items = Array.isArray(payload.items) ? payload.items.slice().sort((a, b) => {
    const aAvailable = Number(a.amount || 0) > 0;
    const bAvailable = Number(b.amount || 0) > 0;
    if (aAvailable !== bAvailable) return aAvailable ? -1 : 1;
    return String(a.label || a.item || '').localeCompare(String(b.label || b.item || ''));
  }) : [];
  state.currency = 'cash';
  state.cart.clear();
  state.selectedDiscounts.clear();

  els.title.textContent = tl(state.label);
  els.subtitle.textContent = tf('{business} register sale.', { business: state.job || t('Business') });
  els.manualTotal.value = '';
  els.app.hidden = false;
  applyAppearance(payload.theme || 'creator');
  setStatus('', '');

  document.querySelectorAll('[data-currency]').forEach(button => {
    button.classList.toggle('active', button.dataset.currency === state.currency);
  });

  renderDiscounts();
  renderItems();
  renderCart();
}

function closeRegister(){
  state.open = false;
  state.busy = false;
  state.cart.clear();
  state.selectedDiscounts.clear();
  els.app.hidden = true;
  post('BusinessRegisterClose', {});
}

async function submitSale(){
  if (state.busy) return;
  const totals = cartTotals();
  if (totals.final <= 0){
    setStatus('Final total must be above $0.', 'error');
    return;
  }

  state.busy = true;
  updateSubmitState();
  setStatus('Sending sale to register...', '');

  const items = Array.from(state.cart.values()).map(row => ({
    item: row.item.item,
    label: row.item.label,
    quantity: row.quantity,
    price: Number(row.item.price) || 0,
  }));

  const result = await post('BusinessRegisterSubmit', {
    currency: state.currency,
    total: totals.final,
    autoTotal: totals.autoTotal,
    manualTotal: totals.manualValue,
    discounts: Array.from(state.selectedDiscounts),
    items,
  });

  if (!result || result.ok === false){
    state.busy = false;
    setStatus((result && result.message) || 'Unable to send register sale.', 'error');
    renderCart();
  }
}

els.close.addEventListener('click', closeRegister);
els.manualTotal.addEventListener('input', () => {
  els.manualTotal.value = els.manualTotal.value.replace(/[^\d]/g, '');
  renderCart();
});
els.submit.addEventListener('click', submitSale);

document.addEventListener('click', event => {
  const currencyButton = event.target.closest('[data-currency]');
  if (currencyButton){
    state.currency = currencyButton.dataset.currency || 'cash';
    document.querySelectorAll('[data-currency]').forEach(button => button.classList.toggle('active', button === currencyButton));
    return;
  }

  const addButton = event.target.closest('[data-add]');
  if (addButton){
    addToCart(addButton.dataset.add);
    return;
  }

  const qtyButton = event.target.closest('[data-qty]');
  if (qtyButton){
    changeQty(qtyButton.dataset.qty, Number(qtyButton.dataset.delta) || 0);
    return;
  }

  const removeButton = event.target.closest('[data-remove]');
  if (removeButton){
    state.cart.delete(removeButton.dataset.remove);
    renderCart();
  }
});

document.addEventListener('change', event => {
  const checkbox = event.target.closest('[data-discount]');
  if (!checkbox) return;

  const key = String(checkbox.dataset.discount || '');
  if (checkbox.checked){
    state.selectedDiscounts.add(key);
  } else {
    state.selectedDiscounts.delete(key);
  }
  renderCart();
});

document.addEventListener('keydown', event => {
  if (event.key === 'Escape' && state.open){
    closeRegister();
  }
});

window.addEventListener('message', event => {
  const data = event.data || {};
  if (data.type !== 'businessRegister') return;

  if (data.action === 'close'){
    state.open = false;
    els.app.hidden = true;
    return;
  }

  if (data.action === 'open'){
    openRegister(data);
  }
});
