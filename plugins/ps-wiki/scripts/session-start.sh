#!/usr/bin/env bash
set -u

here="$(dirname "${BASH_SOURCE[0]}")"
. "$here/lib.sh"
capture_guard

input="$(cat 2>/dev/null || true)"
cwd="$(json_field .cwd "$input")"
source="$(json_field .source "$input")"
[ -n "$cwd" ] || cwd="$PWD"

wiki_ready || { printf '{}'; exit 0; }

if [ "$source" = "startup" ] || [ -z "$source" ]; then
  if job_installed; then request_sync; else bash "$here/sync.sh" pull 2>/dev/null; fi
elif [ "$source" = "compact" ]; then
  bash "$here/capture.sh" <<<"$input" >/dev/null 2>&1
fi

w="$PS_WIKI_DIR"
ctx="[ps-wiki] The user keeps an LLM-maintained wiki (their second brain) at $w, synced to git by the ps-wiki plugin. It is the source of truth for their defaults, project context, decisions and lessons. Its rules live in $w/SCHEMA.md; read that before writing to the wiki.
- READ: project pages are $w/wiki/projects/<name>.md, or $w/wiki/projects/<group>/<name>.md when projects are grouped in subfolders. Open one when the task needs more than the summary below, and read only the sections it needs. Before scaffolding a NEW project, or whenever a stack or tooling choice matters, read $w/wiki/preferences.md and confirm the defaults with the user before applying them.
- GLOBAL AGENT RULES: $w/wiki/agent-rules.md holds standing instructions for every session; ~/.claude/CLAUDE.md imports it. When the user asks to remember a rule for all projects, add it there.
- WRITE-BACK: when the user asks to remember something, or a project's current state changed (milestone, deploy, decision), use the ps-wiki:log skill. Lessons, decisions and facts are also captured when the session ends. Never edit preferences.md or agent-rules.md unless the user asked for that change.
- QUESTIONS the wiki may answer: use the ps-wiki:query skill.
- Never run git commit or push in $w yourself; the plugin does it. If the user's request conflicts with the wiki, the request wins for that task.
- $w/index.md lists every page. It is generated; never edit it."

rules="$(rules_page)"
if [ -f "$rules" ] && ! rules_imported; then
  ctx="$ctx

WARNING: ~/.claude/CLAUDE.md does not import the Global agent rules ($(rules_import_line)). Read $rules now and follow it for this session. Tell the user once that \`setup.sh rules\` fixes the import."
fi

if page="$(project_page_for "$cwd")"; then
  name="$(basename "$page" .md)"
  ctx="$ctx

This session's directory maps to project \"$name\" ($page).
summary: $(frontmatter_field "$page" summary)
status: $(frontmatter_field "$page" status)
updated: $(frontmatter_field "$page" updated)"
  rules="$(awk '/^[[:space:]]*(```|~~~)/ {f=!f; if (on) print; next} !f && !on && /^## Agent rules[[:space:]]*$/ {on=1; print; next} !f && on && /^## / {exit} on {print}' "$page")"
  if [ -n "$rules" ]; then
    if [ "$(printf '%s' "$rules" | jq -Rs 'length')" -gt 10000 ]; then
      rules="$(printf '%s' "$rules" | jq -Rrs '.[0:10000]')

[ps-wiki] Agent rules truncated at 10,000 characters; read $page for the rest."
    fi
    ctx="$ctx

Agent rules for this project (standing instructions; follow them):
$rules"
  fi
fi

if in_wiki "$cwd" && [ -f "$w/SCHEMA.md" ]; then
  ctx="$ctx

This session runs inside the wiki itself. Its schema follows.

$(cat "$w/SCHEMA.md")"
fi

msg=""
if err="$(sync_error_get)"; then
  ctx="$ctx

WARNING: the last wiki sync failed: $err. Tell the user once; do not try to fix git in the wiki unless asked."
  msg="ps-wiki sync failed: $err"
fi

jq -n --arg ctx "$ctx" --arg msg "$msg" '
  {hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $ctx}}
  + (if $msg == "" then {} else {systemMessage: $msg} end)'
