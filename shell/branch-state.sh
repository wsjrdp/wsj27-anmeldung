#!/usr/bin/env bash
#
# Find out whether a branch can be deleted without losing commits. Source this file. It uses origin as it
# was at the last fetch.

# main_branch <repository>, the branch into which our work is merged
main_branch() {
  local branch
  case "$(cd "$1" && pwd -P)" in
    */hitobito) branch="$(cat "$1/../.core-comitish")" ;;
    */hitobito_* | */wsjrdp_scripts) branch="$(git -C "$1" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)" ;;
    *) branch=wsj27 ;;
  esac
  branch="${branch#origin/}"
  echo "${branch:-main}"
}

# is_merged <repository> <branch> <target>, also after a squash or a rebase
is_merged() {
  local base squashed commits
  if git -C "$1" merge-base --is-ancestor "$2" "$3"; then return 0; fi
  base="$(git -C "$1" merge-base "$2" "$3")" || return 1

  # The target has a commit with the same changes for each commit
  commits="$(git -C "$1" cherry "$3" "$2")" || return 1
  # git cherry ignores merge commits, they can contain changes
  if [[ "$commits" != *+* ]] && [ -z "$(git -C "$1" rev-list --merges "$3..$2")" ]; then return 0; fi

  # The target has one commit with all changes
  squashed="$(git -C "$1" -c user.name=wsj -c user.email=wsj@localhost \
    commit-tree -p "$base" -m squashed "$2^{tree}")" || return 1
  case "$(git -C "$1" cherry "$3" "$squashed")" in -*) return 0 ;; esac

  # A merge would change nothing. Git before 2.38 does not have --write-tree
  [ "$(git -C "$1" merge-tree --write-tree "$3" "$2" 2>/dev/null)" = "$(git -C "$1" rev-parse "$3^{tree}")" ]
}

# branch_state <repository> <branch>:
#   main       it is the main branch
#   new        nobody committed to it since its creation, and its commits are elsewhere too
#   merged     the main branch contains its changes
#   contained  another branch contains its commits
#   unmerged   only this branch, or its copy at origin, contains some of its commits
branch_state() {
  local main ref="refs/heads/$2" target created elsewhere
  main="$(main_branch "$1")"
  if [ "$2" = "$main" ]; then echo main; return; fi

  elsewhere="$(git -C "$1" for-each-ref --contains "$ref" --format='%(refname)' refs/heads refs/remotes refs/tags |
    grep -vxF -e "$ref" -e "refs/remotes/origin/$2" || true)"
  created="$(git -C "$1" reflog show --format='%H' "$ref" -- 2>/dev/null | tail -n 1)"
  if [ -n "$elsewhere" ] && [ "$created" = "$(git -C "$1" rev-parse "$ref")" ]; then echo new; return; fi

  for target in "refs/remotes/origin/$main" "refs/heads/$main"; do
    if git -C "$1" show-ref --quiet --verify "$target" && is_merged "$1" "$ref" "$target"; then
      echo merged
      return
    fi
  done
  if [ -n "$elsewhere" ]; then echo contained; else echo unmerged; fi
}

# unmerged_commits <repository> <branch>, their number
unmerged_commits() {
  local target="refs/remotes/origin/$(main_branch "$1")"
  git -C "$1" show-ref --quiet --verify "$target" || target="refs/heads/$(main_branch "$1")"
  git -C "$1" rev-list --count "$target..refs/heads/$2"
}

# delete_branch <repository> <branch>, only if no commits are lost
delete_branch() {
  local state repo
  repo="$(cd "$1" && pwd -P)"
  state="$(branch_state "$1" "$2")"
  case "$state" in
    main) ;;
    unmerged)
      echo "kept branch $2 in ${repo##*/}, commits that are not merged: $(unmerged_commits "$1" "$2")"
      echo "  delete it with: git -C $repo branch -D $2"
      ;;
    *) if git -C "$1" branch -q -D "$2"; then echo "deleted branch $2 in ${repo##*/} ($state)"; fi ;;
  esac
}
