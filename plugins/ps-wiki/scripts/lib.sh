#!/usr/bin/env bash

PS_WIKI_DIR="${PS_WIKI_DIR:-$HOME/ps-wiki}"
PS_WIKI_STATE="${PS_WIKI_STATE:-$HOME/.pingsunn-kit/ps-wiki}"
export GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh -o BatchMode=yes -o ConnectTimeout=8}"
export GIT_TERMINAL_PROMPT=0

mkdir -p "$PS_WIKI_STATE" 2>/dev/null || true

rules_page() {
  printf '%s/wiki/agent-rules.md' "$PS_WIKI_DIR"
}

rules_import_line() {
  local p
  p="$(rules_page)"
  case "$p" in "$HOME"/*) p=\~/"${p#"$HOME"/}" ;; esac
  printf '@%s' "$p"
}

rules_imported() {
  grep -qxF "$(rules_import_line)" "$HOME/.claude/CLAUDE.md" 2>/dev/null
}

wiki_ready() {
  [ -d "$PS_WIKI_DIR/.git" ]
}

wiki_git() {
  git -C "$PS_WIKI_DIR" "$@" 9>&-
}

json_field() {
  jq -r "$1 // empty" <<<"$2" 2>/dev/null || true
}

session_key() {
  local id="${1:-nosession}"
  printf '%s' "${id//\//_}"
}

try_flock() {
  python3 -c 'import fcntl, sys; fcntl.flock(int(sys.argv[1]), fcntl.LOCK_EX | fcntl.LOCK_NB)' "$1" 2>/dev/null
}

lock_acquire() {
  local tries=0
  exec 9>>"$PS_WIKI_STATE/sync.flock" || return 1
  until try_flock 9; do
    tries=$((tries + 1))
    [ "$tries" -ge "${1:-20}" ] && { exec 9>&-; return 1; }
    sleep 0.5
  done
}

lock_release() {
  exec 9>&-
}

# shellcheck disable=SC2034
JOB_FILES="lib.sh sync.sh build-index.py capture-run.sh background.sh"

job_installed() {
  [ -f "$PS_WIKI_STATE/bin/background.sh" ] && [ -d "$PS_WIKI_STATE/queue" ]
}

request_sync() {
  : > "$PS_WIKI_STATE/queue/sync"
}

sync_error_set() {
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M')" "$1" > "$PS_WIKI_STATE/sync-error"
}

sync_error_clear() {
  rm -f "$PS_WIKI_STATE/sync-error"
}

sync_error_get() {
  [ -f "$PS_WIKI_STATE/sync-error" ] && cat "$PS_WIKI_STATE/sync-error"
}

project_pages() {
  [ -d "$PS_WIKI_DIR/wiki/projects" ] || return 0
  find "$PS_WIKI_DIR/wiki/projects" -type f -name '*.md' | LC_ALL=C sort
}

repo_root() {
  local top common
  top=$(git -C "$1" rev-parse --show-toplevel 2>/dev/null) || { printf '%s' "$1"; return 0; }
  common=$(git -C "$1" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
  if [ "$(basename "$common")" = ".git" ]; then
    printf '%s' "$(dirname "$common")"
  else
    printf '%s' "$top"
  fi
}

project_page_for() {
  local cwd="$1" top name page repo
  top=$(repo_root "$cwd")
  while IFS= read -r page; do
    repo=$(sed -n '2,25{/^repo:/{s/^repo:[[:space:]]*//;s/[[:space:]]*$//;p;q;};}' "$page")
    repo="${repo/#\~/$HOME}"
    if [ -n "$repo" ] && [ "${repo%/}" = "${top%/}" ]; then
      printf '%s' "$page"
      return 0
    fi
  done < <(project_pages)
  name=$(basename "$top")
  page=$(project_pages | awk -v n="/$name.md" 'substr($0, length($0) - length(n) + 1) == n' | head -n 1)
  if [ -n "$page" ]; then
    printf '%s' "$page"
    return 0
  fi
  return 1
}

frontmatter_field() {
  sed -n '2,25{/^'"$2"':/{s/^'"$2"':[[:space:]]*//;p;q;};}' "$1"
}

in_wiki() {
  case "$1" in
    "$PS_WIKI_DIR"|"$PS_WIKI_DIR"/*) return 0 ;;
  esac
  local real
  real=$(cd "$1" 2>/dev/null && pwd -P) || return 1
  case "$real" in
    "$(cd "$PS_WIKI_DIR" 2>/dev/null && pwd -P)"|"$(cd "$PS_WIKI_DIR" 2>/dev/null && pwd -P)"/*) return 0 ;;
  esac
  return 1
}

capture_guard() {
  [ -z "${PS_WIKI_CAPTURE_RUN:-}" ] || exit 0
}
