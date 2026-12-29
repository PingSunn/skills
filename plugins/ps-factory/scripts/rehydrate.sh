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

reset="your memory was just reset ($source). Re-read the ps-factory:run skill and your role file"

if [ -n "$root" ]; then
  workspace=$(basename "$root")
  stories="$HOME/.pingsunn-kit/ps-factory/$workspace/stories"
  [ -d "$stories" ] || exit 0
  open=
  for notes in "$stories"/*.md; do
    [ -f "$notes" ] || continue
    status=$(grep -m1 '^- Status:' "$notes") || continue
    status=${status#- Status:}
    status=${status# }
    case "$status" in closed*) continue ;; esac
    open="$open
- $(basename "$notes" .md): $status ($notes)"
  done
  ctx="ps-factory: this is the root of Workspace '$workspace'. If this session is the ps-factory Orchestrator, $reset, then continue from 'On start'. Otherwise ignore this note.

## Open Stories
${open:-
none}"
else
  branch=$(git -C "$cwd" branch --show-current 2>/dev/null)
  case "$branch" in
    feat/*) story=${branch#feat/}; story=${story%%--*} ;;
    *) exit 0 ;;
  esac
  notes="$HOME/.pingsunn-kit/ps-factory/$(basename "$worktree")/stories/$story.md"
  [ -f "$notes" ] || exit 0
  ctx="ps-factory: this is a workspace of Story '$story', on branch '$branch'. If this session is its ps-factory Story Lead, $reset, then continue from 'Resume' using your Story Notes at $notes. If it is a ps-factory QA, re-read your role file and your brief instead. Otherwise ignore this note."
fi

jq -n --arg c "$ctx" '{hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $c}}'
