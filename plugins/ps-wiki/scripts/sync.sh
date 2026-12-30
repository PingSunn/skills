#!/usr/bin/env bash
# Usage: sync.sh commit|pull|push [one-line summary for the commit message]
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"

mode="${1:-push}"
summary="$(printf '%s' "${2:-}" | tr '\n' ' ')"

wiki_ready || exit 0
if [ "$mode" = commit ]; then tries=8; else tries=40; fi
lock_acquire "$tries" || { echo "another sync is running; nothing was synced, run this again" >&2; exit 1; }

changed_pages() {
  wiki_git -c core.quotePath=false diff --cached --name-only | sed -E 's#^wiki/##; s#\.md$##' | awk '
    $0 == "index" { next }
    { n++; if (n <= 5) out = out (n > 1 ? ", " : "") $0 }
    END { if (!n) out = "index"; if (n > 5) out = out " and " (n - 5) " more"; print out }'
}

commit_local() {
  python3 "$here/build-index.py" "$PS_WIKI_DIR" || echo "index.md not rebuilt" >&2
  [ -n "$(wiki_git status --porcelain 2>/dev/null)" ] || return 0
  wiki_git add -A >/dev/null 2>&1 || { sync_error_set "git add failed"; return 1; }
  wiki_git -c user.useConfigOnly=true commit -q --no-verify \
    -m "wiki sync: ${1:-$(changed_pages)} ($(hostname -s))" >/dev/null 2>&1 \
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
  branch=$(wiki_git symbolic-ref --quiet --short HEAD) || { sync_error_set "detached HEAD"; return 1; }
  [ -z "$(wiki_git rev-list "origin/$branch..HEAD" 2>/dev/null)" ] && return 0
  wiki_git push -q origin "$branch" >/dev/null 2>&1 || { sync_error_set "git push failed"; return 1; }
}

case "$mode" in
  commit) commit_local "$summary" ;;
  pull) commit_local "$summary" && rebase_on_remote && commit_local && sync_error_clear ;;
  push) commit_local "$summary" && rebase_on_remote && commit_local && push_remote && sync_error_clear ;;
  *) echo "usage: sync.sh commit|pull|push [summary]" >&2; exit 2 ;;
esac || { echo "wiki not synced: $(sync_error_get)" >&2; exit 1; }
