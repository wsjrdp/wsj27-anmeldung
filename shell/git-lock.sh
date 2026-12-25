# worktrees/<name> only contains checkouts. Without a .git file there, git would use the main checkout around
# it. The path in this file does not exist, so git stops with an error. POSIX sh, source this file.

git_lock='gitdir: not-a-repository-use-a-checkout-in-this-directory'

# has_git_lock <directory>
has_git_lock() { [ -f "$1/.git" ] && [ "$(cat "$1/.git")" = "$git_lock" ]; }

# write_git_lock <directory>, never replaces another .git
write_git_lock() { [ -e "$1/.git" ] || printf '%s\n' "$git_lock" >"$1/.git"; }
