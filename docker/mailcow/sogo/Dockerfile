# Release 2026-12a
FROM scratch AS mailcow
ADD https://github.com/mailcow/mailcow-dockerized.git#2dbcac6c142f57ee4f2e1ebb7f8fade0b1900be4 /

FROM ghcr.io/mailcow/sogo:5.12.14-1
COPY --from=mailcow /data/conf/sogo /etc/sogo
COPY --from=mailcow /data/Dockerfiles/dockerapi/modules/DockerApi.py /usr/local/lib/mailcow/mailcow_commands.py
COPY --from=mailcow /docker-compose.yml /tmp/mailcow-compose.yml
COPY start.sh /
COPY adapt.sh /tmp/
RUN sh /tmp/adapt.sh && rm /tmp/adapt.sh /tmp/mailcow-compose.yml
ENTRYPOINT ["bash", "/start.sh"]
CMD []
