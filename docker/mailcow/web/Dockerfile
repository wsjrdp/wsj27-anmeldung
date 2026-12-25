# Release 2026-12a
FROM scratch AS mailcow
ADD https://github.com/mailcow/mailcow-dockerized.git#2dbcac6c142f57ee4f2e1ebb7f8fade0b1900be4 /

# The configuration of Nginx comes from the templates of Mailcow
FROM alpine:3.24 AS nginx-config
RUN apk add --no-cache py3-jinja2
COPY --from=mailcow /data/conf/nginx/templates /etc/nginx/conf.d/templates
COPY --from=mailcow /data/Dockerfiles/nginx/bootstrap.py /
ENV HTTP_PORT=8000 PHPFPMHOST=127.0.0.1 SOGOHOST=\$sogo MAILCOW_HOSTNAME=mailcow SKIP_RSPAMD=y ENABLE_IPV6=false
RUN mkdir -p /etc/nginx/includes /etc/ssl/mail && \
    for skip in n y; do \
      SKIP_SOGO=$skip python3 /bootstrap.py && \
      mv /etc/nginx/includes/sites-default.conf "/etc/nginx/sites-default-skip-sogo-$skip.conf"; \
    done

FROM ghcr.io/mailcow/phpfpm:8.5.14-1
RUN apk add --no-cache nginx
COPY --from=mailcow /data/web /web
COPY --from=mailcow /data/conf/dovecot/auth/mailcowauth.php /mailcowauth/
COPY --from=mailcow /data/conf/dovecot/global_sieve_before /data/conf/dovecot/global_sieve_after /global_sieve/
COPY --from=mailcow /data/conf/phpfpm/crons /crons
COPY --from=mailcow /data/conf/phpfpm/php-fpm.d/pools.conf /usr/local/etc/php-fpm.d/z-pools.conf
COPY --from=mailcow /data/conf/phpfpm/php-conf.d /usr/local/etc/php/conf.d
COPY --from=mailcow /data/assets/ssl-example /etc/ssl/mail
COPY --from=mailcow /data/assets/templates /tpls
COPY --from=mailcow /docker-compose.yml /tmp/mailcow-compose.yml
COPY --from=nginx-config /etc/nginx/*.conf /etc/nginx/
COPY vars.local.inc.php /web/inc/vars.local.inc.php
COPY open-mailbox.php open-admin.php /web/
COPY start.sh seed.sh /
COPY adapt.sh /tmp/
RUN sh /tmp/adapt.sh && rm /tmp/adapt.sh /tmp/mailcow-compose.yml
ENTRYPOINT ["sh", "/start.sh"]
CMD []
