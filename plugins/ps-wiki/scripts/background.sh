#!/usr/bin/env bash
# Usage: background.sh (run by launchd: every 15 minutes, and when a file lands in the queue)
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"

work="$PS_WIKI_STATE/work"
mkdir -p "$work"
find "$work" -type f -mtime +0 -delete
mv "$PS_WIKI_STATE/queue"/* "$work/" 2>/dev/null
rm -f "$work/sync"
wiki_ready || exit 0

bash "$here/sync.sh" push

for request in "$work"/*.json; do
  [ -f "$request" ] || continue
  json="$(cat "$request")"
  bash "$here/capture-run.sh" "$(json_field .session_id "$json")" "$(json_field .transcript_path "$json")" "$(json_field .cwd "$json")" </dev/null \
    && rm -f "$request"
done
exit 0
