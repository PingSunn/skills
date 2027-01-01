#!/usr/bin/env bash
# Usage: background.sh (run by launchd or cron; launchd also starts it when a file lands in the queue)
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"

exec 6>>"$PS_WIKI_STATE/background.flock"
try_flock 6 || exit 0

work="$PS_WIKI_STATE/work"
mkdir -p "$work" "$PS_WIKI_STATE/failed"
find "$work" -type f -mtime +6 -exec mv {} "$PS_WIKI_STATE/failed/" \;
mv "$PS_WIKI_STATE/queue"/* "$work/" 2>/dev/null
configured || { echo "no valid $CONFIG; nothing was captured" >&2; exit 1; }

failed=0
for request in "$work"/*.json; do
  [ -f "$request" ] || continue
  json="$(cat "$request")"
  if bash "$here/capture-run.sh" "$(json_field .session_id "$json")" "$(json_field .transcript_path "$json")" "$(json_field .cwd "$json")" </dev/null 6>&-; then
    rm -f "$request"
  else
    failed=1
  fi
done

bash "$here/notion-push.sh" </dev/null 6>&- || failed=1
exit "$failed"
