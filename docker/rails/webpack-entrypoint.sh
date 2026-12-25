#!/bin/bash

set -e

rm -f tmp/pids/server.pid

# Some assets need the tables of the database, and webpack does not repeat a failed compilation. Without it, Rails
# also starts faster
echo "Waiting for Rails"
until (exec 3<>/dev/tcp/rails/3000) 2>/dev/null; do sleep 0.2; done

while [ ! -f ./Wagonfile ]; do
    echo "Waiting for Wagonfile"
    sleep 1
done

while ! BUNDLE_FROZEN=true bundle check >/dev/null 2>&1; do
    echo -n "."
    sleep 1
done

echo "Running yarn install"
yarn install --no-progress --frozen-lockfile

echo "➡️ Handing control over to '$*''"

echo "⚙️  Executing: $@"
ruby /usr/src/app/docker/rails/render_erb.rb
exec bundle exec "$@"
