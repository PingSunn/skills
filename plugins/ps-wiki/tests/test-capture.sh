#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/capture-lib.sh"

reset
git -C "$FIXTURE_CWD" init -q
git -C "$FIXTURE_CWD" remote add origin https://user:pw@example.invalid/owner/demo-repo.git
items "$(item rule global "Always run tests." "run the tests")" "$(item rule project "Never push.")" \
  "$(item fact project "token=ghp_abcdefghijklmnopqrstuvwxyz0123")" "$(item fact project "set password: hunter2hunter2")" \
  "$(item update project "PR merged")" "$(item fact project "")" \
  "$(item lesson project "First.

Second paragraph.")" "$(item fact global "Two.")" "$(item decision project "The API key lives in 1Password.")" "$(item decision project "Four.")"
capture
assert_eq "at most three entries, without rules, secrets, other kinds and empty text" "$SID-1.json $SID-2.json $SID-3.json " "$(waiting)"
assert_eq "lesson entry" '{"source":"abcd1234/1","project":"demo","repo":"owner/demo-repo","type":"Lesson","title":"T","summary":"S","text":"First.\n\nSecond paragraph."}' "$(entry 1)"
assert_eq "a global fact goes to Global and has no type" 'Global||' "$(entry 2 | jq -r '.project + "|" + .repo + "|" + .type')"
assert_eq "a pointer to a secret is kept" "Decision The API key lives in 1Password." "$(entry 3 | jq -r '.type + " " + .text')"
rules="$(cat "$PS_WIKI_STATE/proposed-rules.md")"
assert_contains "rule candidate for every project" "(session abcd1234) for every project: Always run tests. Evidence: \"run the tests\"" "$rules"
assert_contains "rule candidate for one project" "for demo: Never push." "$rules"
assert_contains "the log counts both" "captured: 5 written, 5 dropped" "$(tail -1 "$PS_WIKI_STATE/capture.log")"
assert_eq "cursor advances to line count" "6" "$(cursor)"
log="$(cat "$FAKE_CLAUDE_LOG")"
assert_contains "model default is sonnet" "--model sonnet" "$log"
assert_contains "extractor has no tools, settings or MCP servers" "--tools  --setting-sources  --no-session-persistence --disable-slash-commands --strict-mcp-config" "$log"
assert_contains "extractor runs with the guard env" "env=1" "$log"
assert_contains "prompt carries the transcript" "prompt 2 about pnpm" "$(cat "$FAKE_CLAUDE_LOG.stdin")"

c1="$(calls)"
capture
assert_eq "no new lines: no claude call" "$c1" "$(calls)"
{ user_line "new prompt a"; user_line "new prompt b"; user_line "new prompt c"; } >> "$TR"
capture
assert_contains "second run sees new lines" "new prompt b" "$(cat "$FAKE_CLAUDE_LOG.stdin")"
assert_not_contains "second run skips captured lines" "prompt 1 about pnpm" "$(cat "$FAKE_CLAUDE_LOG.stdin")"
assert_eq "the cap is per session, not per Capture" "$SID-1.json $SID-2.json $SID-3.json " "$(waiting)"
assert_eq "the same rule is proposed once" "2" "$(grep -c '^- ' "$PS_WIKI_STATE/proposed-rules.md")"

reset
FAKE_CLAUDE_EXIT=1 capture
assert_eq "failed extractor leaves the cursor" "none" "$(cursor)"
PS_WIKI_CAPTURE_MODEL=haiku capture
assert_eq "the retry captures" "$SID-1.json " "$(waiting)"
assert_contains "model from env" "--model haiku" "$(cat "$FAKE_CLAUDE_LOG")"

reset
items "$(item fact project One.)" "$(item fact project Two.)"
mkdir -p "$QUEUE/$SID-2.json"; chmod 500 "$QUEUE/$SID-2.json"
capture 2>/dev/null; rc=$?
chmod 700 "$QUEUE/$SID-2.json"; rmdir "$QUEUE/$SID-2.json"
assert_eq "a half-written queue fails the Capture and is rolled back" "1 none " "$rc $(cursor) $(waiting)"
capture
assert_eq "and the retry queues both" "$SID-1.json $SID-2.json " "$(waiting)"

reset
printf '{"type":"result"}' > "$FAKE_CLAUDE_OUT"
capture
rc=$?
assert_eq "output without structured items fails and leaves the cursor" "1 none" "$rc $(cursor)"
reset
printf '{"structured_output":{"items":[]}}' > "$FAKE_CLAUDE_OUT"
capture
assert_eq "an empty list advances the cursor" "6" "$(cursor)"

finish
