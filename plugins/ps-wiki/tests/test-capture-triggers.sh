#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/capture-lib.sh"

skip_case() {
  local name="$1"
  assert_eq "skip: $name (no claude call)" "0" "$(calls)"
  assert_eq "skip: $name (nothing written)" "" "$(changed)"
  assert_eq "skip: $name (cursor unchanged)" "none" "$(cursor)"
}

reset
mkdir -p "$HOME/.orca/bots/x"
capture "$SID" "$TR" "$HOME/.orca/bots/x"
skip_case "orca bot cwd"

reset
{ user_line "ps-factory role: Manager
do things"; asst_line a; user_line b; user_line c; user_line d; } > "$TR"
capture
skip_case "ps-factory Manager"

reset
{ user_line "You are in Orca.
ps-factory role: Lead Dev
build"; asst_line a; user_line b; user_line c; user_line d; } > "$TR"
capture
skip_case "ps-factory Lead Dev"

reset
{ user_line "You are in Orca.
ps-factory role: Story Lead
build"; asst_line a; user_line b; user_line c; user_line d; } > "$TR"
capture
skip_case "ps-factory Story Lead"

reset
{ user_line "You are in Orca.
ps-factory role: QA
check"; asst_line a; user_line b; user_line c; user_line d; } > "$TR"
capture
skip_case "ps-factory Final QA"

reset
{ user_line one; asst_line a; user_line two; asst_line b; } > "$TR"
capture
skip_case "fewer than 3 prompts"

reset
{
  user_line one; user_line two
  jq -nc '{type:"user",message:{role:"user",content:[{type:"tool_result",tool_use_id:"x",content:"out"}]}}'
  jq -nc '{type:"user",isMeta:true,message:{role:"user",content:"meta text"}}'
  user_line "<command-name>/foo</command-name>"
  user_line "<local-command-stdout>x</local-command-stdout>"
  user_line "<system-reminder>x</system-reminder>"
  jq -nc '{type:"user",isSidechain:true,message:{role:"user",content:"sub"}}'
} > "$TR"
capture
skip_case "non-typed entries do not count as prompts"

reset
{
  user_line one; user_line two
  jq -nc '{type:"user",isCompactSummary:true,message:{role:"user",content:"This session is being continued from a summary"}}'
  user_line "Stop hook feedback: [ps-wiki] milestone"
} > "$TR"
capture
skip_case "compact summary and Stop hook feedback do not count as prompts"

reset
for i in $(seq 1 450); do printf 'line %s\n' "$i" >> "$PS_WIKI_STATE/capture.log"; done
capture
assert_eq "capture.log is capped" "yes" "$([ "$(wc -l < "$PS_WIKI_STATE/capture.log")" -le 400 ] && echo yes || echo no)"

reset
PS_WIKI_CAPTURE_MIN_PROMPTS=2 capture
assert_eq "min prompts env lowers threshold" "wiki/lessons/pnpm.md" "$(changed)"
reset
{ user_line one; user_line two; user_line three; user_line four; } > "$TR"
PS_WIKI_CAPTURE_MIN_PROMPTS=5 capture
skip_case "min prompts env raises threshold"

reset
mkdir -p "$PS_WIKI_DIR/wiki/work"
capture "$SID" "$TR" "$PS_WIKI_DIR/wiki/work"
skip_case "session inside the wiki"

reset
PS_WIKI_CAPTURE_RUN=1 capture
skip_case "recursion guard"

reset
mv "$PS_WIKI_DIR/.git" "$SANDBOX/git-aside"
capture
assert_eq "skip: wiki not ready (no claude call)" "0" "$(calls)"
mv "$SANDBOX/git-aside" "$PS_WIKI_DIR/.git"

reset
for hook in session-start.sh session-end.sh; do
  out="$(PS_WIKI_CAPTURE_RUN=1 run_hook "$hook" '{"session_id":"s","cwd":"/tmp","source":"startup","prompt":"remember this"}')"
  assert_eq "guard silences $hook" "" "$out"
done
printf 'dirty\n' > "$PS_WIKI_DIR/dirty.md"
PS_WIKI_CAPTURE_RUN=1 run_hook session-end.sh '{"session_id":"s"}' >/dev/null
assert_contains "guarded SessionEnd does not commit" "dirty.md" "$(git -C "$PS_WIKI_DIR" status --porcelain)"
rm -f "$PS_WIKI_DIR/dirty.md"

reset
PS_WIKI_DIR="$SANDBOX/gone-wiki" capture
assert_eq "missing PS_WIKI_DIR: no claude call" "0" "$(calls)"
(unset PS_WIKI_DIR; HOME="$SANDBOX/gone-home" capture)
assert_eq "missing HOME: no claude call" "0" "$(calls)"
assert_eq "missing HOME: no state dir recreated" "no" "$([ -e "$SANDBOX/gone-home" ] && echo yes || echo no)"

SPY="$SANDBOX/spyscripts"
mkdir -p "$SPY"
cp "$SCRIPTS"/* "$SPY/"
cat > "$SPY/capture-run.sh" <<'SPYRUN'
#!/usr/bin/env bash
sleep 2
printf '%s|%s|%s\n' "$1" "$2" "$3" >> "$PS_WIKI_STATE/spawned"
SPYRUN
spawn() { printf '%s' "$1" | bash "$SPY/capture.sh"; }
hook_json() { jq -nc --arg s "$SID" --arg t "$TR" --arg c "$1" '{session_id:$s,transcript_path:$t,cwd:$c}'; }

reset
rm -f "$PS_WIKI_STATE/spawned"
start=$SECONDS
spawn "$(hook_json "$FIXTURE_CWD")"
assert_eq "spawner returns before the worker finishes" "yes" "$([ $((SECONDS - start)) -lt 2 ] && echo yes || echo no)"
sleep 3
assert_eq "spawner hands session, transcript and cwd to worker" "$SID|$TR|$FIXTURE_CWD" "$(cat "$PS_WIKI_STATE/spawned" 2>/dev/null)"

rm -f "$PS_WIKI_STATE/spawned"
spawn "$(hook_json "$HOME/.orca/bots/x")"
PS_WIKI_CAPTURE_RUN=1 spawn "$(hook_json "$FIXTURE_CWD")"
spawn "$(hook_json "$PS_WIKI_DIR/wiki")"
spawn "$(jq -nc --arg s "$SID" --arg c "$FIXTURE_CWD" '{session_id:$s,transcript_path:"/nonexistent",cwd:$c}')"
sleep 3
assert_eq "spawner skips bot cwd, guard, in-wiki and missing transcript" "no" "$([ -f "$PS_WIKI_STATE/spawned" ] && echo yes || echo no)"

rm -f "$PS_WIKI_STATE/spawned"
sed -i.bak 's/^sleep 2$/sleep 0/' "$SPY/capture-run.sh"
printf '#!/usr/bin/env bash\nexit 0\n' > "$SPY/sync.sh"
start=$SECONDS
printf '%s' "$(hook_json "$FIXTURE_CWD")" | bash "$SPY/session-end.sh" >/dev/null
assert_eq "session-end spawns Capture quickly" "yes" "$([ $((SECONDS - start)) -lt 3 ] && echo yes || echo no)"
for _ in 1 2 3 4 5 6 7 8 9 10; do [ -f "$PS_WIKI_STATE/spawned" ] && break; sleep 0.5; done
assert_eq "session-end hands the session to Capture" "$SID|$TR|$FIXTURE_CWD" "$(cat "$PS_WIKI_STATE/spawned" 2>/dev/null)"

rm -f "$PS_WIKI_STATE/spawned"
hook_json "$FIXTURE_CWD" | jq -c '.source = "resume"' | bash "$SPY/session-start.sh" >/dev/null
sleep 1
assert_eq "SessionStart on resume starts no Capture" "no" "$([ -f "$PS_WIKI_STATE/spawned" ] && echo yes || echo no)"
out="$(hook_json "$FIXTURE_CWD" | jq -c '.source = "compact"' | bash "$SPY/session-start.sh")"
for _ in 1 2 3 4 5 6 7 8 9 10; do [ -f "$PS_WIKI_STATE/spawned" ] && break; sleep 0.5; done
assert_eq "SessionStart after compaction starts a Capture" "$SID|$TR|$FIXTURE_CWD" "$(cat "$PS_WIKI_STATE/spawned" 2>/dev/null)"
assert_contains "SessionStart after compaction still loads context" "[ps-wiki]" "$(ctx_of "$out")"

reset
rm -f "$PS_WIKI_STATE/spawned"
JOB="$PS_WIKI_STATE/bin"
mkdir -p "$JOB" "$PS_WIKI_STATE/queue" "$PS_WIKI_STATE/templates"
cp "$SCRIPTS"/* "$JOB/"
cp "$PLUGIN_ROOT/templates/proposed-rules.md" "$PS_WIKI_STATE/templates/"
queue() { ls "$PS_WIKI_STATE/queue" | tr '\n' ' '; }
work() { ls "$PS_WIKI_STATE/work" | tr '\n' ' '; }
hook_json "$FIXTURE_CWD" | bash "$SPY/session-end.sh"
hook_json "$FIXTURE_CWD" | bash "$SPY/session-end.sh"
sleep 1
assert_eq "with the job installed SessionEnd starts no process" "no" "$([ -f "$PS_WIKI_STATE/spawned" ] && echo yes || echo no)"
assert_eq "it queues the session once, and a sync" "$SID.json sync " "$(queue)"
FAKE_CLAUDE_EXIT=1 bash "$JOB/background.sh"
assert_eq "the job empties the queue" "" "$(queue)"
assert_eq "a failed Capture stays for the next run" "$SID.json " "$(work)"
bash "$JOB/background.sh"
assert_eq "the next run captures it" "wiki/lessons/pnpm.md" "$(changed)"
assert_eq "and drops the request" "" "$(work)"
hook_json "$FIXTURE_CWD" | jq -c '.source = "startup"' | bash "$SPY/session-start.sh" >/dev/null
assert_eq "SessionStart asks the job for a sync" "sync " "$(queue)"

finish
