FROM quay.io/keycloak/keycloak:26.5

ENV KC_BOOTSTRAP_ADMIN_USERNAME=admin KC_BOOTSTRAP_ADMIN_PASSWORD=admin KC_HTTP_ENABLED=true
# Otherwise it waits 20 s for the other members of a cluster
ENV KC_CACHE=local
# Half of the default memory
ENV JAVA_OPTS="-XX:+UseSerialGC -XX:TieredStopAtLevel=1 -Xms64m -Xmx256m -XX:MaxMetaspaceSize=256m \
  -XX:+ExitOnOutOfMemoryError -Dfile.encoding=UTF-8"

# Browsers show changes of a theme after a minute. The gzip files in the volume would never change
ENV KC_SPI_THEME__DEFAULT=wsj KC_SPI_THEME__WELCOME_THEME=keycloak KC_SPI_THEME__STATIC_MAX_AGE=60 KC_SPI_RESOURCE_ENCODING__GZIP__ENABLED=false
COPY --chown=keycloak theme /opt/keycloak/themes/wsj
COPY prepare.sh realm.json /tmp/
RUN /opt/keycloak/bin/kc.sh build --db=dev-file && bash /tmp/prepare.sh

# Without the relocation, the archive needs 70 MB less memory
ENV JAVA_OPTS_APPEND="-XX:SharedArchiveFile=/opt/keycloak/classes.jsa -XX:+UnlockDiagnosticVMOptions \
  -XX:ArchiveRelocationMode=0"
ENTRYPOINT ["/opt/keycloak/bin/kc.sh", "start", "--optimized"]
