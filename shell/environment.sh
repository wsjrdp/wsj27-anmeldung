#!/usr/bin/env bash
#
# Find the environment for the current directory: the main one, or one in worktrees/<name> with containers
# of its own. Source this file.

# main_checkout <directory>, the main checkout, also from the copy in worktrees/<name>/wsj27-anmeldung
main_checkout() {
  echo "${1%/worktrees/*/wsj27-anmeldung}"
}

# environment_dir <main checkout>, the project directory for docker compose
environment_dir() {
  local here rest
  # Not the builtin pwd: on macOS, it keeps upper and lower case as in the cd before
  here="$(/bin/pwd -P)"
  rest="${here#"$1"/worktrees/}"
  if [ "$rest" != "$here" ] && [ -f "$1/worktrees/${rest%%/*}/docker-compose.yml" ]; then
    echo "$1/worktrees/${rest%%/*}"
  else
    echo "$1"
  fi
}

# env_value <directory of the environment> <variable>, from its .env
env_value() {
  [ ! -e "$1/.env" ] || sed -n "s/^$2=//p" "$1/.env" | tail -n 1 | tr -d "\"' \r"
}

postgres_port() {
  local port
  port="$(env_value "$1" DEV_POSTGRES_PORT)"
  echo "${port:-5432}"
}

# The number of an environment. It is empty if the offset of the ports is not a multiple of 10000
env_number() {
  local number offset
  number="$(env_value "$1" DEV_ENV_ID)"
  offset=$(($(postgres_port "$1") - 5432))
  if [ -z "$number" ] && [ $((offset % 10000)) = 0 ]; then number=$((offset / 10000)); fi
  echo "$number"
}

# env_dirs <main checkout>, the directories of all environments, the main one first
env_dirs() {
  local compose_file
  echo "$1"
  for compose_file in "$1"/worktrees/*/docker-compose.yml; do
    [ ! -e "$compose_file" ] || dirname "$compose_file"
  done
}

# components_file <main checkout> <directory of the environment>, describes its components and web pages
components_file() {
  if [ "$1" = "$2" ]; then echo "$1/docker/components.json"; else echo "$2/wsj27-anmeldung/docker/components.json"; fi
}
