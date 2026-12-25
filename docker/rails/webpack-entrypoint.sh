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

echo "➡️ Handing control over to '$*''"

echo "⚙️  Executing: $@"
exec bundle exec "$@"
