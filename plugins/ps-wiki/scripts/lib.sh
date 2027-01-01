#!/usr/bin/env bash

PS_WIKI_STATE="${PS_WIKI_STATE:-$HOME/.pingsunn-kit/ps-wiki}"
CONFIG="$PS_WIKI_STATE/config.json"
export USER="${USER:-$(id -un)}"
# shellcheck disable=SC2034
CONFIG_KEYS="rules_dir brain_page projects knowledge global_page"

mkdir -p "$PS_WIKI_STATE" 2>/dev/null || true

config() {
  jq -r --arg key "$1" '.[$key] // empty' "$CONFIG" 2>/dev/null
}

configured() {
  jq -e --arg keys "$CONFIG_KEYS" '. as $c | $keys | split(" ") | all(. as $k | $c[$k] | type == "string" and length > 0)' "$CONFIG" >/dev/null 2>&1
}

rules_page() {
  printf '%s/agent-rules.md' "$(config rules_dir)"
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

# shellcheck disable=SC2034
JOB_FILES="lib.sh capture-run.sh notion-push.sh background.sh"

job_installed() {
  [ -f "$PS_WIKI_STATE/bin/background.sh" ] && [ -d "$PS_WIKI_STATE/queue" ]
}

repo_root() {
  local top dir link
  top="$(cd "$1" 2>/dev/null && pwd -P)" || { printf '%s' "$1"; return 0; }
  dir="$top"
  until [ -e "$dir/.git" ]; do
    [ "$dir" != / ] || { printf '%s' "$top"; return 0; }
    dir="$(dirname "$dir")"
  done
  link="$(sed -n 's/^gitdir: //p' "$dir/.git" 2>/dev/null)"
  case "$link" in */.git/worktrees/*) dir="${link%/.git/worktrees/*}" ;; esac
  printf '%s' "$dir"
}

project_rules_for() {
  local root="$1" page repo
  for page in "$(config rules_dir)"/projects/*.md; do
    [ -f "$page" ] || continue
    repo="$(sed -n '2,25{/^repo:/{s/^repo:[[:space:]]*//;s/[[:space:]]*$//;p;q;};}' "$page")"
    repo="${repo/#\~/$HOME}"
    if [ -n "$repo" ] && [ "${repo%/}" = "$root" ]; then printf '%s' "$page"; return 0; fi
  done
  page="$(config rules_dir)/projects/$(basename "$root").md"
  [ -f "$page" ] && printf '%s' "$page"
}

project_name() {
  local root page
  root="$(repo_root "$1")"
  if page="$(project_rules_for "$root")"; then basename "$page" .md; else basename "$root"; fi
}

notion_denied() {
  local dir file
  for dir in "$1" "$(repo_root "$1")"; do
    while :; do
      for file in "$dir/.claude/settings.json" "$dir/.claude/settings.local.json"; do
        [ -f "$file" ] || continue
        jq -e '[.permissions.deny[]?] | any(test("^mcp__(\\*|claude_ai_\\*|claude_ai_Notion(__(notion-)?\\*)?)$"))' "$file" >/dev/null 2>&1
        case $? in 1|4) ;; *) return 0 ;; esac
      done
      case "$dir" in /|.|'') break ;; esac
      dir="$(dirname "$dir")"
    done
  done
  return 1
}

capture_allowed() {
  local cwd="$1" transcript="$2" dir
  case "$cwd" in "$HOME/.orca/bots"|"$HOME/.orca/bots/"*) return 1 ;; esac
  ! notion_denied "$cwd" || return 1
  while IFS= read -r dir; do
    ! notion_denied "$dir" || return 1
  done < <(grep -oE '"cwd":"([^"\\]|\\.)*"' "$transcript" | sort -u | sed 's/^"cwd"://' | jq -r .)
}

capture_guard() {
  [ -z "${PS_WIKI_CAPTURE_RUN:-}" ] || exit 0
}
