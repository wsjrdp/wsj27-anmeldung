#!/usr/bin/env bash
#
# Find an environment by its name or number. Source this file after environment.sh. It needs $root, the main
# checkout.

fail() {
  echo "ERROR $*" >&2
  exit 1
}

env_name() {
  case "$1" in
    "$root") echo "main environment" ;;
    "$root"/worktrees/*) echo "worktree ${1##*/}" ;;
    *) echo "$1" ;;
  esac
}

list_environments() {
  local dir number
  env_dirs "$root" | while read -r dir; do
    if [ "$dir" = "$root" ]; then printf '  wt=main'; else printf '  wt=%s' "${dir##*/}"; fi
    number="$(env_number "$dir")"
    echo "${number:+ or env=$number}"
  done
}

fail_unknown() {
  fail "$1. The environments are:
$(list_environments)"
}

find_by_name() {
  if [ "$1" = main ]; then
    echo "$root"
  elif [[ "$1" =~ ^[a-z0-9_-]+$ ]] && [ -f "$root/worktrees/$1/docker-compose.yml" ]; then
    echo "$root/worktrees/$1"
  elif [[ "$1" =~ ^[a-z0-9_-]+$ ]] && [ -d "$root/worktrees/$1" ]; then
    fail "wt=$1 has no environment of its own, bin/wsj-setup --worktree did not create it"
  else
    fail_unknown "wt=$1 does not exist"
  fi
}

find_by_number() {
  local dir found=""
  [[ "$1" =~ ^[0-9]+$ ]] || fail "env=$1 is not a number. For a name, use wt=$1"
  while read -r dir; do
    [ "$(env_number "$dir")" = "$1" ] || continue
    [ -z "$found" ] || fail "env=$1 is not unique: $(env_name "$found"), $(env_name "$dir"). Use wt=<name>"
    found="$dir"
  done < <(env_dirs "$root")
  [ -n "$found" ] || fail_unknown "env=$1 does not exist"
  echo "$found"
}
