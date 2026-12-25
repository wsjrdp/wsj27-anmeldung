const resource = path => new URL(`../${path}`, import.meta.url).href
const script = Object.assign(document.createElement('script'), { src: resource('menu/menu.js') })
script.dataset.components = resource('components.json')
// Above the page, but below the dialogs
document.documentElement.style.setProperty('--wsj-menu-z-index', 150)
document.head.append(script)
