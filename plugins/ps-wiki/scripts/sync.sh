#!/usr/bin/env bash
# Usage: sync.sh commit|pull|push
set -u

. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

mode="${1:-push}"

wiki_ready || exit 0
if [ "$mode" = commit ]; then lock_acquire 8 || exit 0; else lock_acquire 40 || exit 0; fi
trap lock_release EXIT

commit_local() {
  [ -n "$(wiki_git status --porcelain 2>/dev/null)" ] || return 0
  wiki_git add -A >/dev/null 2>&1 || { sync_error_set "git add failed"; return 1; }
  wiki_git -c user.useConfigOnly=true commit -q --no-verify \
    -m "wiki sync: $(date '+%Y-%m-%d %H:%M:%S') ($(hostname -s))" >/dev/null 2>&1 \
    || { sync_error_set "git commit failed"; return 1; }
}

rebase_on_remote() {
  local branch
  branch=$(wiki_git symbolic-ref --quiet --short HEAD) || { sync_error_set "detached HEAD"; return 1; }
  wiki_git fetch -q origin "$branch" >/dev/null 2>&1 || { sync_error_set "git fetch failed (offline or auth)"; return 1; }
  wiki_git merge-base --is-ancestor "origin/$branch" HEAD 2>/dev/null && return 0
  if ! wiki_git rebase -q "origin/$branch" >/dev/null 2>&1; then
    wiki_git rebase --abort >/dev/null 2>&1 || true
    sync_error_set "rebase on origin/$branch hit a conflict; resolve by hand in $PS_WIKI_DIR"
    return 1
  fi
}

push_remote() {
  local branch
  branch=$(wiki_git symbolic-ref --quiet --short HEAD) || return 1
  [ -z "$(wiki_git rev-list "origin/$branch..HEAD" 2>/dev/null)" ] && return 0
  wiki_git push -q origin "$branch" >/dev/null 2>&1 || { sync_error_set "git push failed"; return 1; }
}

case "$mode" in
  commit) commit_local ;;
  pull) commit_local && rebase_on_remote && sync_error_clear ;;
  push) commit_local && rebase_on_remote && push_remote && sync_error_clear ;;
  *) echo "usage: sync.sh commit|pull|push" >&2; exit 2 ;;
esac
exit 0
