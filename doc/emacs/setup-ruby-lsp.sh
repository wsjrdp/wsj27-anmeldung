#!/usr/bin/env bash
#
# Set up the language server ruby-lsp for the core and the wagon.
#
#   doc/emacs/setup-ruby-lsp.sh
#
# You can run it again: it does only the missing steps.

set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
CORE_DIR="$ROOT_DIR/hitobito"
WAGON_DIR="$ROOT_DIR/hitobito_wsjrdp_2027"

log() { printf '\n==> %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

# Load the environment from .envrc
if [ -z "${SETUP_RUBY_LSP_ENV:-}" ] && command -v direnv >/dev/null; then
  export SETUP_RUBY_LSP_ENV=1
  exec direnv exec "$ROOT_DIR" "$ROOT_DIR/doc/emacs/setup-ruby-lsp.sh" "$@"
fi

[ -n "${GEM_HOME:-}" ] || die "GEM_HOME is not set. Install direnv and run: direnv allow"
for dir in "$CORE_DIR" "$WAGON_DIR"; do
  [ -d "$dir" ] || die "$dir does not exist. Run: bin/setup-wsj27"
done

# rbenv and bundler use the current directory
cd "$ROOT_DIR"

log "Environment"
want_ruby=$(cat .ruby-version)
have_ruby=$(ruby -e 'print RUBY_VERSION')
[ "$have_ruby" = "$want_ruby" ] ||
  die "ruby $have_ruby is active ($(command -v ruby)), expected $want_ruby. To install it, run: rbenv install $want_ruby"
echo "    ruby      $have_ruby"
echo "    GEM_HOME  $GEM_HOME"

log "ruby-lsp gem"
# --conservative keeps an installed version
gem install --conservative --no-document ruby-lsp
echo "    $(ruby-lsp --version)"

log "Gemfile of the workspace"
LINK_TARGET=doc/emacs/Gemfile
if [ "$(readlink Gemfile || true)" = "$LINK_TARGET" ]; then
  echo "    symlink exists"
elif [ -e Gemfile ] && [ ! -L Gemfile ]; then
  die "$ROOT_DIR/Gemfile is not a symlink. Move it away first"
else
  ln -sfn "$LINK_TARGET" Gemfile
  echo "    linked to $LINK_TARGET"
fi

# Use the same gem versions as the containers
if [ -f Gemfile.lock ]; then
  echo "    Gemfile.lock exists"
elif [ -f "$WAGON_DIR/Gemfile.lock" ]; then
  cp "$WAGON_DIR/Gemfile.lock" Gemfile.lock
  echo "    Gemfile.lock copied from the wagon"
fi

log "bundle install"
bundle install

log "Ignore .ruby-lsp/ in the core"
# ruby-lsp creates it if you start it in the core. The core must not change
exclude="$(git -C "$CORE_DIR" rev-parse --absolute-git-dir)/info/exclude"
if grep -qxF '.ruby-lsp/' "$exclude" 2>/dev/null; then
  echo "    already ignored"
else
  mkdir -p "$(dirname "$exclude")"
  echo '.ruby-lsp/' >>"$exclude"
  echo "    added to $exclude"
fi

log "Index the workspace (this takes a moment)"
ruby-lsp --doctor >/dev/null || die "ruby-lsp --doctor failed"
echo "    ok"

log "Done"
cat <<EOF

One manual step in Emacs: open a Ruby file of the core or the wagon. Answer the
question "Import project root" with

    $ROOT_DIR

See doc/emacs/README.md for more.
EOF
