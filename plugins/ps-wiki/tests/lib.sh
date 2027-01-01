#!/usr/bin/env bash

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(dirname "$TESTS_DIR")"
SCRIPTS="$PLUGIN_ROOT/scripts"

T_PASS=0
T_FAIL=0

sandbox_cleanup() {
  [ -n "${SANDBOX:-}" ] || return 0
  pkill -f "$SANDBOX" 2>/dev/null || true
  rm -rf "$SANDBOX"
}

test_sandbox() {
  SANDBOX="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/ps-wiki-test.XXXXXX")" && pwd -P)"
  export HOME="$SANDBOX/home"
  export PS_WIKI_STATE="$SANDBOX/state"
  export GIT_CONFIG_NOSYSTEM=1
  RULES="$HOME/setup/rules"
  mkdir -p "$HOME/.claude" "$PS_WIKI_STATE" "$RULES/projects"
  trap 'sandbox_cleanup' EXIT
}

make_fixture() {
  jq -n --arg r "$RULES" '{rules_dir:$r,brain_page:"https://notion.invalid/brain",projects:"collection://projects",knowledge:"collection://knowledge",global_page:"https://notion.invalid/global"}' > "$PS_WIKI_STATE/config.json"
  printf '# Global agent rules\n' > "$RULES/agent-rules.md"
  printf '@~/setup/rules/agent-rules.md\n' > "$HOME/.claude/CLAUDE.md"
  FIXTURE_CWD="$SANDBOX/work/demo"
  mkdir -p "$FIXTURE_CWD"
}

set_agent_rules() {
  printf '%s\n' "$1" > "$RULES/projects/demo.md"
}

run_hook() {
  local script="$1" json="$2"
  printf '%s' "$json" | bash "$SCRIPTS/$script"
}

ok() {
  T_PASS=$((T_PASS + 1))
  printf '  PASS %s\n' "$1"
}

bad() {
  T_FAIL=$((T_FAIL + 1))
  printf '  FAIL %s\n' "$1"
  [ -n "${2:-}" ] && printf '       %s\n' "$2"
}

assert_eq() {
  if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "expected [$2] got [$3]"; fi
}

assert_contains() {
  case "$3" in
    *"$2"*) ok "$1" ;;
    *) bad "$1" "missing [$2]" ;;
  esac
}

assert_not_contains() {
  case "$3" in
    *"$2"*) bad "$1" "unexpected [$2]" ;;
    *) ok "$1" ;;
  esac
}

ctx_of() {
  jq -r '.hookSpecificOutput.additionalContext // empty' <<<"$1"
}

finish() {
  printf '  %s passed, %s failed\n' "$T_PASS" "$T_FAIL"
  [ "$T_FAIL" -eq 0 ]
}
