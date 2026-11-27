#!/usr/bin/env bash
set -euo pipefail

if [[ "$OSTYPE" != "linux-gnu"* ]]; then
  echo "Error: This installer is strictly for Linux (systemd required)."
  exit 1
fi
if [ "$(id -u)" -ne 0 ]; then
  echo "Error: Please run as root (sudo ./install.sh)."
  exit 1
fi

TARGET_USER="${SUDO_USER:-root}"
TARGET_HOME=$(getent passwd "$TARGET_USER" | cut -d: -f6)
DEFAULT_CLAUDE_DIR="$TARGET_HOME/.claude"
CLAUDE_DIR="${CLAUDE_HOME:-$DEFAULT_CLAUDE_DIR}"

if [ ! -d "$CLAUDE_DIR" ]; then
  read -r -p "Enter path to .claude directory (or press Enter to create default): " USER_INPUT
  [ -n "$USER_INPUT" ] && CLAUDE_DIR="$USER_INPUT"
  mkdir -p "$CLAUDE_DIR"
fi

PROJECTS_DIR="${CLAUDE_PROJECTS:-$CLAUDE_DIR/projects}"
mkdir -p "$PROJECTS_DIR"
SCRIPTS_DIR="$CLAUDE_DIR/plugins/log-scrubber/scripts"
STATE_DIR="/var/lib/claude-scrub-state"
SVC="claude-scrub-watch.service"
SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

mkdir -p "$SCRIPTS_DIR" "$STATE_DIR"

sed -e "s|/root/.claude/plugins/log-scrubber/scripts/scrub.py|$SCRIPTS_DIR/scrub.py|g" \
    -e "s|/root/.claude/projects|$PROJECTS_DIR|g" \
    "$SRC/watcher.sh" > "$SCRIPTS_DIR/watcher.sh"

cp "$SRC/scrub.py" "$SCRIPTS_DIR/scrub.py"
chmod 0755 "$SCRIPTS_DIR/scrub.py" "$SCRIPTS_DIR/watcher.sh"
python3 -c "import ast; ast.parse(open('$SCRIPTS_DIR/scrub.py').read()); print('  scrub.py syntax OK')"

sed -e "s|/root/.claude/plugins/log-scrubber/scripts/watcher.sh|$SCRIPTS_DIR/watcher.sh|g" \
    "$SRC/$SVC" > "/etc/systemd/system/$SVC"
systemctl daemon-reload
systemctl enable --now "$SVC"
sleep 2
systemctl is-active --quiet "$SVC" && echo "  Watcher ACTIVE" || { journalctl -u "$SVC" -n 20 --no-pager; exit 1; }
