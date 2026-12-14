#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
test_sandbox
make_fixture

start() {
  ctx_of "$(run_hook session-start.sh "$(jq -n --arg cwd "$FIXTURE_CWD" '{cwd: $cwd, source: "resume"}')")"
}
line="@$PS_WIKI_DIR/wiki/agent-rules.md"
claude_md="$HOME/.claude/CLAUDE.md"

assert_not_contains "no agent-rules page: no warning" "does not import" "$(start)"

printf '# Global agent rules\n\n- Rule one.\n' > "$PS_WIKI_DIR/wiki/agent-rules.md"
ctx="$(start)"
assert_contains "page but no import: warning" "does not import the Global agent rules" "$ctx"
assert_contains "warning points at the page" "Read $PS_WIKI_DIR/wiki/agent-rules.md now" "$ctx"

out="$(bash "$SCRIPTS/setup.sh" rules 2>/dev/null)"
assert_contains "rules creates CLAUDE.md" "added $line" "$out"
assert_eq "CLAUDE.md is the import line" "$line" "$(cat "$claude_md")"
assert_not_contains "import present: no warning" "does not import" "$(start)"

out="$(bash "$SCRIPTS/setup.sh" rules 2>/dev/null)"
assert_contains "rules is idempotent" "already imports" "$out"
assert_eq "line written once" "1" "$(grep -cxF "$line" "$claude_md")"

printf '# Mine\n\n- Keep me.\n' > "$claude_md"
bash "$SCRIPTS/setup.sh" rules >/dev/null 2>&1
assert_contains "existing content kept" "- Keep me." "$(cat "$claude_md")"
assert_eq "import appended as last line" "$line" "$(tail -1 "$claude_md")"

err="$(bash "$SCRIPTS/setup.sh" rules 2>&1 >/dev/null)"
assert_contains "warns when wiki is outside HOME" "outside \$HOME" "$err"

HOME_WIKI="$HOME/ps-wiki"
mkdir -p "$HOME_WIKI/wiki" && printf 'x\n' > "$HOME_WIKI/wiki/agent-rules.md"
out="$(PS_WIKI_DIR="$HOME_WIKI" bash "$SCRIPTS/setup.sh" rules 2>&1)"
assert_contains "path under HOME uses ~" "added @~/ps-wiki/wiki/agent-rules.md" "$out"
assert_not_contains "no outside-HOME warning under HOME" "outside" "$out"

check="$(bash "$SCRIPTS/setup.sh" check 2>/dev/null | awk -F'\t' '$2 == "rules" {print $1}')"
assert_eq "check reports rules ok" "ok" "$check"
printf "# Mine\n" > "$claude_md"
check="$(bash "$SCRIPTS/setup.sh" check 2>/dev/null | awk -F'\t' '$2 == "rules" {print $1}')"
assert_eq "check fails without the import" "fail" "$check"

finish
