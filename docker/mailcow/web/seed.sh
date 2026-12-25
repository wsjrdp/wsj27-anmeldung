# Creates the mailboxes with the password dev and their domains, and the connection to Keycloak
set -eu

# In MB. The limits of a domain cannot be 0
MAX_QUOTA=10000000

api() {
  curl --silent --show-error --fail --header 'Content-Type: application/json' --header "X-API-Key: $API_KEY" \
    "http://127.0.0.1:8000/api/v1/$1" ${2:+--data "$2"}
}

redis() { redis-cli -h redis -a "$REDISPASS" --no-auth-warning "$@"; }

sql() { mariadb --skip-ssl --socket=/var/run/mysqld/mysqld.sock -u "$DBUSER" "-p$DBPASS" "$DBNAME" -BN -e "$1"; }

until api get/domain/all > /dev/null 2>&1; do sleep 0.3; done
domains=$(sql 'SELECT domain FROM domain')
mailboxes=$(sql 'SELECT username FROM mailbox')

for mailbox in $(echo "$MAILBOXES" | tr ',' ' '); do
  domain=${mailbox#*@}
  if ! echo "$domains" | grep -qxF "$domain"; then
    domains="$domains
$domain"
    api add/domain "{\"domain\": \"$domain\", \"active\": 1, \"aliases\": 1000, \"mailboxes\": 1000, \"defquota\": 1000,
      \"maxquota\": $MAX_QUOTA, \"quota\": $MAX_QUOTA, \"rl_value\": \"\", \"rl_frame\": \"s\"}"
    echo
  fi
  if ! echo "$mailboxes" | grep -qxF "$mailbox"; then
    api add/mailbox "{\"local_part\": \"${mailbox%@*}\", \"domain\": \"$domain\", \"name\": \"${mailbox%@*}\",
      \"quota\": $MAIL_QUOTA, \"active\": 1, \"password\": \"dev\", \"password2\": \"dev\"}"
    echo
  fi
done

# A new default replaces the quota of all mailboxes, but a restart keeps the changes of the user
if [ "$(redis GET WSJ_MAIL_QUOTA)" != "$MAIL_QUOTA" ]; then
  bytes=$((MAIL_QUOTA * 1024 * 1024))
  sql "UPDATE domain SET maxquota = $MAX_QUOTA, quota = $MAX_QUOTA"
  sql "UPDATE mailbox SET quota = $bytes"
  sql "UPDATE templates SET attributes = JSON_SET(attributes, '$.quota', $bytes) WHERE type = 'mailbox'"
  redis SET WSJ_MAIL_QUOTA "$MAIL_QUOTA"
fi

case ",$SERVICES," in
  *,keycloak,*)
    if [ "$(sql "SELECT value FROM identity_provider WHERE \`key\` = 'redirect_url'")" != "$PUBLIC_URL" ]; then
      api edit/identity-provider "{\"items\": [\"identity-provider\"], \"attr\": {\"authsource\": \"keycloak\",
        \"server_url\": \"http://keycloak:8080\", \"realm\": \"WSJ_development\", \"client_id\": \"mailcow\",
        \"client_secret\": \"mailcow\", \"redirect_url\": \"$PUBLIC_URL\", \"version\": \"26.5\",
        \"mailpassword_flow\": 1, \"login_provisioning\": 1, \"default_template\": \"Default\"}}"
      echo
    fi
    sql "UPDATE mailbox SET authsource = 'keycloak' WHERE username = 'dev@wsj.test'"
    ;;
  *)
    sql "DELETE FROM identity_provider WHERE EXISTS
      (SELECT 1 FROM identity_provider WHERE value = 'http://keycloak:8080')"
    sql "UPDATE mailbox SET authsource = 'mailcow' WHERE username = 'dev@wsj.test'"
    ;;
esac
