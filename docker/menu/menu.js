// Adds a menu to a web page, with links to the other pages of the environment
(() => {
  const CORNERS = ['top-left', 'top-right', 'bottom-left', 'bottom-right']
  const VIEWS = ['full', 'small', 'hidden']
  const SHORTCUT = 'Ctrl+Alt+M'
  const COMPONENTS = document.currentScript.dataset.components ?? '/wsj-components.json'

  const STYLE = `
    :host { all: initial; position: fixed; z-index: var(--wsj-menu-z-index, 2000); font: 16px/1.3 sans-serif; }
    :host([data-corner^=top]) { top: 24px; }
    :host([data-corner^=bottom]) { bottom: 12px; }
    :host([data-corner$=left]) { left: 12px; }
    :host([data-corner$=right]) { right: 12px; }
    :host([data-view=hidden]) { display: none; }
    summary { padding: 8px 14px; color: #fff; background: #2b5797; border-radius: 6px; cursor: pointer;
      list-style: none; opacity: 0.9; }
    summary::-webkit-details-marker { display: none; }
    summary::after { content: ' ▾'; }
    [open] summary::after { content: ' ▴'; }
    :host([data-corner^=bottom]) summary::after { content: ' ▴'; }
    :host([data-corner^=bottom]) [open] summary::after { content: ' ▾'; }
    :host([data-view=small]) summary { width: 16px; height: 16px; padding: 0; border-radius: 50%; overflow: hidden;
      text-indent: 100%; white-space: nowrap; }
    nav { position: absolute; min-width: 100%; max-height: 70vh; overflow: auto; box-sizing: border-box; padding: 6px 0;
      color: #222; background: #fff; border-radius: 6px; box-shadow: 0 2px 12px rgb(0 0 0 / 40%); }
    :host([data-corner^=top]) nav { top: calc(100% + 6px); }
    :host([data-corner^=bottom]) nav { bottom: calc(100% + 6px); }
    :host([data-corner$=left]) nav { left: 0; }
    :host([data-corner$=right]) nav { right: 0; }
    .row { display: flex; }
    a, button { padding: 7px 14px; color: inherit; font: inherit; text-align: left; text-decoration: none;
      white-space: nowrap; background: none; border: 0; cursor: pointer; }
    a:hover, a:focus-visible, button:hover, button:focus-visible { background: #dce6f5; outline: none; }
    .row > :first-child, .items > button { flex: 1; }
    .items { display: flex; flex-direction: column; }
    .items:not(:empty), .settings { margin-top: 6px; padding-top: 6px; border-top: 1px solid #ccc; }
    header { padding: 5px 14px; color: #666; font-size: 13px; white-space: nowrap; }
    header:empty { display: none; }
    [aria-current] { font-weight: bold; }
    .settings { color: #666; font-size: 14px; }
    .icon { display: flex; align-items: center; padding: 0 12px; color: #666; }
    [aria-pressed=true] { color: #2b5797; }
    svg { width: 14px; height: 14px; fill: none; stroke: currentColor; stroke-width: 1.5; stroke-linecap: round;
      stroke-linejoin: round; }
    @media print { :host { display: none; } }`

  // All ports of a host have the same cookies, so the pages of the environment share the settings
  const readSettings = () => {
    const [corner, view] = document.cookie.match(/(?:^|; )wsj_menu=([^;]*)/)?.[1].split('.') ?? []
    return {
      corner: CORNERS.includes(corner) ? corner : 'bottom-right',
      view: VIEWS.includes(view) ? view : 'full'
    }
  }

  const getComponents = async () => {
    const answer = await fetch(COMPONENTS, { cache: 'no-store' })
    if (!answer.ok) throw new Error(`${answer.url}: ${answer.status}`)
    return answer.json()
  }

  const element = (name, properties, ...children) => {
    const created = Object.assign(document.createElement(name), properties)
    created.append(...children)
    return created
  }

  const icon = shape => {
    const [svg, path] = ['svg', 'path'].map(name => document.createElementNS('http://www.w3.org/2000/svg', name))
    svg.setAttribute('viewBox', '0 0 16 16')
    svg.setAttribute('aria-hidden', 'true')
    path.setAttribute('d', shape)
    svg.append(path)
    return svg
  }

  const SQUARE_WITH_ARROW = 'M6.5 3H3v10h10V9.5M9.5 2H14v4.5M14 2 7.5 8.5'
  const squareWithMark = corner =>
    `M1.5 1.5h13v13h-13zM${corner.endsWith('left') ? 4.5 : 8.5} ${corner.startsWith('top') ? 4.5 : 9.5}h3v2h-3z`

  const pageLinks = ({ name, url, hint = '' }) => {
    const title = `Open ${name} in a new tab`
    // Without this, a page does not notice a change of only the part after #
    const reloadIfSamePage = () => setTimeout(() => { if (location.href === url) location.reload() })
    return element('div', { className: 'row' },
      element('a', { textContent: name, href: url, title: hint, onclick: reloadIfSamePage }),
      element('a', { href: url, title, ariaLabel: title, target: '_blank', rel: 'noopener', className: 'icon' },
        icon(SQUARE_WITH_ARROW)))
  }

  // The hidden buttons that the page itself has for the menu
  const itemsOfPage = () => [...document.querySelectorAll('[data-wsj-menu-item]')]
    .map(button => element('button', {
      textContent: button.textContent.trim(), ariaCurrent: button.ariaCurrent, onclick: () => button.click()
    }))

  // Only in a web mail client
  const mailboxOfPage = () => document.documentElement.dataset.wsjMenuMailbox

  // The other web mail client opens the same mailbox
  const withMailbox = page => {
    const mailbox = mailboxOfPage()
    if (!mailbox) return page
    return { ...page, url: page.url.replace(/([?&]mailbox=)[^&#]*/, (_, name) => name + encodeURIComponent(mailbox)) }
  }

  const environmentName = ({ number, name }) => `WSJ27 dev${number === null ? '' : ` ${number}`} · ${name}`

  const isThisPage = ({ port, opened_path: openedPath = '' }) =>
    String(port) === location.port && (location.pathname + location.hash).startsWith(openedPath)

  const otherPages = components => Object.values(components)
    .filter(component => component.selected)
    .flatMap(component => component.pages)
    .filter(page => page.in_menu !== false && !isThisPage(page))

  const addMenu = async () => {
    const { environment, components } = await getComponents()
    const title = environmentName(environment)
    const change = settings => {
      const { corner, view } = { ...readSettings(), ...settings }
      document.cookie = `wsj_menu=${corner}.${view}; path=/; max-age=31536000; samesite=lax`
      details.open = false
      showSettings()
    }
    const toggle = () => change({ view: readSettings().view === 'hidden' ? 'full' : 'hidden' })

    const cornerButtons = CORNERS.map(corner => {
      const name = `Move to the ${corner.replace('-', ' ')}`
      return element('button', { title: name, ariaLabel: name, className: 'icon', onclick: () => change({ corner }) },
        icon(squareWithMark(corner)))
    })
    const summary = element('summary', {
      onclick: event => {
        if (readSettings().view !== 'small') return
        event.preventDefault()
        change({ view: 'full' })
      }
    })
    const header = element('header')
    const pages = element('div')
    const items = element('div', { className: 'items' })
    const update = () => {
      pages.replaceChildren(...otherPages(components).map(withMailbox).map(pageLinks))
      items.replaceChildren(...itemsOfPage())
    }
    const details = element('details', { ontoggle: update },
      summary,
      element('nav', {},
        header,
        pages,
        items,
        element('div', { className: 'settings' },
          element('div', { className: 'row' }, element('button', {
            textContent: 'Minimize', onclick: () => change({ view: 'small' })
          }), ...cornerButtons),
          element('div', { className: 'row' }, element('button', {
            textContent: `Hide (${SHORTCUT})`, title: `${SHORTCUT} shows it again`, onclick: toggle
          })))))
    const menu = element('div')
    menu.attachShadow({ mode: 'open' }).append(element('style', { textContent: STYLE }), details)

    const showSettings = () => {
      const { corner, view } = readSettings()
      Object.assign(menu.dataset, { corner, view })
      cornerButtons.forEach((button, index) => { button.ariaPressed = String(CORNERS[index] === corner) })
      const mailbox = mailboxOfPage()
      summary.textContent = mailbox ?? title
      header.textContent = mailbox ? title : ''
      summary.title = view === 'small' ? title : 'Open another page'
    }
    showSettings()
    document.documentElement.append(menu)
    document.documentElement.dataset.wsjMenu = ''

    const close = () => { details.open = false }
    // Another page can change the settings
    window.addEventListener('focus', showSettings)
    window.addEventListener('wsj-menu-change', showSettings)
    // The browser can show the page again as it was
    window.addEventListener('pagehide', close)
    window.addEventListener('pageshow', showSettings)
    document.addEventListener('click', event => {
      if (event.target !== menu) close()
      if (event.target.closest?.('[data-wsj-menu-toggle]')) toggle()
    }, true)
    document.addEventListener('keydown', event => {
      if (event.key === 'Escape') close()
      if (event.ctrlKey && event.altKey && event.code === 'KeyM') toggle()
    }, true)
  }

  // Not in the message view
  if (window.top === window) addMenu()
})()
