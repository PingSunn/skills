#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
test_sandbox
make_fixture

route() {
  ctx_of "$(run_hook user-prompt.sh "$(jq -n --arg p "$1" '{prompt: $p}')")"
}

for p in "remember this" "Remember that we use pnpm" "จำไว้" "จำอันนี้" "จำด้วย" "จำไว้นะ" "ช่วยจำด้วยนะ"; do
  assert_contains "log route: $p" "ps-wiki:log" "$(route "$p")"
done

assert_contains "url + keep routes to ingest" "ps-wiki:ingest" "$(route "จำไว้ https://example.com/post")"
assert_contains "url + remember routes to ingest" "ps-wiki:ingest" "$(route "remember https://example.com/post")"
assert_contains "ingest keyword routes to ingest" "ps-wiki:ingest" "$(route "ingest this doc")"

assert_eq "จำนวน does not match" "" "$(route "จำนวนผู้ใช้เท่าไหร่")"
assert_eq "plain prompt does not match" "" "$(route "fix the failing test")"

finish
