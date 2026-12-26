-- The users of Dovecot without Mailcow: each address and each password can log in. The first login creates the
-- mailbox

local vmail = "/var/vmail"

function auth_password_verify(request, password)
  if request.user:match("^[^@/]+@[^@/]+$") then
    return dovecot.auth.PASSDB_RESULT_OK, ""
  end
  return dovecot.auth.PASSDB_RESULT_USER_UNKNOWN, "this is not an address"
end

-- The same answer as with Mailcow
function auth_passdb_lookup(request)
  return dovecot.auth.PASSDB_RESULT_USER_UNKNOWN, ""
end

-- The quota of a mailbox in MB, if it is not the default
local function quota_of(user)
  for line in io.lines("/etc/dovecot/quotas") do
    local address, quota = line:match("^(.+)=(%d+)$")
    if address == user then
      return quota
    end
  end
end

function auth_userdb_lookup(request)
  local user = request.user
  local name, domain = user:match("^([^@/]+)@([^@/]+)$")
  if not name then
    return dovecot.auth.USERDB_RESULT_USER_UNKNOWN, ""
  end
  local mail = string.format("maildir:%s/%s/%s/:VOLATILEDIR=/var/volatile/%s:INDEX=/var/vmail_index/%s",
    vmail, domain, name, user, user)
  local fields = { mail = mail, uid = "5000", gid = "5000" }
  local quota = quota_of(user)
  if quota then
    fields.quota_rule = "*:storage=" .. quota .. "M"
  end
  return dovecot.auth.USERDB_RESULT_OK, fields
end

function auth_userdb_iterate()
  local users = {}
  local directories = io.popen("cd " .. vmail .. " && find . -mindepth 2 -maxdepth 2 -type d | sort")
  for path in directories:lines() do
    local domain, name = path:match("^%./([^/]+)/([^/]+)$")
    if domain ~= "sieve" and domain ~= "_garbage" and domain ~= "mailcow.local" then
      table.insert(users, name .. "@" .. domain)
    end
  end
  directories:close()
  return users
end
