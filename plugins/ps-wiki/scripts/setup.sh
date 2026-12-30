#!/usr/bin/env bash
# Usage: setup.sh check | remote | clone [git-url] | scaffold | rules | launchd
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/.." && pwd)"
. "$here/lib.sh"

cmd="${1:-check}"
w="$PS_WIKI_DIR"
label="com.pingsunn-kit.ps-wiki.sync"
fails=0
union_files="index.md proposed-rules.md"

union_merged() {
  grep -Eq "^${1//./\\.}[[:space:]]+merge=union" "$w/.gitattributes" 2>/dev/null
}

report() {
  printf '%s\t%s\t%s\n' "$1" "$2" "${3:-}"
  [ "$1" = fail ] && fails=$((fails + 1))
  return 0
}

do_check() {
  if [ ! -d "$w" ]; then
    report fail wiki-dir "$w does not exist"
    return
  fi
  report ok wiki-dir "$w"

  if ! wiki_ready; then
    report fail git-repo "$w is not a git repo"
    return
  fi
  report ok git-repo "branch $(wiki_git symbolic-ref --quiet --short HEAD 2>/dev/null || echo '?')"

  local f missing=""
  for f in SCHEMA.md index.md; do
    [ -f "$w/$f" ] || missing="$missing $f"
  done
  if [ -n "$missing" ]; then report fail layout "missing:$missing"; else report ok layout "SCHEMA.md index.md"; fi

  local unmerged=""
  for f in $union_files; do
    union_merged "$f" || unmerged="$unmerged $f"
  done
  if [ -z "$unmerged" ]; then
    report ok union-merge "$union_files"
  else
    report warn union-merge "not merge=union:$unmerged; writes from two machines can conflict (setup.sh scaffold)"
  fi

  if [ -d "$w/.obsidian" ]; then
    report warn obsidian ".obsidian/ present; the plugin does not need it"
  else
    report ok obsidian "no .obsidian/"
  fi

  local links
  links="$(bash "$here/check-links.sh" "$w" 2>/dev/null | tail -1)"
  case "$links" in
    "broken links: 0, leftover wikilinks: 0") report ok links "$links" ;;
    *) report warn links "$links (run convert-wikilinks.py / check-links.sh)" ;;
  esac

  local url
  url="$(wiki_git remote get-url origin 2>/dev/null || true)"
  if [ -z "$url" ]; then
    report fail remote "no origin remote"
  elif wiki_git push --dry-run -q origin HEAD >/dev/null 2>&1; then
    report ok remote "$url (push works without a prompt)"
  else
    report fail remote "$url (push --dry-run failed: auth, network or the branch is behind)"
  fi

  if [ "$(uname -s)" = Darwin ]; then
    local wd job=""
    if launchctl print "gui/$(id -u)/$label" >/dev/null 2>&1; then job="$HOME/Library/LaunchAgents/$label.plist"
    elif launchctl print "system/$label.$(id -un)" >/dev/null 2>&1; then job="/Library/LaunchDaemons/$label.$(id -un).plist"; fi
    if [ -n "$job" ]; then
      wd="$(plutil -extract EnvironmentVariables.PS_WIKI_DIR raw "$job" 2>/dev/null || true)"
      local stale="" f
      for f in $JOB_FILES; do cmp -s "$here/$f" "$PS_WIKI_STATE/bin/$f" || stale=1; done
      plutil -extract QueueDirectories.0 raw "$job" >/dev/null 2>&1 || stale=1
      if [ -n "$stale" ]; then report warn launchd "the job is from another plugin version (setup.sh launchd)"
      elif [ "$wd" = "$w" ]; then report ok launchd "$label syncs $w"; else report warn launchd "$label points at '$wd', not $w"; fi
    else
      report warn launchd "background sync not installed (setup.sh launchd)"
    fi
  else
    report skip launchd "not macOS; schedule sync.sh push with cron or systemd"
  fi

  if [ ! -f "$(rules_page)" ]; then
    report warn rules "$(rules_page) does not exist (setup.sh scaffold adds it)"
  elif rules_imported; then
    report ok rules \~/.claude/CLAUDE.md" imports $(rules_import_line)"
  else
    report fail rules \~/.claude/CLAUDE.md" does not import $(rules_import_line) (setup.sh rules)"
  fi

  if err="$(sync_error_get)"; then report warn last-sync "$err"; else report ok last-sync "no recorded error"; fi

  local out
  out="$(jq -nc --arg c "$w" '{cwd:$c,source:"clear"}' | bash "$here/session-start.sh" 2>/dev/null)"
  if jq -e '.hookSpecificOutput.additionalContext | contains("[ps-wiki]")' >/dev/null 2>&1 <<<"$out"; then
    report ok hook "SessionStart hook produces context"
  else
    report fail hook "SessionStart hook output was not valid"
  fi

  if [ "$w" != "$HOME/ps-wiki" ]; then
    local s="$HOME/.claude/settings.json" set=""
    set="$(jq -r '.env.PS_WIKI_DIR // empty' "$s" 2>/dev/null || true)"
    if [ "$set" = "$w" ]; then report ok env "PS_WIKI_DIR set in settings.json"; else report fail env "PS_WIKI_DIR=$w is not in $s env; hooks would look at ~/ps-wiki"; fi
  fi
}

do_remote() {
  if [ -n "${PS_WIKI_REMOTE:-}" ]; then
    printf '%s\n' "$PS_WIKI_REMOTE"
    return 0
  fi
  command -v gh >/dev/null 2>&1 || return 1
  local login name
  login="$(gh api user -q .login 2>/dev/null)" || return 1
  [ -n "$login" ] || return 1
  for name in ${PS_WIKI_REPO_NAMES:-brain ps-wiki wiki}; do
    if gh repo view "$login/$name" --json name >/dev/null 2>&1; then
      printf 'git@github.com:%s/%s.git\n' "$login" "$name"
      return 0
    fi
  done
  return 1
}

do_clone() {
  local url="${1:-}"
  if [ -z "$url" ]; then
    url="$(do_remote)" || { echo "no wiki repo found: set PS_WIKI_REMOTE or pass a URL" >&2; exit 3; }
  fi
  if [ -e "$w" ]; then
    echo "$w already exists; not cloning" >&2
    exit 1
  fi
  mkdir -p "$(dirname "$w")"
  git clone -q "$url" "$w" || { echo "clone failed" >&2; exit 1; }
  echo "cloned $url into $w"
}

do_rules() {
  local f="$HOME/.claude/CLAUDE.md" line
  line="$(rules_import_line)"
  case "$line" in "@~/"*) ;; *) echo "warning: $(rules_page) is outside \$HOME; Claude Code may not load the import" >&2 ;; esac
  [ -f "$(rules_page)" ] || echo "warning: $(rules_page) does not exist yet (setup.sh scaffold adds it)" >&2
  if rules_imported; then
    echo "$f already imports $line"
    return 0
  fi
  mkdir -p "$(dirname "$f")"
  if [ -s "$f" ]; then printf '\n%s\n' "$line" >> "$f"; else printf '%s\n' "$line" > "$f"; fi
  echo "added $line to $f"
}

do_scaffold() {
  mkdir -p "$w"
  [ -d "$w/.git" ] || git -C "$w" init -q -b main
  local d f created=""
  for d in wiki/projects wiki/hardware wiki/decisions wiki/lessons; do
    mkdir -p "$w/$d"
    [ -n "$(ls -A "$w/$d" 2>/dev/null)" ] || : > "$w/$d/.gitkeep"
  done
  if [ ! -f "$w/SCHEMA.md" ]; then cp "$root/templates/SCHEMA.md" "$w/SCHEMA.md"; created="$created SCHEMA.md"; fi
  if [ ! -f "$w/wiki/agent-rules.md" ]; then sed "s/YYYY-MM-DD/$(date +%F)/g" "$root/templates/agent-rules.md" > "$w/wiki/agent-rules.md"; created="$created wiki/agent-rules.md"; fi
  if [ ! -f "$w/proposed-rules.md" ]; then cp "$root/templates/proposed-rules.md" "$w/proposed-rules.md"; created="$created proposed-rules.md"; fi
  if [ ! -f "$w/index.md" ]; then python3 "$here/build-index.py" "$w" && created="$created index.md"; fi
  touch "$w/.gitattributes" "$w/.gitignore"
  for f in $union_files; do
    union_merged "$f" || { echo "$f merge=union" >> "$w/.gitattributes"; created="$created .gitattributes:$f"; }
  done
  for f in .obsidian/ .trash/ .DS_Store; do
    grep -qxF "$f" "$w/.gitignore" || { echo "$f" >> "$w/.gitignore"; created="$created .gitignore:$f"; }
  done
  echo "scaffolded $w:${created:- nothing new}"
}

case "$cmd" in
  check) do_check; [ "$fails" -eq 0 ] ;;
  remote) do_remote || { echo "no wiki repo found" >&2; exit 3; } ;;
  clone) do_clone "${2:-}" ;;
  scaffold) do_scaffold ;;
  rules) do_rules ;;
  launchd) bash "$here/install-launchd.sh" install "${2:-900}" ;;
  *) echo "usage: setup.sh check | remote | clone [git-url] | scaffold | rules | launchd [seconds]" >&2; exit 2 ;;
esac
