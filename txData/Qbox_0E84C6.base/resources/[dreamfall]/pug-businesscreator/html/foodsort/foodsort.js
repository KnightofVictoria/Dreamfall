(() => {
  const resourceName = typeof GetParentResourceName === 'function'
    ? GetParentResourceName()
    : 'pug-businesscreator';

  const root = document.getElementById('foodSortRoot');
  const stage = document.getElementById('foodSortStage');
  const falling = document.getElementById('foodSortFalling');
  const binsRoot = document.getElementById('foodSortBins');
  const title = document.getElementById('foodSortTitle');
  const subtitle = document.getElementById('foodSortSubtitle');
  const scoreText = document.getElementById('foodSortScore');
  const livesText = document.getElementById('foodSortLives');
  const bar = document.getElementById('foodSortBar');
  const cancel = document.getElementById('foodSortCancel');

  const fallbackBins = [
    { id:'burger', label:'Burgers', icon:'fa-solid fa-burger', color:'#f97316' },
    { id:'coffee', label:'Coffee', icon:'fa-solid fa-mug-hot', color:'#f59e0b' },
    { id:'drink', label:'Drinks', icon:'fa-solid fa-glass-water', color:'#38bdf8' },
    { id:'pizza', label:'Pizza', icon:'fa-solid fa-pizza-slice', color:'#ef4444' },
    { id:'hotdog', label:'Hotdogs', icon:'fa-solid fa-hotdog', color:'#bef264' },
  ];

  let state = null;
  let raf = 0;
  let spawnTimer = 0;
  let lastTick = 0;
  let dragging = null;

  function postResult(success, reason){
    fetch(`https://${resourceName}/FoodSortAssemblyResult`, {
      method:'POST',
      headers:{ 'Content-Type':'application/json; charset=UTF-8' },
      body:JSON.stringify({ success:success === true, reason:reason || '' }),
    }).catch(() => {});
  }

  function clamp(value, min, max){
    return Math.max(min, Math.min(max, value));
  }

  function stop(sendResult, success, reason){
    if (raf) cancelAnimationFrame(raf);
    raf = 0;
    spawnTimer = 0;
    lastTick = 0;
    dragging = null;
    root.querySelectorAll('.food-sort-token').forEach((token) => token.remove());
    falling.innerHTML = '';
    binsRoot.innerHTML = '';
    root.hidden = true;
    state = null;
    if (sendResult) postResult(success, reason);
  }

  function renderStats(){
    if (!state) return;
    scoreText.textContent = `${state.score}/${state.targetScore}`;
    livesText.textContent = `${state.misses}/${state.lives}`;
    bar.style.width = `${clamp((state.score / state.targetScore) * 100, 0, 100)}%`;
  }

  function renderBins(){
    binsRoot.innerHTML = '';
    state.bins.forEach((bin) => {
      const el = document.createElement('div');
      el.className = 'food-sort-bin';
      el.dataset.binId = bin.id;
      el.style.setProperty('--bin-color', bin.color || '#9de04d');
      el.innerHTML = `<i class="${bin.icon || 'fa-solid fa-utensils'}"></i><span>${bin.label || bin.id}</span>`;
      binsRoot.appendChild(el);
    });
  }

  function spawnToken(){
    if (!state || !state.bins.length) return;
    const bin = state.bins[Math.floor(Math.random() * state.bins.length)];
    const rect = stage.getBoundingClientRect();
    const size = 54;
    const x = Math.random() * Math.max(1, rect.width - size);
    const token = {
      id:`tok_${Date.now()}_${Math.floor(Math.random() * 9999)}`,
      type:bin.id,
      icon:bin.icon,
      color:bin.color,
      label:bin.label,
      x,
      y:-size,
      size,
      held:false,
    };

    const el = document.createElement('div');
    el.className = 'food-sort-token';
    el.dataset.tokenId = token.id;
    el.dataset.foodType = token.type;
    el.style.setProperty('--token-color', token.color || '#9de04d');
    el.style.left = `${token.x}px`;
    el.style.top = `${token.y}px`;
    el.innerHTML = `<i class="${token.icon || 'fa-solid fa-utensils'}"></i>`;
    falling.appendChild(el);
    token.el = el;
    state.tokens.push(token);
  }

  function tokenFromEvent(event){
    const el = event.target.closest('.food-sort-token');
    if (!el || !state) return null;
    return state.tokens.find((token) => token.id === el.dataset.tokenId) || null;
  }

  function pointerPosition(event){
    const rect = stage.getBoundingClientRect();
    return {
      x:event.clientX - rect.left,
      y:event.clientY - rect.top,
    };
  }

  function setBinHot(clientX, clientY){
    document.querySelectorAll('.food-sort-bin.hot').forEach((bin) => bin.classList.remove('hot'));
    const el = document.elementFromPoint(clientX, clientY);
    const bin = el && el.closest ? el.closest('.food-sort-bin') : null;
    if (bin) bin.classList.add('hot');
    return bin;
  }

  function removeToken(token){
    if (!state || !token) return;
    if (token.el && token.el.parentNode) token.el.parentNode.removeChild(token.el);
    state.tokens = state.tokens.filter((candidate) => candidate !== token);
  }

  function fail(reason){
    stop(true, false, reason || 'failed');
  }

  function scoreToken(token){
    removeToken(token);
    state.score += 1;
    renderStats();
    if (state.score >= state.targetScore){
      stop(true, true, 'complete');
    }
  }

  function missToken(token, reason){
    removeToken(token);
    state.misses += 1;
    renderStats();
    if (state.misses >= state.lives){
      fail(reason || 'missed');
    }
  }

  function tick(now){
    if (!state) return;
    if (!lastTick) lastTick = now;
    const dt = Math.min(0.05, (now - lastTick) / 1000);
    lastTick = now;

    spawnTimer += dt * 1000;
    if (spawnTimer >= state.spawnInterval){
      spawnTimer = 0;
      spawnToken();
    }

    const rect = stage.getBoundingClientRect();
    const speed = state.fallSpeed + (state.score * state.speedRamp);
    const bottom = rect.height - 2;
    for (const token of [...state.tokens]){
      if (!token.held){
        token.y += speed * dt;
        token.el.style.top = `${token.y}px`;
      }
      if (!token.held && token.y + token.size >= bottom){
        missToken(token, 'missed');
      }
    }

    raf = requestAnimationFrame(tick);
  }

  function start(payload){
    stop(false);
    const bins = Array.isArray(payload.bins) && payload.bins.length ? payload.bins : fallbackBins;
    state = {
      bins:bins.slice(0, 6),
      tokens:[],
      score:0,
      misses:0,
      targetScore:Math.max(3, Number(payload.targetScore) || 12),
      lives:Math.max(1, Number(payload.lives) || 1),
      spawnInterval:Math.max(320, Number(payload.spawnInterval) || 780),
      fallSpeed:Math.max(60, Number(payload.fallSpeed) || 135),
      speedRamp:Math.max(0, Number(payload.speedRamp) || 10),
    };

    if (title) title.textContent = '';
    subtitle.textContent = payload.subtitle || 'Sort the falling food icons before they reach the counter.';
    root.hidden = false;
    renderStats();
    renderBins();
    spawnToken();
    lastTick = performance.now();
    raf = requestAnimationFrame(tick);
  }

  falling.addEventListener('pointerdown', (event) => {
    const token = tokenFromEvent(event);
    if (!token) return;
    event.preventDefault();
    token.held = true;
    dragging = token;

    const rect = token.el.getBoundingClientRect();
    token.dragOffsetX = event.clientX - rect.left;
    token.dragOffsetY = event.clientY - rect.top;

    token.el.classList.add('dragging');
    token.el.style.position = 'fixed';
    token.el.style.left = `${rect.left}px`;
    token.el.style.top = `${rect.top}px`;
    token.el.style.pointerEvents = 'none';
    root.appendChild(token.el);
    token.el.setPointerCapture?.(event.pointerId);
  });

  window.addEventListener('pointermove', (event) => {
    if (!dragging || !state) return;
    dragging.el.style.left = `${event.clientX - (dragging.dragOffsetX || dragging.size / 2)}px`;
    dragging.el.style.top = `${event.clientY - (dragging.dragOffsetY || dragging.size / 2)}px`;
    setBinHot(event.clientX, event.clientY);
  });

  window.addEventListener('pointerup', (event) => {
    if (!dragging || !state) return;
    const token = dragging;
    dragging = null;
    token.held = false;
    token.el.classList.remove('dragging');

    const bin = setBinHot(event.clientX, event.clientY);
    document.querySelectorAll('.food-sort-bin.hot').forEach((item) => item.classList.remove('hot'));

    if (!bin){
      const tokenRect = token.el.getBoundingClientRect();
      const stageRect = stage.getBoundingClientRect();
      token.x = clamp(tokenRect.left - stageRect.left, 0, stage.clientWidth - token.size);
      token.y = clamp(tokenRect.top - stageRect.top, 0, stage.clientHeight - token.size);
      token.el.style.position = 'absolute';
      token.el.style.left = `${token.x}px`;
      token.el.style.top = `${token.y}px`;
      token.el.style.pointerEvents = '';
      falling.appendChild(token.el);
      return;
    }

    if (bin.dataset.binId === token.type){
      scoreToken(token);
    } else {
      token.el.classList.add('wrong');
      missToken(token, 'wrong-bin');
    }
  });

  if (cancel) cancel.addEventListener('click', () => stop(true, false, 'cancel'));

  window.addEventListener('keydown', (event) => {
    if (event.key === 'Escape' && state){
      stop(true, false, 'cancel');
    }
  });

  window.addEventListener('message', (event) => {
    const payload = event.data || {};
    if (payload.type !== 'foodSortAssembly') return;

    if (payload.action === 'open'){
      start(payload);
    } else {
      stop(false);
    }
  });
})();
