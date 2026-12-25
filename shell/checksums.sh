# The checksums of the files that our scripts copied or generated in an environment. POSIX sh, source
# this file.
#
# .worktrees-config/checksums/<name>.sha256 has the format of sha256sum, with paths from the main checkout. To
# check it there: sha256sum -c .worktrees-config/checksums/<name>.sha256, on macOS also with shasum -a 256 -c
# The name of the main environment is main.

# checksum_list <main checkout> <name>
checksum_list() { echo "$1/.worktrees-config/checksums/$2.sha256"; }

sha256_lines() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi
}

# record_checksums <main checkout> <name> <paths from the main checkout...>
record_checksums() (
  cd "$1"
  list=$(checksum_list . "$2")
  shift 2
  mkdir -p "${list%/*}"
  touch "$list"
  for file in "$@"; do
    line=$(sha256_lines "$file")
    grep -qxF -e "$line" "$list" && continue
    content=$(file=$file awk 'substr($0, 67) != ENVIRON["file"]' "$list")
    printf '%s\n' "$content" "$line" | sed '/^$/d' >"$list"
  done
)

# recorded_files <main checkout> <name>, those that exist
recorded_files() (
  list=$(checksum_list "$1" "$2")
  [ -e "$list" ] || exit 0
  cd "$1"
  cut -c 67- "$list" | while read -r file; do
    case "$2:$file/" in
      *../* | main:worktrees/*) continue ;;
      main:* | "$2:worktrees/$2/"*) ;;
      *) continue ;;
    esac
    if [ -f "$file" ]; then printf '%s\n' "$file"; fi
  done
)

# changed_files <main checkout> <name>, the recorded files with another checksum
changed_files() (
  list=$(checksum_list "$1" "$2")
  cd "$1"
  recorded_files "$1" "$2" | while read -r file; do
    grep -qxF -e "$(sha256_lines "$file")" "$list" || printf '%s\n' "$file"
  done
)

# delete_recorded_files <main checkout> <name of a worktree>, and the list
delete_recorded_files() (
  [ "$2" != main ] || exit 1
  cd "$1"
  recorded_files "$1" "$2" | while read -r file; do rm -f "$file"; done
  rm -f "$(checksum_list "$1" "$2")"
  rmdir .worktrees-config/checksums 2>/dev/null || :
)
