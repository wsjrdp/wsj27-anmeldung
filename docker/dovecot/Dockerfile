# Release 2026-12a
FROM scratch AS mailcow
ADD https://github.com/mailcow/mailcow-dockerized.git#2dbcac6c142f57ee4f2e1ebb7f8fade0b1900be4 /

FROM ghcr.io/mailcow/dovecot:2.3.21.1-6
COPY --from=mailcow /data/conf/dovecot /etc/dovecot
COPY --from=mailcow /data/assets/ssl-example /etc/ssl/mail
COPY --from=mailcow /data/assets/templates /templates
COPY --from=mailcow /data/Dockerfiles/dockerapi/modules/DockerApi.py /usr/local/lib/mailcow/mailcow_commands.py
COPY --from=mailcow /docker-compose.yml /tmp/mailcow-compose.yml
COPY extra.conf /etc/dovecot/extra.conf
COPY accounts.lua /etc/dovecot/
COPY start.sh /
COPY adapt.sh mariadb /tmp/
RUN sh /tmp/adapt.sh && rm /tmp/adapt.sh /tmp/mailcow-compose.yml
ENTRYPOINT ["/start.sh"]
CMD []
