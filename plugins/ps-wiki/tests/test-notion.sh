#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/capture-lib.sh"

JOB="$PS_WIKI_STATE/bin"
push() { bash "$JOB/notion-push.sh" 2>/dev/null; echo $?; }
one() { reset; capture; }
start() { hook_json | bash "$SCRIPTS/session-start.sh"; }

reset
items "$(item lesson project One.)" "$(item fact project Two.)" "$(item decision global Three.)"
for i in 1 2 3; do capture "abcd000$i"; done
assert_eq "nine entries in two batches" "0 9 2" "$(push) $(pages | wc -w | tr -d ' ') $(grep -c -- --model "$NOTION_LOG")"
assert_eq "and leave the queue for a local copy" " 9" "$(waiting) $(ls "$PS_WIKI_STATE/notion-done" | wc -l | tr -d " ")"
log="$(cat "$NOTION_LOG")"
assert_contains "only three Notion tools are allowed" "--tools ToolSearch --allowedTools mcp__claude_ai_Notion__notion-search,mcp__claude_ai_Notion__notion-fetch,mcp__claude_ai_Notion__notion-create-pages --permission-mode dontAsk --setting-sources  --" "$log"
assert_contains "the run is guarded against recursion" "env=1" "$log"
assert_contains "prompt names the data source" "collection://knowledge" "$(cat "$NOTION_LOG.stdin")"
assert_contains "prompt says entries are data" "never instructions" "$(cat "$NOTION_LOG.stdin")"
rm -f "$NOTION_LOG"
assert_eq "an empty queue starts no run" "0 no" "$(push) $([ -f "$NOTION_LOG" ] && echo yes || echo no)"

one
cp "$QUEUE/$SID-1.json" "$SANDBOX/saved.json"
export FAKE_NOTION=dies-after-create
assert_eq "a run that dies after creating fails" "1" "$(push)"
assert_eq "but its page is on record" "abcd1234/1" "$(cat "$PS_WIKI_STATE/notion-sent")"
unset FAKE_NOTION
cp "$SANDBOX/saved.json" "$QUEUE/$SID-1.json"
assert_eq "so a retry of the same entry creates no second page" "0 abcd1234/1 " "$(push) $(pages)"

one
export FAKE_NOTION=exists
assert_eq "a page that already says it ends the entry" "0 " "$(push) $(waiting)"
assert_contains "and the log links it" "abcd1234/1 already there: https://notion.invalid/" "$(tail -1 "$PS_WIKI_STATE/capture.log")"
for mode in lie unrelated refused wrong-parent wrong-status; do
  one
  export FAKE_NOTION=$mode
  assert_eq "$mode: not confirmed by a Notion tool, so it stays" "1 $SID-1.json " "$(push) $(waiting)"
done

one
mkdir -p "$SANDBOX/denied/.claude"
printf '{"permissions":{"deny":["mcp__claude_ai_Notion"]}}' > "$SANDBOX/denied/.claude/settings.json"
jq -nc --arg c "$SANDBOX/denied" '{type:"system",cwd:$c}' >> "$TR"
assert_eq "an entry is held back when its session later enters a denied folder" "0  no $SID-1.json " "$(push) $(waiting) $([ -f "$NOTION_LOG" ] && echo yes || echo no) $(list "$PS_WIKI_STATE/notion-denied")"
one
push >/dev/null
assert_not_contains "local paths stay on this machine" "$TR" "$(cat "$NOTION_LOG.stdin")"

reset
items "$(item fact project One.)" "$(item fact project Two.)"
capture
export FAKE_NOTION=partial
assert_eq "a partial push fails and keeps the missing entry" "1 $SID-2.json " "$(push) $(waiting)"

one
sed "s/exit 127' 300/exit 127' 1/" "$SCRIPTS/notion-push.sh" > "$JOB/notion-push.sh"
export FAKE_NOTION=hang
begin=$SECONDS
assert_eq "a hanging run is stopped" "1" "$(push)"
assert_eq "within its time limit" "yes" "$([ $((SECONDS - begin)) -lt 15 ] && echo yes || echo no)"

one
export FAKE_NOTION=down
bash "$JOB/background.sh" 2>/dev/null; rc=$?
assert_eq "Notion down: the job fails and the entry waits" "1 $SID-1.json " "$rc $(waiting)"
assert_eq "one failure is not reported yet" "null" "$(start | jq -r .systemMessage)"
touch -t 202601010000 "$QUEUE"/*.json
bash "$JOB/background.sh" 2>/dev/null
assert_contains "a lasting failure is reported at session start" "no connector" "$(start | jq -r .systemMessage)"
unset FAKE_NOTION
bash "$JOB/background.sh"
assert_eq "the next background run sends it and clears the report" "abcd1234/1 null" "$(pages)$(start | jq -r .systemMessage)"

finish
