#!/usr/bin/env bash
# Runs the plugin scripts against a throwaway HOME and git repo; touches nothing real.
set -euo pipefail

hook=$(cd "$(dirname "$0")/.." && pwd)/scripts/rehydrate.sh
tmp=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home"
export GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
failed=0

run() { jq -n --arg s "$1" --arg c "$2" '{source: $s, cwd: $c}' | bash "$hook" | jq -r '.hookSpecificOutput.additionalContext'; }
has() { if grep -qF -- "$3" <<<"$2"; then echo "ok   $1"; else echo "FAIL $1: missing '$3'"; failed=1; fi; }
hasnt() { if grep -qF -- "$3" <<<"$2"; then echo "FAIL $1: has '$3'"; failed=1; else echo "ok   $1"; fi; }
silent() { if [ -z "$2" ]; then echo "ok   $1"; else echo "FAIL $1: not silent"; failed=1; fi; }

repo="$tmp/shop"
mkdir -p "$repo/.pingsunn-kit/ps-factory"
git -C "$tmp" init -q -b main shop
echo policy > "$repo/.pingsunn-kit/ps-factory/policy.md"
git -C "$repo" add -A && git -C "$repo" commit -qm init

silent "no state folder" "$(run clear "$repo")"

stories="$HOME/.pingsunn-kit/ps-factory/shop/stories"
mkdir -p "$stories"
printf '# cart\n\n- Status: in review, round 2\n' > "$stories/cart.md"
printf '# search\n\n- Status: closed\n' > "$stories/search.md"
printf '# legacy notes without a status line\n' > "$stories/legacy.md"

out=$(run clear "$repo")
has "root lists an open Story" "$out" "- cart: in review, round 2 ($stories/cart.md)"
hasnt "root skips a closed Story" "$out" "search"
hasnt "root skips notes from before 0.5.0" "$out" "legacy"
silent "startup is ignored" "$(run startup "$repo")"

git -C "$repo" worktree add -q -b feat/cart "$tmp/wt-story"
git -C "$repo" worktree add -q -b feat/cart--totals "$tmp/wt-slice"
git -C "$repo" worktree add -q -b other "$tmp/wt-other"
has "Story branch points at its notes" "$(run compact "$tmp/wt-story")" "$stories/cart.md"
has "Slice branch points at the Story's notes" "$(run compact "$tmp/wt-slice")" "$stories/cart.md"
silent "unrelated branch is ignored" "$(run compact "$tmp/wt-other")"

multi="$tmp/multi"
mkdir -p "$multi/.pingsunn-kit/ps-factory" "$HOME/.pingsunn-kit/ps-factory/multi/stories"
printf "1. \`api\`\n" > "$multi/.pingsunn-kit/ps-factory/workspace.md"
git clone -q "$repo" "$multi/api"
printf -- '- Status: building\n' > "$HOME/.pingsunn-kit/ps-factory/multi/stories/pay.md"
has "folder of Repos lists its Stories" "$(run resume "$multi")" "- pay: building"
silent "a Repo of a multi-Repo Workspace is not the root" "$(run resume "$multi/api")"
git -C "$multi/api" worktree add -q -b feat/pay "$tmp/wt-api"
has "a Repo's worktree uses the Workspace's notes" "$(run resume "$tmp/wt-api")" "ps-factory/multi/stories/pay.md"

check="$(dirname "$hook")/check-private-terms.sh"
terms="$HOME/.pingsunn-kit/ps-factory/private-terms.txt"
msg="$tmp/msg.txt"
rm -f "$terms"

# scan <name> <status> <stderr part, or empty for silence> <text> [file]
scan() {
  local rc=0 out
  if [ "${5:-}" = file ]; then
    printf '%s\n' "$4" > "$msg"
    out=$(bash "$check" "$msg" 2>&1) || rc=$?
  else
    out=$(bash "$check" 2>&1 <<<"$4") || rc=$?
  fi
  if [ "$rc" != "$2" ]; then echo "FAIL $1: status $rc, not $2"; failed=1
  elif [ -z "$3" ]; then silent "$1" "$out"
  else has "$1" "$out" "$3"
  fi
}

scan "no terms file" 0 "nothing was checked" "Zorblat"
printf '\n# only a comment\n\n' > "$terms"
scan "empty terms file" 0 "nothing was checked" "only a comment"
printf '# Quibble\n\n  # indented note\nZorblat \r\nacme.invalid\nMoon Cheese' > "$terms"
printf '\xef\xbb\xbfZorblat\n' > "$msg.bom"
cp "$terms" "$msg.terms" && cp "$msg.bom" "$terms"
scan "a BOM does not hide the first term" 1 "Zorblat" "zorblat"
cp "$msg.terms" "$terms"
scan "no match" 0 "" "A plain title"
scan "no match from a file" 0 "" "A plain title" file
scan "match from stdin" 1 "Zorblat" "Fix the Zorblat export"
scan "match from a file" 1 "Zorblat" "Fix the Zorblat export" file
scan "case-insensitive match" 1 "Moon Cheese" "the moon CHEESE host"
scan "last line without a newline" 1 "Moon Cheese" "Moon Cheese"
scan "comment lines are not terms" 0 "" "Quibble, only a comment, indented note"
scan "terms are fixed strings" 0 "" "acmeXinvalid"
both=$(bash "$check" 2>&1 <<<"zorblat at ACME.invalid") || true
has "names the first of two matches" "$both" "Zorblat"
has "names the second of two matches" "$both" "acme.invalid"
rc=0; bash "$check" "$tmp/absent" >/dev/null 2>&1 || rc=$?
if [ "$rc" = 2 ]; then echo "ok   missing input file fails"; else echo "FAIL missing input file: status $rc"; failed=1; fi

exit "$failed"
