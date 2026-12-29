#!/usr/bin/env bash
# Runs scripts/rehydrate.sh against a throwaway HOME and git repo; touches nothing real.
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

exit "$failed"
