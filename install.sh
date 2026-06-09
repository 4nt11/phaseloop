#!/usr/bin/env bash
# Install phaseloop skills into ~/.claude/skills/
# Usage: ./install.sh [--web | --python]   (default: both)
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/skills"
DEST="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"

want_py=1; want_web=1
case "${1:-}" in
  --web)    want_py=0 ;;
  --python) want_web=0 ;;
  "")       ;;
  *) echo "usage: $0 [--web | --python]" >&2; exit 2 ;;
esac

mkdir -p "$DEST"
install_one() {
  local name="$1"
  rm -rf "${DEST:?}/$name"
  cp -r "$SRC/$name" "$DEST/$name"
  echo "  installed $name -> $DEST/$name"
}

echo "Installing phaseloop skills:"
[ "$want_py"  -eq 1 ] && install_one phaseloop-py
[ "$want_web" -eq 1 ] && install_one phaseloop-web
echo "Done. Available as /phaseloop-py and/or /phaseloop-web in your next turn."
