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
  SANDBOX="$(mktemp -d "${TMPDIR:-/tmp}/ps-wiki-test.XXXXXX")"
  export HOME="$SANDBOX/home"
  export PS_WIKI_DIR="$SANDBOX/wiki"
  export PS_WIKI_STATE="$SANDBOX/state"
  export GIT_CONFIG_NOSYSTEM=1
  mkdir -p "$HOME" "$PS_WIKI_STATE"
  trap 'sandbox_cleanup' EXIT
}

make_fixture() {
  mkdir -p "$PS_WIKI_DIR/wiki/projects" "$PS_WIKI_DIR/wiki/lessons"
  printf '# Schema\n' > "$PS_WIKI_DIR/SCHEMA.md"
  printf '# Index\n' > "$PS_WIKI_DIR/index.md"
  cat > "$PS_WIKI_DIR/wiki/projects/demo.md" <<'PAGE'
---
type: project
summary: Demo project
status: active
created: 2026-01-01
updated: 2026-01-02
tags: []
---

# Demo

Body text.
PAGE
  git -C "$PS_WIKI_DIR" init -q
  git -C "$PS_WIKI_DIR" add -A
  git -C "$PS_WIKI_DIR" -c user.name=test -c user.email=test@example.invalid commit -q -m fixture
  git -C "$PS_WIKI_DIR" config user.name test
  git -C "$PS_WIKI_DIR" config user.email test@example.invalid
  FIXTURE_CWD="$SANDBOX/work/demo"
  mkdir -p "$FIXTURE_CWD"
}

set_agent_rules() {
  printf '\n%s\n' "$1" >> "$PS_WIKI_DIR/wiki/projects/demo.md"
}

add_remote() {
  local branch
  git init -q --bare "$SANDBOX/remote.git"
  branch="$(git -C "$PS_WIKI_DIR" symbolic-ref --short HEAD)"
  git -C "$SANDBOX/remote.git" symbolic-ref HEAD "refs/heads/$branch"
  git -C "$PS_WIKI_DIR" remote add origin "$SANDBOX/remote.git"
  git -C "$PS_WIKI_DIR" push -q -u origin "$branch"
}

hold_sync_lock() {
  python3 -c 'import fcntl, sys, time; f = open(sys.argv[1], "a"); fcntl.flock(f, fcntl.LOCK_EX); open(sys.argv[2], "w"); time.sleep(60)' \
    "$PS_WIKI_STATE/sync.flock" "$SANDBOX/held" &
  HOLDER=$!
  until [ -e "$SANDBOX/held" ]; do sleep 0.1; done
  rm -f "$SANDBOX/held"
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
