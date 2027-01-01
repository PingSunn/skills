#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
test_sandbox
make_fixture

start() {
  run_hook session-start.sh "$(jq -n --arg cwd "$FIXTURE_CWD" '{cwd: $cwd, source: "resume"}')"
}

mkdir -p "$SANDBOX/nobin"
for tool in git curl claude; do printf '#!/bin/sh\necho "$0" >> "%s/called"\n' "$SANDBOX" > "$SANDBOX/nobin/$tool"; chmod +x "$SANDBOX/nobin/$tool"; done
git -C "$FIXTURE_CWD" init -q
ctx="$(ctx_of "$(PATH="$SANDBOX/nobin:$PATH" start)")"
assert_eq "no git, network or claude call" "no" "$([ -e "$SANDBOX/called" ] && echo yes || echo no)"
rm -rf "$FIXTURE_CWD/.git"
assert_contains "project name" "project: \"demo\"" "$ctx"
assert_contains "where the knowledge base is" "https://notion.invalid/brain" "$ctx"
assert_contains "which data sources to search" "collection://projects for Projects & Systems, collection://knowledge for Knowledge" "$ctx"
assert_contains "where preferences are" "$RULES/preferences.md" "$ctx"
assert_not_contains "no project rules file: nothing injected" "Agent rules for this project" "$ctx"
assert_not_contains "no warning when the import is there" "WARNING" "$ctx"
mv "$HOME/.claude/CLAUDE.md" "$SANDBOX/claude-md"
assert_contains "warns when the import is missing" "does not import the Global agent rules (@~/setup/rules/agent-rules.md)" "$(ctx_of "$(start)")"
mv "$SANDBOX/claude-md" "$HOME/.claude/CLAUDE.md"
mv "$PS_WIKI_STATE/config.json" "$SANDBOX/config"
assert_contains "says so when it is not configured" "not set up" "$(start | jq -r .systemMessage)"
mv "$SANDBOX/config" "$PS_WIKI_STATE/config.json"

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

set_agent_rules '## Agent rules

- Last section rule.'
ctx="$(ctx_of "$(start)")"
assert_contains "section at EOF injected" "Last section rule." "$ctx"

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

exact="$(printf 'y%.0s' $(seq 1 9984))"
set_agent_rules "## Agent rules

$exact"
ctx="$(ctx_of "$(start)")"
assert_not_contains "exactly 10000 chars: not truncated" "truncated" "$ctx"
set_agent_rules "## Agent rules

${exact}y"
ctx="$(ctx_of "$(start)")"
assert_contains "10001 chars: truncated" "truncated" "$ctx"

long="$(printf 'x%.0s' $(seq 1 12000))"
set_agent_rules "## Agent rules

$long

TAILMARK"
ctx="$(ctx_of "$(start)")"
assert_contains "long section truncated note" "truncated" "$ctx"
assert_not_contains "truncated tail dropped" "TAILMARK" "$ctx"
longest="$(printf '%s' "$ctx" | grep -Eo 'x+' | awk '{ if (length($0) > m) m = length($0) } END { print m }')"
assert_eq "cap is 10000 characters (heading + 9984 x)" "9984" "$longest"

g() { git -c user.name=test -c user.email=test@example.invalid "$@"; }
g -C "$FIXTURE_CWD" init -q
g -C "$FIXTURE_CWD" commit -q --allow-empty -m init
g -C "$FIXTURE_CWD" worktree add -q -b feature-x "$SANDBOX/worktrees/feature-x"
mkdir -p "$SANDBOX/worktrees/feature-x/sub"
ctx="$(ctx_of "$(run_hook session-start.sh "$(jq -n --arg cwd "$SANDBOX/worktrees/feature-x/sub" '{cwd: $cwd, source: "resume"}')")")"
assert_contains "worktree maps to main repo's project by name" 'project: "demo"' "$ctx"

g -C "$SANDBOX/work" init -q main-checkout
g -C "$SANDBOX/work/main-checkout" commit -q --allow-empty -m init
g -C "$SANDBOX/work/main-checkout" worktree add -q -b branch-y "$SANDBOX/worktrees/branch-y"
mv "$RULES/projects/demo.md" "$RULES/projects/renamed.md"
{ printf -- '---\nrepo: ~/elsewhere\nrepo: %s/work/main-checkout\n---\n\n' "$SANDBOX"; cat "$RULES/projects/renamed.md"; } > "$RULES/projects/demo.md"
rm "$RULES/projects/renamed.md"
ctx="$(ctx_of "$(run_hook session-start.sh "$(jq -n --arg cwd "$SANDBOX/worktrees/branch-y" '{cwd: $cwd, source: "resume"}')")")"
assert_contains "worktree maps by repo: of main checkout" 'project: "demo"' "$ctx"
assert_contains "and its rules load" "Agent rules for this project" "$ctx"

finish
