#!/usr/bin/env bash
set -u

input=$(cat)
source=$(jq -r '.source // ""' <<<"$input")
cwd=$(jq -r '.cwd // ""' <<<"$input")

case "$source" in
  compact|clear|resume) ;;
  *) exit 0 ;;
esac

[ -n "$cwd" ] || cwd=$PWD
kit=.pingsunn-kit/ps-factory

lists_repo() {
  grep -qF -- "\`$2\`" "$1/$kit/workspace.md" 2>/dev/null
}

root=
worktree=
if [ -f "$cwd/$kit/workspace.md" ]; then
  root=$cwd
else
  common=$(git -C "$cwd" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || exit 0
  gitdir=$(git -C "$cwd" rev-parse --path-format=absolute --git-dir 2>/dev/null) || exit 0
  main=$(dirname "$common")
  [ -f "$main/$kit/policy.md" ] || exit 0
  parent=$(dirname "$main")
  if lists_repo "$parent" "$(basename "$main")"; then
    ws=$parent
  else
    ws=$main
  fi
  if [ "$common" = "$gitdir" ]; then
    [ "$ws" = "$main" ] || exit 0
    root=$ws
  else
    worktree=$ws
  fi
fi

if [ -n "$root" ]; then
  workspace=$(basename "$root")
  state="$HOME/.pingsunn-kit/ps-factory/$workspace"
  [ -f "$state/ledger.md" ] || exit 0
  ctx="ps-factory: this is the root of Workspace '$workspace'. If this session is a ps-factory role, your memory was just reset ($source). Re-read the ps-factory:run skill and your role file. The Orchestrator continues from 'On start' using the state below. A Manager (its brief names its Story) continues from 'Resume' using its Story Notes at $state/stories/<story>.md. Otherwise ignore this note.

## Story Ledger ($state/ledger.md)
$(cat "$state/ledger.md")"
  if [ -f "$state/decisions.md" ]; then
    ctx="$ctx

## Last 20 decisions ($state/decisions.md)
$(grep -E '^- ' "$state/decisions.md" | tail -n 20)"
  fi
else
  state="$HOME/.pingsunn-kit/ps-factory/$(basename "$worktree")"
  branch=$(git -C "$cwd" branch --show-current 2>/dev/null)
  case "$branch" in
    feat/*--*) story=${branch#feat/}; slice=${story#*--}; story=${story%%--*} ;;
    *) exit 0 ;;
  esac
  notes="$state/stories/$story.md"
  [ -f "$notes" ] || exit 0
  line=$(grep -F -- "$branch" "$notes")
  [ -n "$line" ] || exit 0
  ctx="ps-factory: this is the worktree of Slice '$slice' of Story '$story'. If this session is its ps-factory Lead Dev, your memory was just reset ($source). Re-read the ps-factory:run skill and your Lead Dev role file. Your Slice as the Manager's Story Notes record it is below; run \`git log\` and \`git diff origin/feat/$story\` to see what you have already built, then continue. Otherwise ignore this note.

## Slice line ($notes)
$line"
fi

jq -n --arg c "$ctx" '{hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $c}}'
