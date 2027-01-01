#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/capture-lib.sh"

JOB="$PS_WIKI_STATE/bin"
queued() { list "$PS_WIKI_STATE/queue"; }
skip_case() { assert_eq "skip: $1" "0 none " "$(calls) $(cursor) $(waiting)"; }
deny() { mkdir -p "$1/.claude"; jq -nc --arg r "$2" '{permissions:{deny:[$r]}}' > "$1/.claude/$3"; }
end_session() { hook_json "$1" | bash "$SCRIPTS/session-end.sh"; }

for role in "Story Lead" QA Manager "Lead Dev"; do
  reset
  { user_line "ps-factory role: $role
work"; user_line b; user_line c; user_line d; } > "$TR"
  capture
  skip_case "ps-factory $role"
done

reset
{
  user_line one; user_line two
  jq -nc '{type:"user",message:{role:"user",content:[{type:"tool_result",tool_use_id:"x",content:"out"}]}}'
  jq -nc '{type:"user",isMeta:true,message:{role:"user",content:"meta text"}}'
  jq -nc '{type:"user",isSidechain:true,message:{role:"user",content:"sub"}}'
  jq -nc '{type:"user",isCompactSummary:true,message:{role:"user",content:"continued"}}'
  user_line "<command-name>/foo</command-name>"; user_line "<system-reminder>x</system-reminder>"
  user_line "Stop hook feedback: x"
} > "$TR"
capture
skip_case "fewer than 3 typed prompts"
PS_WIKI_CAPTURE_MIN_PROMPTS=2 capture
assert_eq "min prompts env lowers the threshold" "$SID-1.json " "$(waiting)"

reset
PS_WIKI_CAPTURE_RUN=1 capture
skip_case "recursion guard"
for hook in session-start.sh session-end.sh; do
  assert_eq "guard silences $hook" "" "$(hook_json | PS_WIKI_CAPTURE_RUN=1 bash "$SCRIPTS/$hook")"
done
(HOME="$SANDBOX/gone-home" capture)
skip_case "missing HOME"

reset
mkdir -p "$HOME/.orca/bots/x"
end_session "$HOME/.orca/bots/x"
assert_eq "an Orca bot session is not queued" "" "$(queued)"

mkdir -p "$SANDBOX/work/bot/sub" "$SANDBOX/work/plain"
git -C "$SANDBOX/work/bot" init -q
git -C "$SANDBOX/work/bot" -c user.name=t -c user.email=t@example.invalid commit -q --allow-empty -m init
git -C "$SANDBOX/work/bot" worktree add -q "$SANDBOX/work/bot-tree" 2>/dev/null
for rule in 'mcp__*' 'mcp__claude_ai_Notion__*'; do
  deny "$SANDBOX/work/bot" "$rule" settings.json
  end_session "$SANDBOX/work/bot"
  assert_eq "$rule denies Notion too" "" "$(queued)"
done
for file in settings.json settings.local.json; do
  rm -rf "$SANDBOX/work/bot/.claude"
  deny "$SANDBOX/work/bot" mcp__claude_ai_Notion "$file"
  for dir in bot bot/sub bot-tree; do
    end_session "$SANDBOX/work/$dir"
    assert_eq "Notion denied in $file: $dir is not queued" "" "$(queued)"
  done
done
capture "$SID" "$TR" "$SANDBOX/work/bot"
skip_case "Notion denied, Capture called directly"
ctx="$(ctx_of "$(hook_json "$SANDBOX/work/bot" | bash "$SCRIPTS/session-start.sh")")"
assert_not_contains "Notion denied: no Notion in the session context" "otion" "$ctx"
assert_contains "Notion denied: rules are still named" "RULES live in" "$ctx"
jq -nc --arg c "$SANDBOX/work/bot" '{type:"system",cwd:$c}' >> "$TR"
end_session "$SANDBOX/work/plain"
assert_eq "a session that was in a denied folder at any time is not queued" "" "$(queued)"
fresh_transcript
printf '{broken' > "$SANDBOX/work/bot/.claude/settings.json"
rm -f "$SANDBOX/work/bot/.claude/settings.local.json"
end_session "$SANDBOX/work/bot"
assert_eq "unreadable settings count as denied" "" "$(queued)"
: > "$SANDBOX/work/bot/.claude/settings.json"
end_session "$SANDBOX/work/bot"
assert_eq "empty settings count as denied" "" "$(queued)"
rm -rf "$SANDBOX/work/bot/.claude"
deny "$SANDBOX/work/bot" mcp__claude_ai_Notion__notion-delete-pages settings.json
end_session "$SANDBOX/work/bot"
assert_eq "denying one Notion tool does not stop the Capture" "$SID.json " "$(queued)"

reset
end_session "$FIXTURE_CWD"
end_session "$FIXTURE_CWD"
assert_eq "SessionEnd queues the session once" "$SID.json " "$(queued)"
assert_eq "and starts nothing" "0" "$(calls)"
FAKE_CLAUDE_EXIT=1 bash "$JOB/background.sh" 2>/dev/null; rc=$?
assert_eq "a failed Capture fails the job and stays" "1  $SID.json " "$rc $(queued) $(list "$PS_WIKI_STATE/work")"
bash "$JOB/background.sh"; rc=$?
assert_eq "the next run captures it and writes it to Notion" "0 abcd1234/1 " "$rc $(pages)"
assert_eq "and drops the request" "" "$(list "$PS_WIKI_STATE/work")"
printf '{}' > "$PS_WIKI_STATE/work/old.json"; touch -t 202601010000 "$PS_WIKI_STATE/work/old.json"
bash "$JOB/background.sh"
assert_eq "a request that failed for a week is kept aside" "old.json " "$(list "$PS_WIKI_STATE/failed")"
hook_json "$FIXTURE_CWD" startup | bash "$SCRIPTS/session-start.sh" >/dev/null
assert_eq "SessionStart queues nothing" "" "$(queued)"
hook_json "$FIXTURE_CWD" compact | bash "$SCRIPTS/session-start.sh" >/dev/null
assert_eq "SessionStart after compaction queues a Capture" "$SID.json " "$(queued)"

reset
rm -rf "$JOB" "$PS_WIKI_STATE/queue"
SPY="$SANDBOX/spy"
mkdir -p "$SPY" && cp "$SCRIPTS"/* "$SPY/"
printf '#!/usr/bin/env bash\n: > "$PS_WIKI_STATE/spawned"\n' > "$SPY/background.sh"
hook_json | bash "$SPY/session-end.sh"
for _ in 1 2 3 4 5 6 7 8 9 10; do [ -e "$PS_WIKI_STATE/spawned" ] && break; sleep 0.3; done
assert_eq "without the job the hook starts the work itself" "yes" "$([ -e "$PS_WIKI_STATE/spawned" ] && echo yes || echo no)"
assert_eq "and the request survives when that is killed" "$SID.json " "$(queued)"
bash "$SCRIPTS/background.sh"
assert_eq "a later run writes it to Notion" "abcd1234/1 " "$(pages)"

finish
