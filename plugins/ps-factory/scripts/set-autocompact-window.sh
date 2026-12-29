#!/usr/bin/env bash
# Sets Claude Code's autoCompactWindow in the user settings so ps-factory roles compact early (ADR 0013).
# Usage: set-autocompact-window.sh [--check] <tokens> [settings.json]
# Lowers the top-level autoCompactWindow and any modelSettings.<model>.autoCompactWindow that is "auto"
# or above <tokens>; never raises one that is already at or below it. Keeps a backup; safe to run again.
# --check only reports, and exits 1 when a change is recommended.
set -euo pipefail

check=0
if [ "${1:-}" = "--check" ]; then check=1; shift; fi
target="${1:-}"
settings="${2:-$HOME/.claude/settings.json}"

case "$target" in
  ''|*[!0-9]*) echo "Usage: $0 [--check] <tokens> [settings.json]" >&2; exit 2 ;;
esac
if [ "$target" -lt 100000 ] || [ "$target" -gt 1000000 ]; then
  echo "autoCompactWindow must be 100000 to 1000000 tokens, got $target." >&2
  exit 2
fi

if [ -n "${CLAUDE_CODE_AUTO_COMPACT_WINDOW:-}" ]; then
  echo "Note: CLAUDE_CODE_AUTO_COMPACT_WINDOW=$CLAUDE_CODE_AUTO_COMPACT_WINDOW is set in this environment and overrides the setting."
fi

if [ -f "$settings" ]; then
  current=$(cat "$settings")
else
  current='{}'
fi

stale=$(jq -r --argjson t "$target" '
  def high: . == null or . == "auto" or ((type == "number") and . > $t);
  [ (if (.autoCompactWindow | high) then "autoCompactWindow=\(.autoCompactWindow // "unset")" else empty end),
    ((.modelSettings // {}) | to_entries[]
      | select(.value | type == "object" and has("autoCompactWindow"))
      | select(.value.autoCompactWindow | high)
      | "modelSettings.\(.key).autoCompactWindow=\(.value.autoCompactWindow)") ]
  | .[]' <<<"$current")

if [ -z "$stale" ]; then
  echo "autoCompactWindow in $settings is already at or below $target: nothing to change."
  exit 0
fi

echo "Above the recommended $target tokens in $settings:"
# shellcheck disable=SC2001
sed 's/^/  /' <<<"$stale"
[ "$check" -eq 1 ] && exit 1

if [ -f "$settings" ]; then
  cp "$settings" "$settings.bak-ps-factory-autocompact"
  backup_note=" (backup: $settings.bak-ps-factory-autocompact)"
else
  mkdir -p "$(dirname "$settings")"
  backup_note=""
fi

tmp=$(mktemp)
jq --argjson t "$target" '
  def high: . == null or . == "auto" or ((type == "number") and . > $t);
  (if (.autoCompactWindow | high) then .autoCompactWindow = $t else . end)
  | if (.modelSettings | type) == "object" then
      .modelSettings |= with_entries(
        if (.value | type == "object" and has("autoCompactWindow")) and (.value.autoCompactWindow | high)
        then .value.autoCompactWindow = $t else . end)
    else . end
' <<<"$current" > "$tmp"
mv "$tmp" "$settings"

echo "Set autoCompactWindow to $target in $settings$backup_note"
