# Completion of wsj for bash and zsh. Source it in ~/.bashrc, or in ~/.zshrc after compinit:
#
#   source ~/projects/wsj27-anmeldung/shell/wsj-completion.sh
#
# Bash also has to read the parts for zsh, so they use only syntax that both know.

_wsj_bin="$(cd "$(dirname "${BASH_SOURCE:-$0}")/../bin" && pwd)"

# _wsj_words <command>, the words that can follow it
_wsj_words() {
  local shell
  case "$1" in
    commands) echo "$("$_wsj_bin/wsj" _commands) help up down ps rails test attach" ;;
    db) echo "copy console" ;;
    worktree) echo "new list remove prune" ;;
    worktree-new) echo "--start --db-from --from"; _wsj_words smtp-servers; _wsj_words environments | sed 's/^/--from=/' ;;
    worktree-remove) "$_wsj_bin/wsj-worktree" _names 2>/dev/null ;;
    worktree-prune) echo "--dry-run" ;;
    rails) echo "attach bash console logs routes seed" ;;
    setup) "$_wsj_bin/wsj-setup" --help | grep -oE '^ +--[a-z-]+'; _wsj_words smtp-servers ;;
    smtp-servers) echo "--smtp-server=mailcatcher --smtp-server=mailpit" ;;
    shell) for shell in bash zsh fish ksh; do if command -v "$shell" >/dev/null; then echo "$shell"; fi; done ;;
    copy) echo "--dry-run --yes --no-restart --help" ;;
    places) "$_wsj_bin/wsj-db" _places 2>/dev/null ;;
    environments) _wsj_words places | grep = ;;
    selections) _wsj_words environments | sed -n -e p -e 's/^wt=/code=/p' ;;
  esac
}

_wsj_bash() {
  local line word kind="" path i args
  # COMP_WORDS is split at each =, so take the words from the line
  line="${COMP_LINE:0:COMP_POINT}"
  word="${line##* }"
  read -ra args <<<"$line"
  [ -n "$word" ] || args+=("")
  COMPREPLY=()
  while [ "${#args[@]}" -gt 2 ]; do
    case "${args[1]}" in wt=* | env=* | code=*) args=("${args[0]}" "${args[@]:2}") ;; *) break ;; esac
  done

  if [ "${#args[@]}" = 2 ]; then
    COMPREPLY=($(compgen -W "$(_wsj_words selections) $(_wsj_words commands)" -- "$word"))
  elif [ "${args[1]}" = exec ]; then
    [ "${#args[@]}" != 3 ] || COMPREPLY=($(compgen -c -- "$word"))
  elif [ "${args[1]}" = worktree ] && [ "${#args[@]}" -gt 3 ]; then
    COMPREPLY=($(compgen -W "$(_wsj_words "worktree-${args[2]}")" -- "$word"))
  elif [ "${args[1]}" != db ] || [ "${#args[@]}" = 3 ]; then
    COMPREPLY=($(compgen -W "$(_wsj_words "${args[1]}")" -- "$word"))
  elif [ "${args[2]}" = copy ]; then
    case "$word" in
      file=* | dir=*)
        kind="${word%%=*}="
        while IFS= read -r path; do
          # The quotes keep the ~ for the comparison
          if [ -d "${path/#"~"/$HOME}" ]; then path="$path/"; elif [ "$kind" = dir= ]; then continue; fi
          COMPREPLY+=("$kind$path")
        done < <(compgen -f -- "${word#*=}")
        ;;
      -*) COMPREPLY=($(compgen -W "$(_wsj_words copy)" -- "$word")) ;;
      *) COMPREPLY=($(compgen -W "$(_wsj_words places) file= dir=" -- "$word")) ;;
    esac
  fi

  for i in "${!COMPREPLY[@]}"; do
    case "${COMPREPLY[i]}" in
      *= | */) ;;
      *) COMPREPLY[i]="${COMPREPLY[i]} " ;;
    esac
    # Bash replaces only the part after the last =
    if [[ "$COMP_WORDBREAKS" = *=* ]] && [[ "$word" = *=* ]]; then
      COMPREPLY[i]="${COMPREPLY[i]#"${word%"${word##*=}"}"}"
    fi
  done
}

_wsj_zsh() {
  while [ "$CURRENT" -gt 2 ]; do
    case "${words[2]}" in
      wt=* | env=* | code=*) words=("${words[1]}" "${words[@]:2}"); CURRENT=$((CURRENT - 1)) ;;
      *) break ;;
    esac
  done
  if [ "$CURRENT" = 2 ]; then
    compadd -- $(_wsj_words commands | xargs -n 1) $(_wsj_words selections)
    return
  elif [ "${words[2]}" = exec ]; then
    words=("${words[@]:2}")
    CURRENT=$((CURRENT - 2))
    _normal
    return
  elif [ "${words[2]}" = worktree ] && [ "$CURRENT" -gt 3 ]; then
    compadd -- $(_wsj_words "worktree-${words[3]}" | xargs -n 1)
    return
  elif [ "${words[2]}" != db ] || [ "$CURRENT" = 3 ]; then
    compadd -- $(_wsj_words "${words[2]}" | xargs -n 1)
    return
  elif [ "${words[3]}" != copy ]; then
    return
  fi
  case "$PREFIX" in
    file=*) compset -P '*=' && _files ;;
    dir=*) compset -P '*=' && _files -/ ;;
    -*) compadd -- $(_wsj_words copy | xargs -n 1) ;;
    *)
      compadd -- $(_wsj_words places)
      compadd -S "" -- file= dir=
      ;;
  esac
}

if [ -n "${ZSH_VERSION:-}" ]; then
  compdef _wsj_zsh wsj
elif [ -n "${BASH_VERSION:-}" ]; then
  complete -o nospace -F _wsj_bash wsj
fi
