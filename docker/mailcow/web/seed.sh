# Applies the changes of /accounts.json to Mailcow, and connects it to Keycloak
set -eu

# The start and wsj setup can run it at the same time
exec 9> /tmp/seed.lock
flock 9

failed=no

api() {
  curl --silent --show-error --fail --header 'Content-Type: application/json' --header "X-API-Key: $API_KEY" \
    "http://127.0.0.1:8000/api/v1/$1" ${2:+--data "$2"}
}

redis() { redis-cli -h redis -a "$REDISPASS" --no-auth-warning "$@"; }

sql() { mariadb --skip-ssl --socket=/var/run/mysqld/mysqld.sock -u "$DBUSER" "-p$DBPASS" "$DBNAME" -BN -e "$1"; }

accounts() { jq -c ".mailcow | $1" /accounts.json; }

value() { echo "$1" | jq -r "$2"; }

# change <text> <path of the API> <json>
change() {
  if ! answer=$(api "$2" "$3" 2>&1); then
    errors=$answer
  else
    errors=$(echo "$answer" | jq -r '[.[]? | select(.type == "danger") | .msg | if type == "array" then join(" ") else . end]
      | unique | join(", ")')
  fi
  if [ -z "$errors" ]; then
    echo "ADD   $1 in Mailcow"
  else
    echo "WARN  $1 in Mailcow is not possible: $errors"
    failed=yes
    return 1
  fi
}

# is_applied <key> <json>
is_applied() { [ "$(redis HGET WSJ_ACCOUNTS "$1")" = "$2" ]; }

set_applied() { redis HSET WSJ_ACCOUNTS "$1" "$2" > /dev/null; }

edited() { echo "$2" | jq -c --arg item "$1" '{items: [$item], attr: .}'; }

until api get/domain/all > /dev/null 2>&1; do sleep 0.3; done

case ",$SERVICES," in
  *,keycloak,*)
    user_login=keycloak
    if [ "$(sql "SELECT value FROM identity_provider WHERE \`key\` IN ('realm', 'redirect_url') ORDER BY \`key\`")" != \
      "$(printf '%s\n' "$KEYCLOAK_REALM" "$PUBLIC_URL")" ]; then
      change "login with the realm $KEYCLOAK_REALM of Keycloak" edit/identity-provider "{\"items\": [\"identity-provider\"],
        \"attr\": {\"authsource\": \"keycloak\",
        \"server_url\": \"http://keycloak:8080\", \"realm\": \"$KEYCLOAK_REALM\", \"client_id\": \"mailcow\",
        \"client_secret\": \"mailcow\", \"redirect_url\": \"$PUBLIC_URL\", \"version\": \"26.5\",
        \"mailpassword_flow\": 1, \"login_provisioning\": 1, \"default_template\": \"Default\"}}" || :
    fi
    ;;
  *)
    user_login=mailcow
    sql "DELETE FROM identity_provider WHERE EXISTS
      (SELECT 1 FROM identity_provider WHERE value = 'http://keycloak:8080')"
    ;;
esac

domains=$(sql 'SELECT domain FROM domain')
# The database is new
[ -n "$domains" ] || redis DEL WSJ_ACCOUNTS > /dev/null
accounts '.domains[]' > /tmp/domains
while read -r domain; do
  name=$(value "$domain" .domain)
  if ! echo "$domains" | grep -qxF "$name"; then
    change "domain $name" add/domain "$(value "$domain" '. + {active: 1, rl_value: "", rl_frame: "s"}')" || continue
  elif ! is_applied "domain $name" "$domain"; then
    change "limits of the domain $name" edit/domain "$(edited "$name" "$domain")" || continue
  else
    continue
  fi
  set_applied "domain $name" "$domain"
done < /tmp/domains

# Also for the mailboxes that somebody created in the web pages, or with the first login
default_quota=$(accounts .default_quota)
if ! is_applied default_quota "$default_quota"; then
  bytes=$((default_quota * 1024 * 1024))
  sql "UPDATE mailbox JOIN domain USING (domain) SET mailbox.quota = $bytes WHERE domain.maxquota >= $default_quota"
  sql "UPDATE templates SET attributes = JSON_SET(attributes, '$.quota', $bytes) WHERE type = 'mailbox'"
  set_applied default_quota "$default_quota"
  redis --raw HKEYS WSJ_ACCOUNTS | grep '^mailbox ' | while read -r key; do redis HDEL WSJ_ACCOUNTS "$key" > /dev/null; done
fi

password=$(accounts '.password | {password: ., password2: .}')
logins=$(sql "SELECT CONCAT(username, ' ', authsource) FROM mailbox")
accounts '.mailboxes[]' > /tmp/mailboxes
while read -r mailbox; do
  address=$(value "$mailbox" .address)
  login=$(echo "$logins" | awk -v address="$address" '$1 == address { print $2 }')
  if [ "$(value "$mailbox" .user)" = true ]; then wanted_login=$user_login; else wanted_login=${login:-mailcow}; fi
  settings=$(echo "$mailbox" | jq -c --argjson password "$password" --arg login "$wanted_login" \
    '{name, quota, active: (if .active then 1 else 0 end), authsource: $login}
      + (if $login == "mailcow" then $password else {} end)')
  if [ -z "$login" ]; then
    change "mailbox $address" add/mailbox \
      "$(echo "$settings" | jq -c --arg name "${address%@*}" --arg domain "${address#*@}" '{local_part: $name, domain: $domain} + .')" ||
      continue
  elif [ "$login" != "$wanted_login" ] || ! is_applied "mailbox $address" "$settings"; then
    # Mailcow ignores a password in the same request
    if [ "$login" != "$wanted_login" ]; then
      change "login of the mailbox $address" edit/mailbox "$(edited "$address" "{\"authsource\": \"$wanted_login\"}")" || continue
    fi
    change "settings of the mailbox $address" edit/mailbox "$(edited "$address" "$settings")" || continue
  else
    continue
  fi
  set_applied "mailbox $address" "$settings"
done < /tmp/mailboxes

aliases=$(sql 'SELECT CONCAT(address, " ", id) FROM alias WHERE address != goto')
accounts '.aliases[]' > /tmp/aliases
while read -r alias; do
  address=$(value "$alias" .address)
  id=$(echo "$aliases" | awk -v address="$address" '$1 == address { print $2 }')
  settings=$(value "$alias" '. + {active: 1}')
  if [ -z "$id" ]; then
    change "alias $address" add/alias "$settings" || continue
  elif ! is_applied "alias $address" "$alias"; then
    change "settings of the alias $address" edit/alias "$(edited "$id" "$settings")" || continue
  else
    continue
  fi
  set_applied "alias $address" "$alias"
done < /tmp/aliases

[ $failed = no ]
