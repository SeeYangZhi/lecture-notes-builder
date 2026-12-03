#!/usr/bin/env bash
# install.sh -- link both skills into Claude's skills folder and put the
# `transcribe` command on your PATH.
#
#   ./install.sh              # link (re-running is safe)
#   ./install.sh --uninstall  # remove the links again
#
# Links, not copies: `git pull` in this folder updates everything.
# Override the destinations with SKILLS_DIR and BIN_DIR if yours differ.
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
SKILLS_DIR="${SKILLS_DIR:-$HOME/.claude/skills}"
BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"
MODE="${1:-install}"

# link <target> <link path>
link() {
  target="$1"; dest="$2"
  if [ -L "$dest" ]; then
    rm "$dest"
  elif [ -e "$dest" ]; then
    echo "skipped: $dest already exists and is not a link (move it away first)" >&2
    return 0
  fi
  ln -s "$target" "$dest"
  echo "linked:  $dest -> $target"
}

# unlink <target> <link path> -- only removes links that point into this repo
unlink_ours() {
  target="$1"; dest="$2"
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$target" ]; then
    rm "$dest"
    echo "removed: $dest"
  fi
}

case "$MODE" in
  install)
    mkdir -p "$SKILLS_DIR" "$BIN_DIR"
    for skill in lecture-notes-builder lecture-transcriber; do
      link "$REPO/skills/$skill" "$SKILLS_DIR/$skill"
    done
    chmod +x "$REPO/skills/lecture-transcriber/scripts/transcribe.sh"
    link "$REPO/skills/lecture-transcriber/scripts/transcribe.sh" "$BIN_DIR/transcribe"
    case ":$PATH:" in
      *":$BIN_DIR:"*) ;;
      *) echo "note: $BIN_DIR is not on your PATH; add it to use \`transcribe\` directly" ;;
    esac
    ;;
  --uninstall|uninstall)
    for skill in lecture-notes-builder lecture-transcriber; do
      unlink_ours "$REPO/skills/$skill" "$SKILLS_DIR/$skill"
    done
    unlink_ours "$REPO/skills/lecture-transcriber/scripts/transcribe.sh" "$BIN_DIR/transcribe"
    ;;
  *)
    echo "usage: ./install.sh [--uninstall]" >&2
    exit 1
    ;;
esac
