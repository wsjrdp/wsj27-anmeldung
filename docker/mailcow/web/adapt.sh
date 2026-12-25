# Changes the files of Mailcow for development
set -eu

sed -n 's/^x-db-version:.*DB_VERSION=//p' /tmp/mailcow-compose.yml > /db-version

# Redis and the SMTP server are the ones of the environment
grep -rl "'redis-mailcow'" /web /mailcowauth | xargs sed -i "s/'redis-mailcow'/'redis'/"
sed -i "/Host = 'postfix-mailcow'/,/Port = 25/{s/postfix-mailcow/mailcatcher/;s/Port = 25/Port = 1025/}" \
  /web/inc/functions.inc.php

# There is no spam filter. Without these limits, each page of a mailbox shows a warning
sed -i "s/\$default_actions = curl_exec(\$curl);/\$default_actions = '[{\"action\":\"reject\",\"value\":15},{\"action\":\"add header\",\"value\":5}]';/" \
  /web/inc/functions.mailbox.inc.php

for file in functions.inc.php functions.auth.inc.php sessions.inc.php functions.mailbox.inc.php \
  functions.ratelimit.inc.php functions.acl.inc.php
do
  ln -s "/web/inc/$file" "/mailcowauth/$file"
done

# The browser cannot reach http://keycloak:8080, the address for containers
sed -i "/function getBaseAuthorizationUrl\|function getBaseLogoutUrl/,/}/s/\$this->getBaseUrlWithRealm()/getenv('KEYCLOAK_PUBLIC_URL') . '\/realms\/' . \$this->realm/" \
  /web/inc/lib/vendor/stevenmaguire/oauth2-keycloak/src/Provider/Keycloak.php

# PHP workers only while there are requests
sed -i 's/^pm = dynamic/pm = ondemand/; /^pm\.\(start\|min_spare\|max_spare\)_servers/d; s/^access.log = .*/access.log = \/dev\/null/' \
  /usr/local/etc/php-fpm.d/z-pools.conf
find /usr/local/etc/php-fpm.d -type f ! -name z-pools.conf -delete
echo 'date.timezone = Europe/Berlin' > /usr/local/etc/php/conf.d/zzz-timezone.ini
echo 'session.save_handler = redis' > /usr/local/etc/php/conf.d/session_store.ini
echo 'session.save_path = "tcp://redis:6379?auth=${REDISPASS}"' >> /usr/local/etc/php/conf.d/session_store.ini

# The web server is in the same container
sed -i 's/^user .*/user www-data;/; s/^worker_processes .*/worker_processes 1;/; s/phpfpm:9001/127.0.0.1:9001/;
  s#^error_log .*#error_log /dev/stderr warn;#; s#^pid .*#pid /run/nginx.pid;#' /etc/nginx/nginx.conf
sed -i -E 's#^( *)(access_log|error_log) .*#\1\2 /dev/null;#; /Strict-Transport-Security/d' /etc/nginx/sites-default-*.conf
sed -i -E 's#^( +)(access_log|error_log) .*#\1\2 /dev/null;#' /etc/nginx/nginx.conf
echo "document.head.append(Object.assign(document.createElement('script'), { src: '/webmail/mailboxes.js' }))" > /web/js/build/014-menu.js
ln -s /menu/menu.js /web/wsj-menu.js
ln -s /components.json /web/wsj-components.json
echo '/* no own styles */' > /web/css/build/0081-custom-mailcow.css
# The address of SOGo can change, so Nginx looks it up for each request
sed -i -E 's#(proxy_pass http://\$sogo:20000/SOGo/Microsoft-Server-ActiveSync);#\1$is_args$args;#' /etc/nginx/sites-default-*.conf
# /?mailbox=<address> opens a mailbox without its password
sed -i 's#^root /web;#&\nif ($arg_mailbox) { rewrite ^/$ /open-mailbox.php last; }#' /etc/nginx/sites-default-*.conf
sed -i '1i resolver 127.0.0.11 valid=5s; set $sogo mailcow-sogo;' /etc/nginx/sites-default-skip-sogo-n.conf
sed -i "s/getenv('IPV4_NETWORK') . '.248'/gethostbyname(getenv('SOGO_HOST') ?: 'localhost')/" /mailcowauth/mailcowauth.php
mkdir -p /etc/sogo-sso /etc/nginx/includes
printf mailcow-development > /etc/sogo-sso/sogo-sso.pass
chown -R www-data /web/templates/cache /global_sieve /var/lib/nginx
for skip in n y; do
  cp "/etc/nginx/sites-default-skip-sogo-$skip.conf" /etc/nginx/includes/sites-default.conf
  nginx -t
done
