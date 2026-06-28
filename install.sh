#!/usr/bin/env bash
# Installer for tmux-open-path.
# Copies the script to a bin dir and prints the tmux.conf lines to add.
# Non-destructive: it never edits your ~/.tmux.conf for you.
#
#   ./install.sh            # install to ~/.local/bin
#   PREFIX=~/bin ./install.sh
set -eu

PREFIX=${PREFIX:-$HOME/.local/bin}
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/tmux-open-path"

mkdir -p "$PREFIX"
cp "$SRC" "$PREFIX/tmux-open-path"
chmod 0755 "$PREFIX/tmux-open-path"
echo "Installed: $PREFIX/tmux-open-path"

case ":$PATH:" in
  *":$PREFIX:"*) : ;;
  *) echo "WARNING: $PREFIX is not in your PATH — add it to your shell rc." ;;
esac

cat <<EOF

Add to ~/.tmux.conf, then reload with: tmux source-file ~/.tmux.conf

  set -g mouse on
  bind -n DoubleClick1Pane   run-shell -b "$PREFIX/tmux-open-path h #{mouse_x} #{mouse_y} '#{pane_current_path}' #{pane_id}"
  bind -n M-DoubleClick1Pane run-shell -b "$PREFIX/tmux-open-path v #{mouse_x} #{mouse_y} '#{pane_current_path}' #{pane_id}"

  Double-click a path      -> side-by-side split (-h)
  Alt + double-click       -> top/bottom split  (-v)

Editor defaults to nvim; override with TMUX_OPEN_EDITOR in your environment.
EOF
