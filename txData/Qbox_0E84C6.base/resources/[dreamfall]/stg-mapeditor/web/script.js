var resourceName = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'stg-mapeditor'

var NUMBER_PATTERN = /^-?\d+(\.\d+)?$/
var PAGE_SIZE = 120
var PLACEHOLDER = 'assets/img/placeholder.svg'

var state = {
    categories: [],
    category: 'all',
    query: '',
    editing: false,
    model: null,
    favorites: {},
    flags: {},
    transform: null,
    locale: {},
    objects: [],
    groups: {},
    custom: {},
    other: [],
    curated: [],
    images: {},
    catalogLoaded: false,
    list: [],
    rendered: 0
}

var editor = document.querySelector('.editor')
var grid = document.querySelector('.grid')
var categories = document.querySelector('.categories')
var searchInput = document.querySelector('.search input')
var modal = document.querySelector('.modal-backdrop')
var modalInput = modal.querySelector('.modal-model')
var modalLabel = modal.querySelector('.modal-label')
var modalSelect = modal.querySelector('.modal-select')
var modalSave = modal.querySelector('.modal-save')

function post(name, data) {
    return fetch('https://' + resourceName + '/' + name, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data || {})
    }).catch(function () {})
}

function applyLocale(locale) {
    state.locale = locale
    document.querySelectorAll('[data-i18n]').forEach(function (element) {
        var text = locale[element.getAttribute('data-i18n')]
        if (text) element.textContent = text
    })
    document.querySelectorAll('[data-i18n-placeholder]').forEach(function (element) {
        var text = locale[element.getAttribute('data-i18n-placeholder')]
        if (text) element.placeholder = text
    })
}

function formatCount(count) {
    return String(count).replace(/\B(?=(\d{3})+(?!\d))/g, '.')
}

function shortCount(count) {
    if (count < 1000) return String(count)
    return (Math.round(count / 100) / 10).toString().replace(/\.0$/, '') + 'K'
}

function categoryButton(key, label, icon, count) {
    var button = document.createElement('button')
    button.className = 'category' + (String(state.category) === String(key) ? ' active' : '')
    button.dataset.key = key
    button.title = label + ' (' + formatCount(count) + ')'

    var glyph = document.createElement('span')
    glyph.className = 'category-icon'
    glyph.style.setProperty('--icon', 'url("' + icon + '")')
    button.appendChild(glyph)

    var probe = new Image()
    probe.onerror = function () {
        glyph.style.setProperty('--icon', 'url("assets/img/categories/default.svg")')
    }
    probe.src = icon

    var badge = document.createElement('span')
    badge.className = 'category-count'
    badge.textContent = shortCount(count)
    button.appendChild(badge)

    return button
}

function renderCategories() {
    categories.innerHTML = ''
    categories.appendChild(categoryButton('all', state.locale.all || 'All', 'assets/img/categories/all.svg', customProps().length + state.curated.length + state.objects.length))
    categories.appendChild(categoryButton('favorites', state.locale.favorites || 'Favorites', 'assets/img/categories/favorites.svg', Object.keys(state.favorites).length))
    state.categories.forEach(function (category, index) {
        categories.appendChild(categoryButton(index, category.label, 'assets/img/categories/' + category.name + '.svg', categoryProps(category).length))
    })
    categories.appendChild(categoryButton('objects', state.locale.objects || 'Other', 'assets/img/categories/objects.svg', state.other.length))
}

function humanize(model) {
    return model.replace(/^(stt_prop_|prop_|p_)/, '').split('_').map(function (word) {
        return word.charAt(0).toUpperCase() + word.slice(1)
    }).join(' ')
}

function prepare(prop) {
    prop.search = (prop.label + ' ' + prop.model).toLowerCase()
    prop.image = state.images[prop.model] || null
    return prop
}

function buildCurated() {
    var seen = {}
    state.curated = []
    state.categories.forEach(function (category) {
        category.props.forEach(function (prop) {
            prepare(prop)
            if (seen[prop.model]) return
            seen[prop.model] = true
            state.curated.push(prop)
        })
    })
}

function loadCatalog() {
    if (state.catalogLoaded) return
    state.catalogLoaded = true

    var images = fetch('data/images.json').then(function (response) { return response.json() }).catch(function () { return {} })
    var objects = fetch('data/objects.json').then(function (response) { return response.json() }).catch(function () { return [] })

    Promise.all([images, objects]).then(function (result) {
        state.images = result[0] || {}
        buildCurated()
        groupObjects(result[1] || {})
        poolCache = null
        renderCategories()
        renderGrid(true)
    })
}

function groupObjects(data) {
    var known = {}
    state.categories.forEach(function (category) { known[category.name] = true })

    state.objects = []
    state.groups = {}
    state.other = []

    Object.keys(data).forEach(function (name) {
        var props = data[name].map(function (model) {
            return prepare({ model: model, label: humanize(model) })
        })
        state.objects = state.objects.concat(props)
        if (known[name]) state.groups[name] = props
        else state.other = state.other.concat(props)
    })
}

function categoryProps(category) {
    return (state.custom[category.name] || []).concat(category.props, state.groups[category.name] || [])
}

function addCustom(entry) {
    var list = state.custom[entry.category] || (state.custom[entry.category] = [])
    for (var i = 0; i < list.length; i++) {
        if (list[i].model === entry.model) return
    }
    list.unshift(prepare({ model: entry.model, label: entry.label || humanize(entry.model) }))
    poolCache = null
}

var poolCache = null

function searchPool() {
    if (!poolCache) poolCache = customProps().concat(state.curated, state.objects)
    return poolCache
}

function customProps() {
    var list = []
    Object.keys(state.custom).forEach(function (name) { list = list.concat(state.custom[name]) })
    return list
}

function favoritesFirst(list) {
    var favorites = []
    var withImage = []
    var others = []
    for (var i = 0; i < list.length; i++) {
        if (state.favorites[list[i].model]) favorites.push(list[i])
        else if (list[i].image) withImage.push(list[i])
        else others.push(list[i])
    }
    return favorites.concat(withImage, others)
}

function visibleProps() {
    var query = state.query.toLowerCase()
    var list

    if (query) {
        list = []
        var pool = searchPool()
        for (var i = 0; i < pool.length; i++) {
            if (pool[i].search.indexOf(query) !== -1) list.push(pool[i])
        }
    } else if (state.category === 'all') {
        list = customProps().concat(state.curated, state.objects)
    } else if (state.category === 'objects') {
        list = state.other
    } else if (state.category === 'favorites') {
        list = customProps().concat(state.curated, state.objects).filter(function (prop) { return state.favorites[prop.model] })
    } else {
        var category = state.categories[state.category]
        list = category ? categoryProps(category) : []
    }

    return favoritesFirst(list)
}

function starFor(model) {
    if (state.favorites[model]) return 'assets/img/star_favorite.svg'
    if (state.model === model) return 'assets/img/star_selected.svg'
    return 'assets/img/star.svg'
}

var cardTemplate = document.createElement('div')
cardTemplate.className = 'card'
cardTemplate.innerHTML =
    '<div class="card-head">' +
        '<span class="card-name"></span>' +
        '<button class="card-star"><img alt=""></button>' +
    '</div>' +
    '<img class="card-image" alt="" loading="lazy" decoding="async">' +
    '<span class="card-model"></span>'

function createCard(prop) {
    var card = cardTemplate.cloneNode(true)
    if (state.model === prop.model) card.classList.add('selected')
    card.dataset.model = prop.model
    card.querySelector('.card-star img').src = starFor(prop.model)

    var image = card.querySelector('.card-image')
    if (prop.image) {
        image.addEventListener('error', function () {
            image.classList.add('placeholder')
            image.src = PLACEHOLDER
        }, { once: true })
        image.src = prop.image
    } else {
        image.classList.add('placeholder')
        image.src = PLACEHOLDER
    }

    card.querySelector('.card-name').textContent = prop.label
    card.querySelector('.card-model').textContent = prop.model
    return card
}

function createAddCard() {
    var card = document.createElement('div')
    card.className = 'card card-add'
    card.innerHTML = '<span class="card-add-icon"></span><span class="card-add-label"></span>'
    card.querySelector('.card-add-label').textContent = state.locale.add_custom || 'Add object'
    return card
}

function renderMore() {
    var end = Math.min(state.rendered + PAGE_SIZE, state.list.length)
    var fragment = document.createDocumentFragment()
    for (var i = state.rendered; i < end; i++) fragment.appendChild(createCard(state.list[i]))
    grid.appendChild(fragment)
    state.rendered = end
}

function renderGrid(reset) {
    if (reset) {
        state.rendered = 0
        grid.scrollTop = 0
    }
    var keepScroll = grid.scrollTop
    var previous = Math.max(state.rendered, PAGE_SIZE)
    state.list = visibleProps()
    state.rendered = 0
    grid.innerHTML = ''
    grid.appendChild(createAddCard())
    while (state.rendered < Math.min(previous, state.list.length)) renderMore()
    grid.scrollTop = keepScroll
}

function refreshCards() {
    var cards = grid.children
    for (var i = 0; i < cards.length; i++) {
        var model = cards[i].dataset.model
        if (!model) continue
        cards[i].classList.toggle('selected', state.model === model)
        var star = cards[i].querySelector('.card-star img')
        var src = starFor(model)
        if (star.getAttribute('src') !== src) star.src = src
    }
}

var scrollQueued = false
grid.addEventListener('scroll', function () {
    if (scrollQueued) return
    scrollQueued = true
    requestAnimationFrame(function () {
        scrollQueued = false
        if (state.rendered < state.list.length && grid.scrollTop + grid.clientHeight >= grid.scrollHeight - 300) renderMore()
    })
})

function formatValue(value) {
    return value === null || value === undefined ? '-' : value.toFixed(2)
}

function renderTransform(transform) {
    state.transform = transform
    document.querySelectorAll('.field').forEach(function (field) {
        var input = field.querySelector('.step-value')
        if (document.activeElement === input) return
        input.value = formatValue(transform ? transform[field.dataset.key] : null)
    })
}

function renderFlags() {
    document.querySelectorAll('.flag').forEach(function (flag) {
        flag.classList.toggle('on', !!state.flags[flag.dataset.flag])
    })
}

function renderMode(mode, space) {
    document.querySelectorAll('.segment[data-group="mode"] .segment-option').forEach(function (option) {
        option.classList.toggle('active', option.dataset.value === mode)
    })
    document.querySelectorAll('.segment[data-group="space"] .segment-option').forEach(function (option) {
        option.classList.toggle('active', option.dataset.value === space)
    })
}

function renderEditing() {
    editor.classList.toggle('editing', state.editing)
}

function submitValue(input) {
    var value = input.value.trim().replace(',', '.')
    var key = input.closest('.field').dataset.key
    if (NUMBER_PATTERN.test(value)) post('setValue', { key: key, value: Number(value) })
    input.dataset.skip = ''
}

categories.addEventListener('click', function (event) {
    var button = event.target.closest('.category')
    if (!button) return
    var key = button.dataset.key
    state.category = key === 'all' || key === 'favorites' || key === 'objects' ? key : Number(key)
    categories.querySelectorAll('.category').forEach(function (other) {
        other.classList.toggle('active', other === button)
    })
    renderGrid(true)
})

var searchTimer = null
searchInput.addEventListener('input', function () {
    clearTimeout(searchTimer)
    searchTimer = setTimeout(function () {
        state.query = searchInput.value.trim()
        renderGrid(true)
    }, 200)
})

searchInput.addEventListener('keydown', function (event) {
    if (event.key !== 'Enter') return
    clearTimeout(searchTimer)
    state.query = searchInput.value.trim()
    if (!state.query) return
    var matches = visibleProps()
    var model = matches.length === 1 ? matches[0].model : state.query
    searchInput.blur()
    post('spawn', { model: model })
})

document.addEventListener('focusin', function (event) {
    if (event.target.tagName === 'INPUT') post('typing', { value: true })
})

document.addEventListener('focusout', function (event) {
    if (event.target.tagName !== 'INPUT') return
    post('typing', { value: false })

    if (event.target.classList.contains('step-value')) {
        var input = event.target
        if (input.dataset.skip !== '1') submitValue(input)
        input.dataset.skip = ''
        setTimeout(function () { renderTransform(state.transform) }, 0)
    }
})

document.querySelectorAll('.step-value').forEach(function (input) {
    input.addEventListener('focus', function () { input.select() })
    input.addEventListener('keydown', function (event) {
        if (event.key === 'Enter') {
            input.blur()
        } else if (event.key === 'Escape') {
            event.stopPropagation()
            input.dataset.skip = '1'
            input.blur()
        }
    })
})

function setOption(name, value) {
    modal.querySelector('.modal-option[data-option="' + name + '"]').classList.toggle('on', value)
    if (name === 'save') {
        modalSelect.disabled = !value
        modalLabel.disabled = !value
        modalSave.classList.toggle('enabled', value)
        if (value && !modalLabel.value) modalLabel.value = humanize(modalInput.value.trim().toLowerCase())
    }
}

function optionOn(name) {
    return modal.querySelector('.modal-option[data-option="' + name + '"]').classList.contains('on')
}

function openModal() {
    modalSelect.innerHTML = ''
    state.categories.forEach(function (category, index) {
        var option = document.createElement('option')
        option.value = category.name
        option.textContent = category.label
        if (state.category === index) option.selected = true
        modalSelect.appendChild(option)
    })
    modalInput.value = state.query
    modalLabel.value = ''
    modalInput.classList.remove('invalid')
    modalLabel.classList.remove('invalid')
    setOption('spawn', true)
    setOption('save', false)
    modal.classList.remove('hidden')
    modalInput.focus()
}

function closeModal() {
    if (document.activeElement && document.activeElement.tagName === 'INPUT') document.activeElement.blur()
    modal.classList.add('hidden')
}

function submitModal() {
    var model = modalInput.value.trim().toLowerCase()
    if (!model) {
        modalInput.classList.add('invalid')
        return
    }

    var save = optionOn('save')
    var label = modalLabel.value.trim()
    if (save && !label) {
        modalLabel.classList.add('invalid')
        return
    }

    var payload = { model: model, spawn: optionOn('spawn'), save: save, category: modalSelect.value, label: label }
    post('addCustom', payload).then(function (response) {
        return response && response.json ? response.json() : null
    }).then(function (result) {
        if (result && result.ok) closeModal()
        else modalInput.classList.add('invalid')
    }).catch(function () {})
}

modal.addEventListener('click', function (event) {
    if (event.target === modal) {
        closeModal()
        return
    }

    var option = event.target.closest('.modal-option')
    if (option) {
        setOption(option.dataset.option, !option.classList.contains('on'))
        return
    }

    var button = event.target.closest('[data-modal]')
    if (!button) return
    if (button.dataset.modal === 'add') submitModal()
    else closeModal()
})

modalInput.addEventListener('input', function () { modalInput.classList.remove('invalid') })
modalLabel.addEventListener('input', function () { modalLabel.classList.remove('invalid') })
modalLabel.addEventListener('keydown', function (event) {
    if (event.key === 'Enter') submitModal()
})
modalInput.addEventListener('keydown', function (event) {
    if (event.key === 'Enter') submitModal()
})

grid.addEventListener('click', function (event) {
    if (event.target.closest('.card-add')) {
        openModal()
        return
    }

    var card = event.target.closest('.card')
    if (!card) return
    var model = card.dataset.model

    if (event.target.closest('.card-star')) {
        var favorite = !state.favorites[model]
        if (favorite) state.favorites[model] = true
        else delete state.favorites[model]
        post('favorite', { model: model, favorite: favorite })
        var badge = categories.querySelector('.category[data-key="favorites"] .category-count')
        if (badge) badge.textContent = shortCount(Object.keys(state.favorites).length)
        if (state.category === 'favorites' && !state.query) renderGrid()
        else refreshCards()
        return
    }

    post('spawn', { model: model })
})

document.querySelector('.transforms').addEventListener('click', function (event) {
    var step = event.target.closest('.step')
    if (!step) return
    post('step', { key: step.closest('.field').dataset.key, dir: Number(step.dataset.dir) })
})

document.querySelector('.flags').addEventListener('click', function (event) {
    var checkbox = event.target.closest('.checkbox')
    if (!checkbox) return
    var flag = checkbox.closest('.flag').dataset.flag
    state.flags[flag] = !state.flags[flag]
    renderFlags()
    post('flag', { flag: flag, value: state.flags[flag] })
})

document.querySelector('.actions').addEventListener('click', function (event) {
    var action = event.target.closest('.action')
    if (!action) return
    post(action.dataset.action)
})

document.addEventListener('mousedown', function (event) {
    if (event.button !== 0 || editor.classList.contains('hidden')) return
    if (event.target.closest('.panel, .actions, .modal-backdrop')) return
    if (document.activeElement && document.activeElement.tagName === 'INPUT') document.activeElement.blur()
    post('pick')
})

var CLICKABLE = 'button, select, .card, .modal-option, .search'
var pointerActive = false

document.addEventListener('mouseover', function (event) {
    var pointer = !!event.target.closest(CLICKABLE)
    if (pointer === pointerActive) return
    pointerActive = pointer
    post('cursor', { pointer: pointer })
})

document.addEventListener('contextmenu', function (event) {
    event.preventDefault()
})

document.addEventListener('keydown', function (event) {
    if (event.key !== 'Escape' || editor.classList.contains('hidden')) return
    if (!modal.classList.contains('hidden')) {
        closeModal()
        return
    }
    if (document.activeElement && document.activeElement.tagName === 'INPUT') {
        document.activeElement.blur()
        return
    }
    post('escape')
})

window.addEventListener('message', function (event) {
    var data = event.data

    if (data.action === 'open') {
        if (data.locale) applyLocale(data.locale)
        state.categories = data.categories || []
        if (typeof state.category === 'number' && !state.categories[state.category]) state.category = 'all'
        state.favorites = data.favorites || {}
        state.custom = {}
        poolCache = null
        ;(data.custom || []).forEach(addCustom)
        closeModal()
        state.flags = data.flags || {}
        state.editing = false
        editor.classList.remove('ghost')
        state.model = null
        state.query = ''
        searchInput.value = ''
        buildCurated()
        loadCatalog()
        renderCategories()
        renderGrid(true)
        renderFlags()
        renderTransform(null)
        renderEditing()
        editor.classList.remove('hidden')
    } else if (data.action === 'edit') {
        state.editing = data.editing
        if (state.editing && document.activeElement === searchInput) searchInput.blur()
        if (state.editing) closeModal()
        state.model = data.model || null
        if (data.flags) state.flags = data.flags
        renderFlags()
        renderTransform(data.transform)
        renderEditing()
        refreshCards()
    } else if (data.action === 'transform') {
        renderTransform(data.transform)
    } else if (data.action === 'catalogAdded') {
        addCustom(data.entry)
        renderCategories()
        renderGrid()
    } else if (data.action === 'ghost') {
        editor.classList.toggle('ghost', data.active === true)
    } else if (data.action === 'mode') {
        renderMode(data.mode, data.space)
    } else if (data.action === 'close') {
        closeModal()
        if (document.activeElement && document.activeElement.tagName === 'INPUT') document.activeElement.blur()
        editor.classList.add('hidden')
    }
})