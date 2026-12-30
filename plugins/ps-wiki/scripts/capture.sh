#!/usr/bin/env bash
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"
capture_guard

input="$(cat 2>/dev/null || true)"
sid="$(json_field .session_id "$input")"
transcript="$(json_field .transcript_path "$input")"
cwd="$(json_field .cwd "$input")"
[ -n "$cwd" ] || cwd="$PWD"

[ -n "$sid" ] && [ -f "$transcript" ] || exit 0
wiki_ready || exit 0
case "$cwd" in
  "$HOME/.orca/bots"|"$HOME/.orca/bots/"*) exit 0 ;;
esac
in_wiki "$cwd" && exit 0

if job_installed; then
  request="$PS_WIKI_STATE/request.$$"
  jq -nc --arg s "$sid" --arg t "$transcript" --arg c "$cwd" '{session_id:$s,transcript_path:$t,cwd:$c}' > "$request" \
    && mv "$request" "$PS_WIKI_STATE/queue/$(session_key "$sid").json"
  exit 0
fi

nohup bash "$here/capture-run.sh" "$sid" "$transcript" "$cwd" >/dev/null 2>&1 </dev/null &
disown 2>/dev/null || true
exit 0
