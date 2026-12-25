# Changes the image of Mailcow for development
set -eu

sed -n 's/^x-db-version:.*DB_VERSION=//p' /tmp/mailcow-compose.yml > /db-version
sed -i "s/\${DB_VERSION}/$(cat /db-version)/g" /docker-entrypoint.sh

# There is no DNS server of Mailcow and no spam filter, so do not wait for one and get no rules for the other
sed -i 's/^until dig .*; do/until true; do/' /docker-entrypoint.sh
printf '#!/bin/sh\n' > /usr/local/bin/sa-rules.sh

# The waits are for slower services
sed -i -E 's/^( *)sleep [0-9]+$/\1sleep 0.2/; s/-lt 60 /-lt 600 /' /docker-entrypoint.sh

# Our Redis has no user quota_notify
sed -i "s/username='quota_notify', password=''/password=os.environ['REDISPASS']/" /usr/local/bin/quota_notify.py
# Warnings about the quota
sed -i -E "s/SMTP\('postfix', 5(88|90)/SMTP('mailcatcher', 1025/" /usr/local/bin/quota_notify.py /usr/local/bin/quarantine_notify.py
mkdir -p /etc/sogo /etc/phpfpm /var/vmail_index

# Only containers and this computer reach it: plain text logins are allowed, also without the fixed address of SOGo
sed -i 's/^disable_plaintext_auth = yes/disable_plaintext_auth = no/; /sogo_trusted_ip.conf/d' /etc/dovecot/dovecot.conf

# There is no terminal, and the statistics of the database are not of interest
sed -i -E '/\/dev\/console/d; /^adduser vmail tty/d; s/^(while ! mariadb-admin status .*); do/\1 > \/dev\/null 2>\&1; do/' /docker-entrypoint.sh

# Without Mailcow, there is no database for the users, the quota and the filters
mkdir -p /without-mailcow
mv /tmp/mariadb /without-mailcow/mariadb
ln -s mariadb /without-mailcow/mariadb-admin
chmod +x /without-mailcow/mariadb /start.sh
sed -E 's#file=/etc/dovecot/auth/passwd-verify.lua#file=/etc/dovecot/accounts.lua#
  s#^  args = /etc/dovecot/sql/dovecot-dict-sql-userdb.conf#  args = file=/etc/dovecot/accounts.lua blocking=yes#
  s#^  driver = sql#  driver = lua#; s#dict:Userquota::proxy::sqlquota#count:User quota#
  /^  sieve_(before2|after) = dict:/d; /^dict \{/,/^\}/d; s#^(!include_try) /etc/dovecot/extra.conf#&\n\1 /etc/dovecot/quota.conf#' \
  /etc/dovecot/dovecot.conf > /without-mailcow/dovecot.conf
