// /?mailbox=<address> opens a mailbox with the master user of Dovecot, before Alps starts. Alps forgets its sessions
// when it restarts, so the last mailbox opens again
(() => {
  const KEY = 'wsj-mailbox'

  // Synchronous, so that Alps starts with the session
  const session = (method, body) => {
    const request = new XMLHttpRequest()
    request.open(method, '/session', false)
    request.setRequestHeader('Content-Type', 'application/json')
    try {
      request.send(body && JSON.stringify(body))
    } catch {
      return undefined
    }
    return request.status === 200 ? JSON.parse(request.responseText || '{}') : undefined
  }

  const signIn = mailbox => session('POST', { username: `${mailbox}*dev@mailcow.local`, password: 'dev' })

  const requested = new URLSearchParams(location.search).get('mailbox')
  if (requested) {
    signIn(requested)
    location.replace('/')
    return
  }

  const mailbox = session('GET')?.Username?.split('*')[0]
  if (mailbox) localStorage.setItem(KEY, mailbox)
  else if (localStorage.getItem(KEY)) signIn(localStorage.getItem(KEY))

  window.addEventListener('session-cleared', event => {
    if (event.detail?.reason !== 'expired') localStorage.removeItem(KEY)
    // After Alps has changed the address to its login page
    else if (localStorage.getItem(KEY) && signIn(localStorage.getItem(KEY))) setTimeout(() => location.replace('/'))
  })
})()
