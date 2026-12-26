#!/usr/bin/env bash
#
# Look at and restart the app of an environment. Source this file after environment.sh and find-environment.sh.

source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/../docker/postgres.env"
source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/../docker/rails/migrations.sh"

# compose <directory of the environment> <arguments...>
compose() {
  local dir="$1"
  shift
  docker compose --project-directory "$dir" "$@" </dev/null
}

# is_running <directory of the environment> <service>
is_running() {
  [ -n "$(compose "$1" ps -q --status running "$2" 2>/dev/null)" ]
}

# query <directory of the environment> <database> <sql>
query() {
  compose "$1" exec -T postgres psql -U "$POSTGRES_USER" -d "$2" -qtAc "$3"
}

# applied_migrations <directory of the environment>, the versions
applied_migrations() {
  query "$1" "$POSTGRES_DB" "select version from schema_migrations" | sort
}

# show_new_migrations <directory of the environment> <versions before>
show_new_migrations() {
  local applied new names
  applied="$(applied_migrations "$1")" || fail "cannot read which migrations ran"
  new="$(comm -13 <(echo "$2") <(echo "$applied"))"
  if [ -z "$new" ]; then
    echo "No migrations were necessary"
    return
  fi
  names="$(checkout_migrations "$1")"
  echo "Migrations that ran: $(echo "$new" | wc -l | tr -d ' ')"
  # Only the version if the checkout does not have the file
  join -t _ -a 1 <(echo "$new") <(echo "$names") | sed 's/^/  /'
}

# wait_for_rails <directory of the environment>. A container that fails starts again and again, so its health never
# becomes unhealthy
wait_for_rails() {
  local container state restarts
  container="$(compose "$1" ps -q rails)"
  restarts="$(docker inspect --format '{{.RestartCount}}' "$container")"
  while :; do
    state="$(docker inspect --format '{{.State.Health.Status}} {{.RestartCount}}' "$container")" || return 1
    case "$state" in
      "healthy "*) return 0 ;;
      "starting $restarts") sleep 0.5 ;;
      *) return 1 ;;
    esac
  done
}

# webpack_state <directory of the environment>: ready, failed or nothing during the first compilation
webpack_state() {
  local container
  container="$(compose "$1" ps -aq webpack)"
  # The log also contains the earlier starts of this container
  docker logs --since "$(docker inspect --format '{{.State.StartedAt}}' "$container")" "$container" 2>&1 |
    LC_ALL=C sed -n 's/.*wdm.*: Compiled .*/ready/p; s/.*wdm.*: Failed to compile.*/failed/p' | tail -n 1
}

# wait_for_webpack <directory of the environment>, at most 10 minutes
wait_for_webpack() {
  local state end=$((SECONDS + 600))
  while state="$(webpack_state "$1")" && [ "$state" != ready ]; do
    if [ "$state" = failed ] || [ $SECONDS -ge $end ]; then
      # Without the stack traces and the list of files, which hide the message
      compose "$1" logs --no-log-prefix --tail 500 webpack | grep -vE '^ *at |\[emitted\]' | tail -n 30 >&2
      return 1
    fi
    sleep 1
  done
}

worker_stopped=no

# restart_app <directory of the environment>. Rails runs the missing migrations when it starts
restart_app() {
  local rails=no migrations
  if is_running "$1" rails; then rails=yes; fi

  # The worker must not run while Rails migrates
  if is_running "$1" worker; then
    worker_stopped=yes
    compose "$1" stop worker >/dev/null 2>&1 || fail "the worker does not stop"
  fi
  if [ $rails = yes ]; then
    echo "Restart the app and run the missing migrations"
    migrations="$(applied_migrations "$1")"
    compose "$1" restart rails >/dev/null 2>&1 && wait_for_rails "$1" ||
      fail "Rails does not start. See docker compose logs rails"
    show_new_migrations "$1" "$migrations"
  else
    echo "The app does not run. Missing migrations run when it starts"
  fi
  if [ $worker_stopped = yes ]; then
    compose "$1" start worker >/dev/null 2>&1 || fail "the worker does not start"
    worker_stopped=no
  fi
}

# warn_about_stopped_worker <directory of the environment>, after an error in restart_app
warn_about_stopped_worker() {
  if [ $worker_stopped = yes ]; then
    echo "WARNING The worker of the $(env_name "$1") is stopped. Start it with wsj up" >&2
  fi
}
