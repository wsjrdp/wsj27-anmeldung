# Changes the image of Mailcow for development
set -eu

db_version=$(sed -n 's/^x-db-version:.*DB_VERSION=//p' /tmp/mailcow-compose.yml)
resources=/usr/local/lib/GNUstep/SOGo/WebServerResources
cd /etc/sogo
cp custom-favicon.ico "$resources/img/sogo.ico"
cp custom-shortlogo.svg "$resources/img/sogo-compact.svg"
cp custom-fulllogo.svg "$resources/img/sogo-full.svg"
cp custom-fulllogo.png "$resources/img/sogo-logo.png"
cp custom-theme.js "$resources/js/theme.js"
cp custom-sogo.js "$resources/js/custom-sogo.js"
echo "document.head.append(Object.assign(document.createElement('script'), { src: '/webmail/mailboxes.js' }))" >> "$resources/js/custom-sogo.js"

# Three workers instead of 20, the log goes to the log of the container. Mailpit needs no login
sed -i -E 's/(WOWorkersCount = )"20"/\1"3"/; s#(WOLogFile = )"[^"]*"#\1"-"#; /SOGoSMTPAuthenticationType/d;
  s/SOGoLanguage = English/SOGoLanguage = German/' sogo.conf

# Names instead of the fixed addresses, no copy of the web files, no backup, short waits
sed -i -E "s/\\\$\{DB_VERSION\}/$db_version/g; s/\\\$\{IPV4_NETWORK\}\.250/dovecot/;
  s#smtp://\\\$\{IPV4_NETWORK\}\.253:588/[^<]*#smtp://mailcatcher:1025#;
  /^# Wait until port becomes free/,/^done/d; /^rsync /d; /^chown -R sogo:sogo \/sogo_backup/d;
  s/^( *)sleep [0-9]+$/\1sleep 0.2/; s/^(while ! mariadb-admin status .*); do/\1 > \/dev\/null 2>\&1; do/" /bootstrap-sogo.sh
