#!/bin/sh
# Starts Dovecot with the users of Mailcow, or without a database
set -eu

case ",$SERVICES," in
  *,mailcow,*)
    python3 /usr/local/lib/mailcow/dockerapi.py &
    exec /docker-entrypoint.sh dovecot -F
    ;;
esac

export PATH="/without-mailcow:$PATH"
cp /without-mailcow/dovecot.conf /etc/dovecot/dovecot.conf
printf 'plugin {\n  quota_vsizes = yes\n  quota_rule = *:storage=%sM\n}\n' "$(echo "$MAIL_QUOTAS" | sed 's/^\*=\([0-9]*\).*/\1/')" > /etc/dovecot/quota.conf
echo "$MAIL_QUOTAS" | tr ',' '\n' | sed 1d > /etc/dovecot/quotas
for mailbox in $(echo "$MAILBOXES" | tr ',' ' '); do
  install -d -o vmail -g vmail "/var/vmail/${mailbox#*@}" "/var/vmail/${mailbox#*@}/${mailbox%@*}"
done
exec /docker-entrypoint.sh dovecot -F
