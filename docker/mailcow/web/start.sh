# Sets up the database of Mailcow, then starts PHP and Nginx
set -eu
export DB_VERSION="$(cat /db-version)"
case ",$SERVICES," in
  *,sogo,*) export SKIP_SOGO=n SOGO_HOST=mailcow-sogo ;;
  *) export SKIP_SOGO=y SOGO_HOST= ;;
esac
cp "/etc/nginx/sites-default-skip-sogo-$SKIP_SOGO.conf" /etc/nginx/includes/sites-default.conf

mysql() { mariadb --skip-ssl --socket=/var/run/mysqld/mysqld.sock -u "$DBUSER" "-p$DBPASS" "$DBNAME" -BN "$@"; }
redis() { redis-cli -h redis -a "$REDISPASS" --no-auth-warning "$@" > /dev/null; }

until mysql -e 'SELECT 1' > /dev/null 2>&1; do sleep 0.2; done
until redis PING 2> /dev/null; do sleep 0.2; done

# The password "dev" is allowed
redis HSET PASSWD_POLICY length 3 chars 0 special_chars 0 lowerupper 0 numbers 0
php -f /web/inc/init_db.inc.php

# The database can be a copy of another environment, without the mails
if [ "$(redis-cli -h redis -a "$REDISPASS" --no-auth-warning GET WSJ_ENVIRONMENT)" != "$ENVIRONMENT_NAME" ]; then
  mysql -e "DELETE FROM quota2; DELETE FROM identity_provider WHERE \`key\` = 'access_token'"
  redis SET WSJ_ENVIRONMENT "$ENVIRONMENT_NAME"
fi

php-fpm --daemonize
sh /seed.sh &
exec nginx -g 'daemon off;'
