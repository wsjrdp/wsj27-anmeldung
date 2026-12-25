#!/usr/bin/env bash
#
# Environment for tools on the host: Ruby, the gems of the wagon, the Python environment of the scripts,
# the PostgreSQL tools and the database. Source this file, with or without direnv: use neither its functions
# nor variables without a default.
#
# For your own values, create .host-env.local in the main checkout. It is loaded last.

source "$(dirname "${BASH_SOURCE[0]}")/environment.sh"

# path_remove <function>, removes each entry of the PATH for which the function is true
path_remove() {
  local rest="$PATH:" entry kept=""
  while [ -n "$rest" ]; do
    entry="${rest%%:*}"
    rest="${rest#*:}"
    if ! "$1" "$entry"; then kept="$kept:$entry"; fi
  done
  PATH="${kept#:}"
}

path_first() {
  [ -d "$1" ] || return 0
  is_new_entry() { [ "$1" = "$new_entry" ]; }
  local new_entry="$1"
  path_remove is_new_entry
  PATH="$1:$PATH"
}

# activate_python <directory of the Python environment>, instead of any other one
activate_python() {
  is_python_environment() { [ -f "$1/../pyvenv.cfg" ]; }
  path_remove is_python_environment
  unset VIRTUAL_ENV VIRTUAL_ENV_PROMPT
  if [ -d "$1" ]; then
    export VIRTUAL_ENV="$1"
    path_first "$1/bin"
  fi
}

# load_host_env <main checkout> <directory of the environment>
load_host_env() {
  local root="$1" dir="$2" own_root rbenv_root ruby_api name="" pg_bin
  # The containers get their values from docker/rails/env
  case "$root" in /usr/src/app*) return 0 ;; esac

  own_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

  is_from_checkout() { case "$1" in "$root"/*) true ;; *) false ;; esac; }
  path_remove is_from_checkout

  # Client tools that fit the postgres image. The default version of brew is newer
  for pg_bin in /opt/homebrew/opt/postgresql@16/bin /usr/lib/postgresql/16/bin; do
    if [ -d "$pg_bin" ]; then path_first "$pg_bin"; break; fi
  done

  # Ruby. The core has a .ruby-version of its own, RBENV_VERSION takes precedence
  export RBENV_VERSION="$(cat "$own_root/.ruby-version")"
  rbenv_root="${RBENV_ROOT:-$HOME/.rbenv}"
  ruby_api="${RBENV_VERSION%.*}.0"
  path_first "$rbenv_root/shims"

  # The gems of the wagon
  export GEM_HOME="$root/hitobito_wsjrdp_2027/.bundle/ruby/${ruby_api}"
  export GEM_PATH="$GEM_HOME:${rbenv_root}/versions/${RBENV_VERSION}/lib/ruby/gems/${ruby_api}"
  path_first "$GEM_HOME/bin"

  export RAILS_DB_HOST=127.0.0.1
  export RAILS_DB_PORT="$(postgres_port "$dir")"
  export RAILS_DB_USERNAME=hitobito
  export RAILS_DB_PASSWORD=hitobito

  # The database that wsj test wsjrdp_2027 creates
  if [ "$dir" != "$root" ]; then name="$(basename "$dir" | tr - _)_"; fi
  export RAILS_TEST_DB_NAME="hitobito_test_${name}wsjrdp_2027"
  # Rails must not load the schema again, wsj test does it
  export DISABLE_TEST_SCHEMA_MAINTENANCE=1
  # Stops rspec if the name of the test database is wrong
  export SPEC_OPTS="--require $own_root/docker/rails/require_test_database.rb"

  # The scripts find their config from each directory
  export WSJRDP_SCRIPTS_CONFIG_DIR="$dir/wsjrdp_scripts"
  activate_python "$dir/wsjrdp_scripts/.venv"

  # The components of the environment and the URLs of their pages
  export WSJ_COMPONENTS_FILE="$(components_file "$root" "$dir")"

  # The commands hit and wsj, in a worktree its own version
  path_first "$root/.bin"
  if [ "$dir" != "$root" ]; then path_first "$dir/wsj27-anmeldung/.bin"; fi

  export WSJ_HOST_ENV="$dir"
  if [ -f "$root/.host-env.local" ]; then source "$root/.host-env.local"; fi
}

# use_host_env, for the environment of the current directory if it is not active yet
use_host_env() {
  local root dir
  root="$(main_checkout "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)")"
  dir="$(environment_dir "$root")"
  if [ "${WSJ_HOST_ENV:-}" != "$dir" ]; then load_host_env "$root" "$dir"; fi
}
