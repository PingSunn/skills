#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
test_sandbox
make_fixture

start() {
  run_hook session-start.sh "$(jq -n --arg cwd "$FIXTURE_CWD" '{cwd: $cwd, source: "resume"}')"
}

out="$(start)"
ctx="$(ctx_of "$out")"
assert_contains "project page matches cwd" 'maps to project "demo"' "$ctx"
assert_not_contains "no Agent rules section: nothing injected" "Agent rules" "${ctx#*Read the full page}"
assert_not_contains "no inbox: no Drafts line" "waiting in the Inbox" "$ctx"

set_agent_rules '## Agent rules

- Always run the linter.
- Never push to main.

## Notes

Not a rule.'
ctx="$(ctx_of "$(start)")"
assert_contains "Agent rules heading injected" "## Agent rules" "$ctx"
assert_contains "Agent rules first line" "Always run the linter." "$ctx"
assert_contains "Agent rules last line" "Never push to main." "$ctx"
assert_not_contains "stops before next ## heading" "Not a rule." "$ctx"

make_fixture_page_reset() { git -C "$PS_WIKI_DIR" checkout -q -- wiki/projects/demo.md; }
make_fixture_page_reset
set_agent_rules '## Agent rules

- Last section rule.'
ctx="$(ctx_of "$(start)")"
assert_contains "section at EOF injected" "Last section rule." "$ctx"

make_fixture_page_reset
set_agent_rules '## Agent rules

- Rule before fence.

```bash
## not a heading
echo hi
```

### Sub heading

- Rule after fence.
- จำไว้: ใช้ภาษาไทยในคำตอบ

## Agent rules

- Duplicate section rule.'
ctx="$(ctx_of "$(start)")"
assert_contains "fenced ## line does not end section" "Rule after fence." "$ctx"
assert_contains "### subheading kept" "### Sub heading" "$ctx"
assert_contains "Thai text kept" "ใช้ภาษาไทยในคำตอบ" "$ctx"
assert_not_contains "duplicate section not injected" "Duplicate section rule." "$ctx"

make_fixture_page_reset
printf '## Agent rules\n\n- No frontmatter rule.\n' > "$PS_WIKI_DIR/wiki/projects/demo.md"
ctx="$(ctx_of "$(start)")"
assert_contains "page without frontmatter still injects" "No frontmatter rule." "$ctx"

make_fixture_page_reset
exact="$(printf 'y%.0s' $(seq 1 9984))"
set_agent_rules "## Agent rules

$exact"
ctx="$(ctx_of "$(start)")"
assert_not_contains "exactly 10000 chars: not truncated" "truncated" "$ctx"
make_fixture_page_reset
set_agent_rules "## Agent rules

${exact}y"
ctx="$(ctx_of "$(start)")"
assert_contains "10001 chars: truncated" "truncated" "$ctx"

make_fixture_page_reset
long="$(printf 'x%.0s' $(seq 1 12000))"
set_agent_rules "## Agent rules

$long

TAILMARK"
ctx="$(ctx_of "$(start)")"
assert_contains "long section truncated note" "truncated" "$ctx"
assert_not_contains "truncated tail dropped" "TAILMARK" "$ctx"
longest="$(printf '%s' "$ctx" | grep -Eo 'x+' | awk '{ if (length($0) > m) m = length($0) } END { print m }')"
assert_eq "cap is 10000 characters (heading + 9984 x)" "9984" "$longest"

make_fixture_page_reset
add_drafts 1
ctx="$(ctx_of "$(start)")"
assert_contains "1 Draft singular" "1 Draft waiting in the Inbox — /ps-wiki:review" "$ctx"
add_drafts 3
ctx="$(ctx_of "$(start)")"
assert_contains "N Drafts plural" "3 Drafts waiting in the Inbox — /ps-wiki:review" "$ctx"
n="$(printf '%s' "$ctx" | grep -c 'waiting in the Inbox')"
assert_eq "exactly one Drafts line" "1" "$n"
rm -f "$PS_WIKI_DIR"/inbox/*.md
ctx="$(ctx_of "$(start)")"
assert_not_contains "empty inbox: no line" "waiting in the Inbox" "$ctx"
printf 'x' > "$PS_WIKI_DIR/inbox/notes.txt"
ctx="$(ctx_of "$(start)")"
assert_not_contains "non-md files not counted" "waiting in the Inbox" "$ctx"

make_fixture_page_reset
g() { git -c user.name=test -c user.email=test@example.invalid "$@"; }
g -C "$FIXTURE_CWD" init -q
g -C "$FIXTURE_CWD" commit -q --allow-empty -m init
g -C "$FIXTURE_CWD" worktree add -q -b feature-x "$SANDBOX/worktrees/feature-x"
mkdir -p "$SANDBOX/worktrees/feature-x/sub"
ctx="$(ctx_of "$(run_hook session-start.sh "$(jq -n --arg cwd "$SANDBOX/worktrees/feature-x/sub" '{cwd: $cwd, source: "resume"}')")")"
assert_contains "worktree maps to main repo's project by name" 'maps to project "demo"' "$ctx"

g -C "$SANDBOX/work" init -q main-checkout
g -C "$SANDBOX/work/main-checkout" commit -q --allow-empty -m init
g -C "$SANDBOX/work/main-checkout" worktree add -q -b branch-y "$SANDBOX/worktrees/branch-y"
sed -i.bak 's|^tags: \[\]|repo: '"$(cd "$SANDBOX" && pwd -P)"'/work/main-checkout|' "$PS_WIKI_DIR/wiki/projects/demo.md"
ctx="$(ctx_of "$(run_hook session-start.sh "$(jq -n --arg cwd "$SANDBOX/worktrees/branch-y" '{cwd: $cwd, source: "resume"}')")")"
assert_contains "worktree maps by repo: of main checkout" 'maps to project "demo"' "$ctx"
rm -f "$PS_WIKI_DIR/wiki/projects/demo.md.bak"
make_fixture_page_reset

out="$(run_hook session-start.sh "$(jq -n --arg cwd "$FIXTURE_CWD" '{cwd: $cwd, source: "startup"}')")"
assert_eq "startup source returns valid JSON without hanging" "SessionStart" "$(jq -r .hookSpecificOutput.hookEventName <<<"$out")"

finish
