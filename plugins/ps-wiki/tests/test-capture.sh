#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
test_sandbox
make_fixture

SID="abcd1234-0000-4000-8000-000000000001"
BIN="$SANDBOX/bin"
mkdir -p "$BIN"
cat > "$BIN/claude" <<'FAKE'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$FAKE_CLAUDE_LOG"
cat > "$FAKE_CLAUDE_LOG.stdin"
printf '%s env=%s\n' "$PWD" "${PS_WIKI_CAPTURE_RUN:-}" >> "$FAKE_CLAUDE_LOG"
[ "${FAKE_CLAUDE_EXIT:-0}" -eq 0 ] || exit "$FAKE_CLAUDE_EXIT"
cat "$FAKE_CLAUDE_OUT"
FAKE
chmod +x "$BIN/claude"
export PATH="$BIN:$PATH"
export FAKE_CLAUDE_LOG="$SANDBOX/claude.log"
export FAKE_CLAUDE_OUT="$SANDBOX/claude.out"

user_line() { jq -nc --arg t "$1" '{type:"user",message:{role:"user",content:$t}}'; }
asst_line() { jq -nc --arg t "$1" '{type:"assistant",message:{role:"assistant",content:[{type:"text",text:$t}]}}'; }

TR="$SANDBOX/t.jsonl"
fresh_transcript() {
  : > "$TR"
  local i
  for i in 1 2 3; do
    user_line "prompt $i about pnpm" >> "$TR"
    asst_line "answer $i" >> "$TR"
  done
}

set_output() {
  jq -nc --argjson d "$1" '{type:"result",structured_output:{drafts:$d}}' > "$FAKE_CLAUDE_OUT"
}
GOOD='[{"kind":"lesson","target":"wiki/lessons/pnpm.md","text":"Use pnpm, not npm.","evidence":"stop using npm"}]'

capture() {
  bash "$SCRIPTS/capture-run.sh" "${1:-$SID}" "${2:-$TR}" "${3:-$FIXTURE_CWD}"
}
reset() {
  rm -rf "$PS_WIKI_DIR/inbox" "$PS_WIKI_STATE"/capture-* "$FAKE_CLAUDE_LOG" "$FAKE_CLAUDE_LOG.stdin"
  unset FAKE_CLAUDE_EXIT
  fresh_transcript
  set_output "$GOOD"
}
inbox_count() { find "$PS_WIKI_DIR/inbox" -type f 2>/dev/null | wc -l | tr -d ' '; }
cursor() { cat "$PS_WIKI_STATE/capture-$SID.cursor" 2>/dev/null || printf none; }
calls() { [ -f "$FAKE_CLAUDE_LOG" ] && grep -c -- '--model' "$FAKE_CLAUDE_LOG" || printf 0; }

reset
capture
assert_eq "happy path writes one Draft" "1" "$(inbox_count)"
f="$PS_WIKI_DIR/inbox/$(date +%F)-abcd1234-1.md"
assert_eq "Draft path uses date, sid8 and counter" "yes" "$([ -f "$f" ] && echo yes || echo no)"
body="$(cat "$f")"
assert_contains "frontmatter kind" "kind: lesson" "$body"
assert_contains "frontmatter target" "target: wiki/lessons/pnpm.md" "$body"
assert_contains "frontmatter session" "session: $SID" "$body"
assert_contains "frontmatter created" "created: $(date +%F)" "$body"
assert_contains "proposed text" "Use pnpm, not npm." "$body"
assert_contains "evidence quote" '> evidence: "stop using npm"' "$body"
assert_eq "cursor advances to line count" "6" "$(cursor)"
assert_contains "model default is sonnet" "--model sonnet" "$(cat "$FAKE_CLAUDE_LOG")"
assert_contains "extractor runs in the wiki with the guard env" "env=1" "$(cat "$FAKE_CLAUDE_LOG")"
assert_contains "extractor tools are read-only" '--tools Read,Grep,Glob' "$(cat "$FAKE_CLAUDE_LOG")"
assert_contains "prompt carries the transcript" "prompt 2 about pnpm" "$(cat "$FAKE_CLAUDE_LOG.stdin")"
assert_contains "prompt carries index.md" "# Index" "$(cat "$FAKE_CLAUDE_LOG.stdin")"

reset
PS_WIKI_CAPTURE_MODEL=haiku capture
assert_contains "model from env" "--model haiku" "$(cat "$FAKE_CLAUDE_LOG")"

reset
capture
c1="$(calls)"
capture
assert_eq "second run with no new lines does not call claude" "$c1" "$(calls)"
{ user_line "new prompt a"; user_line "new prompt b"; user_line "new prompt c"; } >> "$TR"
capture
stdin="$(cat "$FAKE_CLAUDE_LOG.stdin")"
assert_contains "second run sees new lines" "new prompt b" "$stdin"
assert_not_contains "second run skips already captured lines" "prompt 1 about pnpm" "$stdin"
assert_eq "second run writes next counter" "2" "$(inbox_count)"
assert_eq "cursor advanced again" "9" "$(cursor)"

reset
export FAKE_CLAUDE_EXIT=1
capture
assert_eq "failed extractor leaves cursor unchanged" "none" "$(cursor)"
assert_eq "failed extractor writes no Draft" "0" "$(inbox_count)"
unset FAKE_CLAUDE_EXIT
capture
assert_eq "retry after failure captures" "1" "$(inbox_count)"
assert_eq "retry advances cursor" "6" "$(cursor)"

reset
printf '{"type":"result"}' > "$FAKE_CLAUDE_OUT"
capture
assert_eq "output without structured drafts leaves cursor unchanged" "none" "$(cursor)"

reset
set_output '[]'
capture
assert_eq "empty draft list still advances cursor" "6" "$(cursor)"
assert_eq "empty draft list writes nothing" "0" "$(inbox_count)"

reset
set_output '[{"kind":"secret","target":"wiki/a.md","text":"x","evidence":"e"},
{"kind":"fact","target":"../outside.md","text":"x","evidence":"e"},
{"kind":"fact","target":"/etc/passwd.md","text":"x","evidence":"e"},
{"kind":"fact","target":"wiki/../../x.md","text":"x","evidence":"e"},
{"kind":"fact","target":"inbox/x.md","text":"x","evidence":"e"},
{"kind":"fact","target":"wiki/notmd.txt","text":"x","evidence":"e"},
{"kind":"fact","target":"wiki/a.md","text":"","evidence":"e"},
{"kind":"agent-rule","target":"wiki/projects/demo.md","text":"Always run tests.","evidence":"e"}]'
capture
assert_eq "invalid kind and targets rejected, valid kept" "1" "$(inbox_count)"
assert_contains "valid agent-rule kept" "kind: agent-rule" "$(cat "$PS_WIKI_DIR"/inbox/*.md)"
assert_eq "nothing written outside inbox" "" "$(git -C "$PS_WIKI_DIR" status --porcelain | grep -v ' inbox/' || true)"

reset
set_output '[{"kind":"fact","target":"wiki/a.md","text":"key is sk-abcdefghijklmnopqrstuvwxyz123456","evidence":"e"},
{"kind":"fact","target":"wiki/a.md","text":"set password: hunter2hunter2","evidence":"e"},
{"kind":"fact","target":"wiki/a.md","text":"ok","evidence":"-----BEGIN RSA PRIVATE KEY-----"},
{"kind":"fact","target":"wiki/a.md","text":"token=ghp_abcdefghijklmnopqrstuvwxyz0123","evidence":"e"},
{"kind":"fact","target":"wiki/a.md","text":"db at postgres://user:s3cretpw@host/db","evidence":"e"},
{"kind":"fact","target":"wiki/a.md","text":"The API key lives in 1Password under Railway.","evidence":"e"}]'
capture
assert_eq "secret-looking Drafts dropped, pointer kept" "1" "$(inbox_count)"
assert_contains "pointer Draft survives" "1Password" "$(cat "$PS_WIKI_DIR"/inbox/*.md)"

reset
mkdir -p "$PS_WIKI_DIR/inbox"
printf 'keep' > "$PS_WIKI_DIR/inbox/$(date +%F)-abcd1234-1.md"
capture
assert_eq "existing file not overwritten" "keep" "$(cat "$PS_WIKI_DIR/inbox/$(date +%F)-abcd1234-1.md")"
assert_eq "counter skips existing" "yes" "$([ -f "$PS_WIKI_DIR/inbox/$(date +%F)-abcd1234-2.md" ] && echo yes || echo no)"

skip_case() {
  local name="$1"
  assert_eq "skip: $name (no claude call)" "0" "$(calls)"
  assert_eq "skip: $name (no Draft)" "0" "$(inbox_count)"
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
assert_eq "min prompts env lowers threshold" "1" "$(inbox_count)"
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
rm -rf "$PS_WIKI_DIR/.git"
capture
skip_case "wiki not ready"
git -C "$PS_WIKI_DIR" init -q
git -C "$PS_WIKI_DIR" add -A
git -C "$PS_WIKI_DIR" -c user.name=t -c user.email=t@example.invalid commit -q -m again

reset
for hook in session-start.sh user-prompt.sh post-tool-use.sh stop.sh pre-compact.sh session-end.sh; do
  out="$(PS_WIKI_CAPTURE_RUN=1 run_hook "$hook" '{"session_id":"s","cwd":"/tmp","source":"startup","prompt":"remember this"}')"
  assert_eq "guard silences $hook" "" "$out"
done
printf 'dirty\n' > "$PS_WIKI_DIR/dirty.md"
PS_WIKI_CAPTURE_RUN=1 run_hook stop.sh '{"session_id":"s"}' >/dev/null
assert_contains "guarded Stop does not commit" "dirty.md" "$(git -C "$PS_WIKI_DIR" status --porcelain)"
rm -f "$PS_WIKI_DIR/dirty.md"

reset
PS_WIKI_DIR="$SANDBOX/gone-wiki" capture
assert_eq "missing PS_WIKI_DIR: no claude call" "0" "$(calls)"
(unset PS_WIKI_DIR; HOME="$SANDBOX/gone-home" capture)
assert_eq "missing HOME: no claude call" "0" "$(calls)"
assert_eq "missing HOME: no state dir recreated" "no" "$([ -e "$SANDBOX/gone-home" ] && echo yes || echo no)"

SPY="$SANDBOX/spyscripts"
mkdir -p "$SPY"
cp "$SCRIPTS"/*.sh "$SPY/"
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
touch "$PS_WIKI_STATE/pending-$SID"
start=$SECONDS
printf '%s' "$(hook_json "$FIXTURE_CWD")" | bash "$SPY/session-end.sh" >/dev/null
assert_eq "session-end spawns Capture quickly" "yes" "$([ $((SECONDS - start)) -lt 3 ] && echo yes || echo no)"
assert_eq "session-end keeps pending cleanup" "no" "$([ -f "$PS_WIKI_STATE/pending-$SID" ] && echo yes || echo no)"
for _ in 1 2 3 4 5 6 7 8 9 10; do [ -f "$PS_WIKI_STATE/spawned" ] && break; sleep 0.5; done
out="$(hook_json "$FIXTURE_CWD" | bash "$SPY/pre-compact.sh")"
assert_contains "pre-compact keeps its instructions" "Not yet in the wiki" "$out"

finish
