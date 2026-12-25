# Creates the database with the realm, which a new volume copies, and an archive of the loaded classes. With them, a
# start takes about half the time, and Keycloak needs less memory
set -eu
mkdir -p /opt/keycloak/data/import
cp /tmp/realm.json /opt/keycloak/data/import/
export JAVA_OPTS_APPEND=-XX:ArchiveClassesAtExit=/opt/keycloak/classes.jsa
/opt/keycloak/bin/kc.sh start --optimized --import-realm --hostname=http://localhost &
until (exec 3<> /dev/tcp/127.0.0.1/8080) 2> /dev/null; do
  kill -0 $!
  sleep 0.2
done
kill -TERM $!
wait || true
test -s /opt/keycloak/classes.jsa
