# Completion of wsj for zsh, bash and fish, sourced by wsj. It writes code that the shell evaluates, so each
# shell completes files and other commands with its own functions.

complete_help() {
  cat <<'HELP'
Usage: wsj __complete <shell>                  show how to register the completion
       wsj __complete <shell> -- <words...>    code that completes the last word

<shell> is zsh, bash or fish. The words start with wsj. Bash gives all of them as one argument.
COMPLETE=<shell> wsj is the same as wsj __complete <shell>.
HELP
}

# The registration does not need wsj in the PATH and works for each checkout
registration() {
  case "$1" in
    zsh)
      cat <<'ZSH'
compdef -e 'eval "$($~words[1] __complete zsh -- "${(@)words[1,CURRENT]}" 2>/dev/null)"' wsj
ZSH
      ;;
    bash)
      cat <<'BASH'
_wsj() { eval "$("${1/#\~/$HOME}" __complete bash -- "${COMP_LINE:0:COMP_POINT}" 2>/dev/null)"; }
complete -o nospace -F _wsj wsj
BASH
      ;;
    fish)
      cat <<'FISH'
complete -c wsj -f -a '(eval (commandline -opc)[1] __complete fish -- (commandline -opc | string escape) (commandline -ct | string escape) 2>/dev/null | source)'
FISH
      ;;
  esac
}

# Candidates have the form <word><tab><description>. After a word with = at the end, no space follows
all_commands() {
  commands | while read -r name; do printf '%s\t%s\n' "$name" "$(summary_of "$name")"; done
  cat <<'COMMANDS'
help	show the help
down	stop the environment
ps	show the containers
rails	console, logs, bash, routes, seed
test	run the specs
attach	attach to a container
COMMANDS
}

environments() { "$bin/wsj-db" _places 2>/dev/null | grep =; }

selections() { environments | sed -n -e p -e 's/^wt=/code=/p'; }

# The options in the help of wsj-<name>, with their text if it is in the same line
options_of() {
  "$bin/wsj-$1" --help | sed -nE \
    -e 's/^ +(-[a-z], )?(--[a-z-]+)( <[^>]*>)?  +([^ ].*)$/\2	\4/p;t' \
    -e 's/^ +(-[a-z], )?(--[a-z-]+)( <[^>]*>)?$/\2/p'
}

tool_names() { sed -n '/^#/!s/|.*//p' "$bin/../shell/tools.txt" | sort -u; }

mail_settings() { printf '%s\n' --mail-accounts=scripts --mail-accounts=none --mail-quota=none; }

smtp_servers() { printf '%s\n' --smtp-server=mailpit --smtp-server=mailcatcher; }

copy_parts() {
  sed -n 's/^COPY_PARTS="\(.*\)"$/\1 all none/p' "$bin/wsj-setup" | tr ' ' '\n' | sed 's/^/--copy=/'
}

# --with takes a list, so these continue the list in the current word
optional_components() {
  local chosen=--with= component
  case "$current" in --with=*,*) chosen="${current%,*}," ;; esac
  for component in $(sed -n 's/^OPTIONAL_COMPONENTS="\(.*\)"$/\1/p' "$bin/wsj-setup") all none; do
    case ",${chosen#--with=}" in
      *",$component,"*) ;;
      ,?*) case $component in all | none) ;; *) echo "$chosen$component" ;; esac ;;
      *) echo "$chosen$component" ;;
    esac
  done
}

worktree_candidates() {
  case "${1:-}" in
    "")
      cat <<'COMMANDS'
new	create a worktree with an environment
list	show which worktrees are merged
remove	delete a worktree with its database
prune	delete all merged worktrees
COMMANDS
      ;;
    new)
      printf '%s\n' --start --db-from --from
      environments | sed 's/^/--from=/'
      smtp_servers
      mail_settings
      copy_parts
      optional_components
      ;;
    remove) "$bin/wsj-worktree" _names 2>/dev/null ;;
    prune) echo --dry-run ;;
  esac
}

db_candidates() {
  case "${1:-}" in
    "") printf '%s\n' "copy	copy a database" "console	open psql" ;;
    copy)
      case "$current" in
        -*) printf '%s\n' --dry-run --yes --no-restart --help ;;
        *) "$bin/wsj-db" _places 2>/dev/null; printf '%s\n' "file=	a dump" "dir=	the newest dump in a directory" ;;
      esac
      ;;
  esac
}

# candidates [<command> [<arguments>]], those for the word after them
candidates() {
  local name
  case "${1:-}" in
    "") selections; all_commands ;;
    db | worktree) "$1_candidates" "${@:2}" ;;
    rails) printf '%s\n' attach bash console logs routes seed ;;
    update-tools-versions) options_of update-tools-versions; tool_names | sed 's/^/--tool=/' ;;
    env | up) options_of "$1" ;;
    setup) options_of setup; smtp_servers; mail_settings; optional_components ;;
    shell) for name in bash zsh fish ksh; do if command -v "$name" >/dev/null; then echo "$name"; fi; done ;;
  esac
}

print_quoted() { printf ' %q' "$@"; echo; }

candidates_for_zsh() {
  local word description with_space=() without_space=()
  while IFS=$'\t' read -r word description; do
    word="${word//:/\\:}${description:+:$description}"
    case "${word%%:*}" in *=) without_space+=("$word") ;; *) with_space+=("$word") ;; esac
  done
  echo "local -a with_space without_space"
  [ ${#with_space[@]} = 0 ] || echo "with_space=($(print_quoted "${with_space[@]}"))"
  [ ${#without_space[@]} = 0 ] || echo "without_space=($(print_quoted "${without_space[@]}"))"
  echo "_describe wsj with_space -- without_space -S ''"
}

# Bash does not filter the candidates. It replaces only the part of the word after the last COMP_WORDBREAKS.
# The descriptions are only for the keys that show a list: with others, bash would insert them
candidates_for_bash() {
  local word description prefix="" found=() described=()
  case "$current" in *=*) prefix="${current%=*}=" ;; esac
  while IFS=$'\t' read -r word description; do
    [[ "$word" = "$current"* ]] || continue
    described+=("$word${description:+  ($description)}")
    case "$word" in *=) found+=("$word") ;; *) found+=("$word ") ;; esac
  done
  [ ${#found[@]} != 0 ] || return 0
  echo "COMPREPLY=($(print_quoted "${found[@]}"))"
  if [ ${#found[@]} != 1 ]; then
    echo "case \"\${COMP_TYPE:-}\" in 9 | 33 | 63 | 64) COMPREPLY=($(print_quoted "${described[@]}")) ;; esac"
  fi
  if [ -n "$prefix" ]; then
    echo "[[ \$COMP_WORDBREAKS != *=* ]] || COMPREPLY=(\"\${COMPREPLY[@]#$(printf %q "$prefix")}\")"
  fi
}

candidates_for_fish() {
  local word description
  while IFS=$'\t' read -r word description; do
    printf "printf '%%s\\\\t%%s\\\\n' '%s' '%s'\n" "${word//\'/\\\'}" "${description//\'/\\\'}"
  done
}

# bash_paths <-f or -d> <start of the path> [<word before the path>]
bash_paths() {
  echo "local path end tilde='~' prefix=${3:-}"
  cat <<'BASH'
[[ $COMP_WORDBREAKS != *=* ]] || prefix=
while IFS= read -r path; do
  if [ -d "${path/#\~/$HOME}" ]; then end=/; else end=" "; fi
  printf -v path %q "$path"
  COMPREPLY+=("$prefix${path/#\\~/$tilde}$end")
BASH
  echo "done < <(compgen $1 -- $(printf %q "$2"))"
}

# complete_path <file= or dir=>
complete_path() {
  local value="${current#*=}"
  case "$shell $1" in
    "zsh file=") echo "compset -P '*='; _files" ;;
    "zsh dir=") echo "compset -P '*='; _files -/" ;;
    "bash file=") bash_paths -f "$value" file= ;;
    "bash dir=") bash_paths -d "$value" dir= ;;
    "fish file=") echo "__fish_complete_path '${value//\'/\\\'}' | string replace -r '^' file=" ;;
    "fish dir=") echo "__fish_complete_directories '${value//\'/\\\'}' | string replace -r '^' dir=" ;;
  esac
}

# complete_other_command <number of words before it> <yes if its name is the word to complete, or no>
complete_other_command() {
  case "$shell" in
    zsh) echo "shift $1 words; (( CURRENT -= $1 )); _normal" ;;
    # It skips the words with = without counting them
    fish) echo "__fish_complete_subcommand --fcs-skip=2" ;;
    bash)
      echo "local first=0"
      # The functions are part of bash-completion
      cat <<'BASH'
while [ "${COMP_WORDS[first++]}" != exec ]; do :; done
if declare -F _comp_command_offset >/dev/null; then
  compopt +o nospace
  _comp_command_offset "$first"
elif declare -F _command_offset >/dev/null; then
  compopt +o nospace
  _command_offset "$first"
else
BASH
      if [ "$2" = yes ]; then
        echo "COMPREPLY=(\$(compgen -c -- $(printf %q "$current") | sort -u))"
        echo 'COMPREPLY=("${COMPREPLY[@]/%/ }")'
      else
        bash_paths -f "$current"
      fi
      echo fi
      ;;
  esac
}

# complete_words wsj <words...>, writes the code for the last word
complete_words() {
  local count=1 before=()
  shift
  while [[ $# -gt 1 && "$1" = *=* ]]; do shift; count=$((count + 1)); done
  while [ $# -gt 1 ]; do before+=("$1"); shift; done
  current="${1:-}"
  case "${before[*]:0:2} $current" in
    exec*)
      if [ ${#before[@]} != 0 ]; then
        complete_other_command $((count + 1)) "$([ ${#before[@]} = 1 ] && echo yes || echo no)"
        return
      fi
      ;;
    "db copy file="*) complete_path file=; return ;;
    "db copy dir="*) complete_path dir=; return ;;
  esac
  candidates ${before[@]+"${before[@]}"} | "candidates_for_$shell"
}

# complete_wsj <shell> [-- <words...>]
complete_wsj() {
  local words
  shell="${1:-}"
  case "$shell" in
    zsh | bash | fish) ;;
    -h | --help) complete_help; return ;;
    *) fail "the completion supports zsh, bash and fish, see wsj __complete --help" ;;
  esac
  shift
  if [ $# = 0 ]; then registration "$shell"; return; fi
  [ "$1" = -- ] || fail "unknown argument $1, see wsj __complete --help"
  shift
  if [ "$shell" = bash ]; then
    # Without -r, a space after a backslash is part of the word
    read -a words <<<"${1:-}"
    # The word after a space is empty
    case "${1:-}" in *"\\ ") ;; *" ") words+=("") ;; esac
    set -- "${words[@]}"
  fi
  complete_words "$@"
}
