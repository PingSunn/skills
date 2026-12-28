#!/usr/bin/env bash
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
test_sandbox
make_fixture

SID="abcd1234-0000-4000-8000-000000000001"
BASE="$(git -C "$PS_WIKI_DIR" rev-parse HEAD)"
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
  jq -nc --argjson d "$1" '{type:"result",structured_output:{items:$d}}' > "$FAKE_CLAUDE_OUT"
}
GOOD='[{"kind":"lesson","target":"wiki/lessons/pnpm.md","title":"Use pnpm","summary":"Use \"pnpm\": never npm.","severity":"moderate","text":"npm broke the lockfile.\n\nUse pnpm, not npm.","evidence":"stop using npm"}]'
item() {
  jq -nc --arg k "$1" --arg t "$2" --arg x "$3" --arg e "${4:-quote}" \
    '{kind:$k,target:$t,title:"T",summary:"S",text:$x,evidence:$e}'
}
items() { set_output "$(printf '%s\n' "$@" | jq -sc .)"; }

capture() {
  bash "$SCRIPTS/capture-run.sh" "${1:-$SID}" "${2:-$TR}" "${3:-$FIXTURE_CWD}"
}
reset() {
  [ -d "$PS_WIKI_DIR/.git" ] && git -C "$PS_WIKI_DIR" reset -q --hard "$BASE" && git -C "$PS_WIKI_DIR" clean -qfd
  rm -rf "$PS_WIKI_STATE"/capture-* "$FAKE_CLAUDE_LOG" "$FAKE_CLAUDE_LOG.stdin"
  unset FAKE_CLAUDE_EXIT
  fresh_transcript
  set_output "$GOOD"
}
changed() { git -C "$PS_WIKI_DIR" add -A; git -C "$PS_WIKI_DIR" diff --cached --name-only "$BASE" | grep -v '^index.md$' | tr '\n' ' ' | sed 's/ $//'; }
subject() { git -C "$PS_WIKI_DIR" log -1 --format=%s; }
demo() { cat "$PS_WIKI_DIR/wiki/projects/demo.md"; }
cursor() { cat "$PS_WIKI_STATE/capture-$SID.cursor" 2>/dev/null || printf none; }
calls() { [ -f "$FAKE_CLAUDE_LOG" ] && grep -c -- '--model' "$FAKE_CLAUDE_LOG" || printf 0; }
