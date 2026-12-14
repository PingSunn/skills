#!/usr/bin/env bash
set -u

here="$(dirname "${BASH_SOURCE[0]}")"
. "$here/lib.sh"
capture_guard

input="$(cat 2>/dev/null || true)"
sid="$(session_key "$(json_field .session_id "$input")")"
active="$(json_field .stop_hook_active "$input")"

wiki_ready || { printf '{}'; exit 0; }

bash "$here/sync.sh" commit

pending="$PS_WIKI_STATE/pending-$sid"
[ -f "$pending" ] || { printf '{}'; exit 0; }

if [ "$PS_WIKI_DIR/log.md" -nt "$pending.since" ] || [ "$active" = "true" ]; then
  rm -f "$pending" "$pending.since"
  printf '{}'
  exit 0
fi

items="$(awk -F'\t' '{printf "- %s %s: `%s`\n", $1, $2, $3}' "$pending")"
rm -f "$pending" "$pending.since"

ctx="[ps-wiki] This session reached milestones that are not in the wiki yet (log.md has not changed since):
$items
If any of them is significant (feature done, decision, deploy, lesson), write it back now with the ps-wiki:log skill. If none is worth keeping, reply with one short line saying so."
jq -n --arg ctx "$ctx" '{hookSpecificOutput: {hookEventName: "Stop", additionalContext: $ctx}}'
