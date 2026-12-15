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
  git -C "$PS_WIKI_DIR" "$@"
}

json_field() {
  jq -r "$1 // empty" <<<"$2" 2>/dev/null || true
}

session_key() {
  local id="${1:-nosession}"
  printf '%s' "${id//\//_}"
}

lock_acquire() {
  local lock="$PS_WIKI_STATE/sync.lock" tries=0
  while ! mkdir "$lock" 2>/dev/null; do
    if [ -n "$(find "$lock" -maxdepth 0 -mmin +5 2>/dev/null)" ]; then
      rmdir "$lock" 2>/dev/null || true
      continue
    fi
    tries=$((tries + 1))
    [ "$tries" -ge "${1:-20}" ] && return 1
    sleep 0.5
  done
  return 0
}

lock_release() {
  rmdir "$PS_WIKI_STATE/sync.lock" 2>/dev/null || true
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
