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
  bash "$here/sync.sh" pull
fi

w="$PS_WIKI_DIR"
ctx="[ps-wiki] The user keeps an LLM-maintained wiki (their second brain) at $w, synced to git by the ps-wiki plugin. It is the source of truth for their defaults, project context, decisions and lessons. Its rules live in $w/SCHEMA.md; read that before writing to the wiki.
- READ: when this session concerns one of the user's projects, read its page first: $w/wiki/projects/<name>.md, or $w/wiki/projects/<group>/<name>.md when projects are grouped in subfolders. Before scaffolding a NEW project, or whenever a stack or tooling choice matters, read $w/wiki/preferences.md and confirm the defaults with the user before applying them.
- GLOBAL AGENT RULES: $w/wiki/agent-rules.md holds standing instructions for every session; ~/.claude/CLAUDE.md imports it. When the user asks to remember a rule for all projects, add it there.
- WRITE-BACK: after significant work (feature done, decision made, milestone, deploy, lesson) use the ps-wiki:log skill: update the project page and append $w/log.md. Small updates go in silently. Ask before creating new pages, or editing preferences.md or agent-rules.md unless the user asked for that change.
- INGEST: when the user gives an article, URL or document to remember, use the ps-wiki:ingest skill.
- QUESTIONS the wiki may answer: use the ps-wiki:query skill.
- Never git commit or push in $w yourself; the plugin does it. If the user's request conflicts with the wiki, the request wins for that task.
- Start from $w/index.md to see what exists."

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
updated: $(frontmatter_field "$page" updated)
Read the full page before starting project work."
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

if [ -d "$w/inbox" ]; then
  drafts="$(find "$w/inbox" -maxdepth 1 -type f -name '*.md' | wc -l | tr -d ' ')"
  if [ "$drafts" -gt 0 ]; then
    noun="Drafts"
    [ "$drafts" -eq 1 ] && noun="Draft"
    ctx="$ctx

$drafts $noun waiting in the Inbox — /ps-wiki:review"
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
