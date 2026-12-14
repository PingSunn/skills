#!/usr/bin/env bash
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"
capture_guard

input="$(cat 2>/dev/null || true)"
sid="$(session_key "$(json_field .session_id "$input")")"
rm -f "$PS_WIKI_STATE/pending-$sid" "$PS_WIKI_STATE/pending-$sid.since"

wiki_ready || exit 0
bash "$here/capture.sh" <<<"$input"
nohup bash "$here/sync.sh" push >/dev/null 2>&1 </dev/null &
disown 2>/dev/null || true
exit 0
