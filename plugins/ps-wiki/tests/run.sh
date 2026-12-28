#!/usr/bin/env bash
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="$(mktemp -d "${TMPDIR:-/tmp}/ps-wiki-run.XXXXXX")"
trap 'rm -rf "$out"' EXIT
failed=0
ran=0

for t in "$here"/test-*.sh; do
  [ -e "$t" ] || continue
  ( bash "$t" > "$out/$(basename "$t").log" 2>&1; printf '%s' "$?" > "$out/$(basename "$t").rc" ) &
done
wait

for log in "$out"/*.log; do
  [ -e "$log" ] || continue
  ran=$((ran + 1))
  basename "$log" .log
  cat "$log"
  [ "$(cat "${log%.log}.rc")" = 0 ] || failed=$((failed + 1))
done

printf '\n%s test files, %s failed\n' "$ran" "$failed"
[ "$failed" -eq 0 ] && [ "$ran" -gt 0 ]
