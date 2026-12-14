#!/usr/bin/env bash
set -u

. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
capture_guard

input="$(cat 2>/dev/null || true)"
cmd="$(json_field .tool_input.command "$input")"
cwd="$(json_field .cwd "$input")"
sid="$(session_key "$(json_field .session_id "$input")")"
[ -n "$cwd" ] || cwd="$PWD"

wiki_ready || { printf '{}'; exit 0; }
[ -n "$cmd" ] || { printf '{}'; exit 0; }
in_wiki "$cwd" && { printf '{}'; exit 0; }
case "$cmd" in
  *"$PS_WIKI_DIR"*|*ps-wiki/scripts/*) printf '{}'; exit 0 ;;
esac

pattern='(^|[;&|[:space:]])(git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-;&|[:space:]][^;&|[:space:]]*)?)*[[:space:]]+(commit|tag|push)|gh[[:space:]]+(pr[[:space:]]+(create|merge)|release[[:space:]]+create)|glab[[:space:]]+mr[[:space:]]+(create|merge)|kubectl[[:space:]]+apply|helm[[:space:]]+(install|upgrade)|argocd[[:space:]]+app[[:space:]]+sync|docker[[:space:]]+push|vercel([[:space:]]+deploy)?[[:space:]]+--prod|fly[[:space:]]+deploy)([[:space:]]|$)'
printf '%s' "$cmd" | grep -Eq "$pattern" || { printf '{}'; exit 0; }

kind="$(printf '%s' "$cmd" | grep -Eo "$pattern" | head -1 | sed -E 's/^[;&|[:space:]]+//;s/[[:space:]]+$//;s/^git[[:space:]].*[[:space:]](commit|tag|push)$/git \1/')"
project="$(basename "$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || printf '%s' "$cwd")")"

pending="$PS_WIKI_STATE/pending-$sid"
printf '%s\t%s\t%s\n' "$(date '+%Y-%m-%d %H:%M')" "$project" "$kind" >> "$pending"

count="$(wc -l < "$pending" | tr -d ' ')"
[ "$count" -gt 1 ] && { printf '{}'; exit 0; }
touch "$pending.since"

ctx="[ps-wiki] Milestone signal in project \"$project\": \`$kind\`. Once this piece of work is finished, it belongs in the wiki: the ps-wiki:log skill updates the project page and appends log.md. Skip it if the change is trivial."
jq -n --arg ctx "$ctx" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $ctx}}'
