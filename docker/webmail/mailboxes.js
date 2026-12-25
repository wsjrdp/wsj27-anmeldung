// Adds the menu to a web mail client, with all mailboxes
(() => {
  // Not in the message view and in the window of a new message
  if (window.top !== window || window.opener) return

  const page = document.documentElement
  const buttons = Object.assign(document.createElement('div'), { hidden: true })

  const getJson = async url => {
    const answer = await fetch(url, { headers: { Accept: 'application/json' }, cache: 'no-store' })
    if (!answer.ok) throw new Error(`${url}: ${answer.status}`)
    return answer.json()
  }

  const isAlps = Boolean(document.querySelector('script[src="/open-mailbox.js"]'))

  // Undefined without a login
  const currentMailbox = async () =>
    isAlps ? (await getJson('/session')).Username?.split('*')[0] : window.UserLogin

  const mailboxButton = (mailbox, current) => {
    const button = Object.assign(document.createElement('button'), {
      textContent: mailbox, onclick: () => location.assign(`/?mailbox=${encodeURIComponent(mailbox)}`)
    })
    button.dataset.wsjMenuItem = ''
    if (mailbox === current) button.ariaCurrent = 'true'
    return button
  }

  const update = async () => {
    const [mailboxes, current] = await Promise.all([
      getJson('/webmail/mailboxes.php').catch(() => []),
      currentMailbox().catch(() => undefined)
    ])
    const all = [...new Set([...mailboxes, current])].filter(Boolean).sort()
    buttons.replaceChildren(...all.map(mailbox => mailboxButton(mailbox, current)))
    if (current) page.dataset.wsjMenuMailbox = current
    else delete page.dataset.wsjMenuMailbox
    window.dispatchEvent(new Event('wsj-menu-change'))
  }

  const start = () => {
    page.append(buttons)
    update()
    // Shows new mailboxes and the current one
    for (const event of ['focus', 'user-logged-in', 'session-cleared']) window.addEventListener(event, update)
    setTimeout(update, 2000)
    document.head.append(Object.assign(document.createElement('script'), { src: '/wsj-menu.js' }))
  }

  // Above the page, but below the dialogs
  page.style.setProperty('--wsj-menu-z-index', 50)
  if (document.readyState === 'complete') start()
  else window.addEventListener('load', start)
})()
