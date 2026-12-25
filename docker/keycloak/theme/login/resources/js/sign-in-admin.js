// Signs in to the admin console once per tab. After a logout, you can use another user
document.addEventListener('DOMContentLoaded', () => {
  const form = document.getElementById('kc-form-login')
  if (!form || !location.pathname.startsWith('/realms/master/') || sessionStorage.signedInAdmin) return
  sessionStorage.signedInAdmin = 'yes'
  form.elements.username.value = 'admin'
  form.elements.password.value = 'admin'
  form.submit()
})
