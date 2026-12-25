# SOGo reads the domains only at the start, so it waits for the first ones
domains=$(tr ',' '\n' <<< "$MAILBOXES" | sed 's/.*@//' | sort -u)
for _ in {1..300}; do
  existing=$(mariadb --skip-ssl --socket=/var/run/mysqld/mysqld.sock -u "$DBUSER" "-p$DBPASS" "$DBNAME" -BN \
    -e 'SELECT domain FROM domain ORDER BY domain' 2> /dev/null)
  [ -z "$(comm -23 <(echo "$domains") <(sort <<< "$existing"))" ] && break
  sleep 0.2
done

rsync -a --delete /usr/local/lib/GNUstep/SOGo/WebServerResources/ /sogo_web/

python3 /usr/local/lib/mailcow/dockerapi.py &
exec /bootstrap-sogo.sh
