#!/usr/bin/env bash
set -uo pipefail
SCRUB=/root/.claude/plugins/log-scrubber/scripts/scrub.py
DIR=/root/.claude/projects
STATE=/var/lib/claude-scrub-state
mkdir -p "$STATE" "$DIR"
while true; do
  find "$DIR" -type f -name '*.jsonl' -print0 2>/dev/null | \
  while IFS= read -r -d '' f; do
    mtime=$(stat -c %Y "$f" 2>/dev/null) || continue
    key=$(printf '%s' "$f" | md5sum | cut -d' ' -f1)
    last=$(cat "$STATE/$key" 2>/dev/null || echo "")
    if [ "$mtime" != "$last" ]; then
      python3 "$SCRUB" "$f" 2>&1 | logger -t claude-scrub || true
      printf '%s' "$(stat -c %Y "$f" 2>/dev/null || echo "$mtime")" > "$STATE/$key"
    fi
  done
  sleep 2
done
