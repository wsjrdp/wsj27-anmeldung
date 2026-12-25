#!/bin/bash

set -e

rm -f tmp/pids/server.pid

while [ ! -f ./Wagonfile ]; do
    echo "Waiting for Wagonfile"
    sleep 1
done

while ! bundle check >/dev/null 2>&1; do
    echo -n "."
    sleep 1
done

echo "Running yarn install"
yarn install --no-progress --frozen-lockfile

# Some assets need the tables of the database, and webpack does not repeat a failed compilation
if [ ! -e public/packs/manifest.json ]; then
    echo "Waiting for Rails to finish the migrations"
    until (exec 3<>/dev/tcp/rails/3000) 2>/dev/null; do sleep 1; done
fi

echo "➡️ Handing control over to '$*''"

echo "⚙️  Executing: $@"
exec bundle exec "$@"
