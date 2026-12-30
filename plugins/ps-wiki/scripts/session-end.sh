#!/usr/bin/env bash
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"
capture_guard

input="$(cat 2>/dev/null || true)"

wiki_ready || exit 0
bash "$here/capture.sh" <<<"$input"
if job_installed; then request_sync; exit 0; fi
nohup bash "$here/sync.sh" push >/dev/null 2>&1 </dev/null &
disown 2>/dev/null || true
exit 0
