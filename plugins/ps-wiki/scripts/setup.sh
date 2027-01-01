#!/usr/bin/env bash
# Usage: setup.sh check | job [seconds] | job-uninstall
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"

label="com.pingsunn-kit.ps-wiki.sync"
fails=0

report() {
  printf '%s\t%s\t%s\n' "$1" "$2" "${3:-}"
  [ "$1" = fail ] && fails=$((fails + 1))
  return 0
}

job_scheduled() {
  if [ "$(uname -s)" = Darwin ]; then
    launchctl print "gui/$(id -u)/$label" >/dev/null 2>&1 || launchctl print "system/$label.$(id -un)" >/dev/null 2>&1
  else
    crontab -l 2>/dev/null | grep -qF "$PS_WIKI_STATE/bin/background.sh"
  fi
}

do_check() {
  if ! configured; then
    report fail config "$CONFIG needs: $CONFIG_KEYS"
    return
  fi
  report ok config "$CONFIG"

  if [ ! -f "$(rules_page)" ]; then report fail rules "$(rules_page) does not exist"
  elif rules_imported; then report ok rules \~/.claude/CLAUDE.md" imports $(rules_import_line)"
  else report fail rules \~/.claude/CLAUDE.md" does not import $(rules_import_line)"; fi

  local f stale=""
  for f in $JOB_FILES; do cmp -s "$here/$f" "$PS_WIKI_STATE/bin/$f" || stale=1; done
  if ! job_scheduled; then report fail job "background job not installed (setup.sh job)"
  elif [ -n "$stale" ]; then report fail job "the job is from another plugin version (setup.sh job)"
  else report ok job "installed"; fi

  if [ -s "$PS_WIKI_STATE/notion-error" ]; then report warn notion "$(cat "$PS_WIKI_STATE/notion-error")"
  else report ok notion "$(find "$PS_WIKI_STATE/notion-queue" -name '*.json' 2>/dev/null | wc -l | tr -d ' ') entries waiting"; fi

  if [ -n "$(ls "$PS_WIKI_STATE/failed" 2>/dev/null)" ]; then
    report warn failed "Captures that failed for a week are in $PS_WIKI_STATE/failed; move them to queue/ to try again"
  fi

  if jq -nc '{cwd:"/",source:"clear"}' | bash "$here/session-start.sh" 2>/dev/null | jq -e '.hookSpecificOutput.additionalContext | contains("[ps-wiki]")' >/dev/null 2>&1; then
    report ok hook "SessionStart hook produces context"
  else
    report fail hook "SessionStart hook output was not valid"
  fi
}

case "${1:-check}" in
  check) do_check; [ "$fails" -eq 0 ] ;;
  job) bash "$here/install-job.sh" install "${2:-900}" ;;
  job-uninstall) bash "$here/install-job.sh" uninstall ;;
  *) echo "usage: setup.sh check | job [seconds] | job-uninstall" >&2; exit 2 ;;
esac
