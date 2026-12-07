#!/usr/bin/env bash
# Migrate a one-Repo Workspace's state from the pre-0.3.0 format (ADR 0014).
# Usage: migrate-state.sh <state dir> <repo name> <Target Branch> [--check]
set -euo pipefail

state=${1:?state dir}; repo=${2:?repo name}; target=${3:?Target Branch}; check=${4:-}
ledger="$state/ledger.md"
[ -f "$ledger" ] || { echo "no ledger at $ledger"; exit 0; }

if ! grep -q '^| Story | Manager address | Story Branch |' "$ledger"; then
  echo "already migrated: $ledger"
  exit 0
fi

stories=$(awk -F'|' 'NR>2 && NF>5 {gsub(/ /,"",$2); if ($2!="") print $2}' "$ledger")
echo "ledger: $ledger (open Stories: ${stories:-none})"
[ "$check" = "--check" ] && exit 0

cp "$ledger" "$ledger.bak-0.3.0"
awk -F'|' -v OFS='|' -v repo="$repo" '
  NR==1 { sub(/\| Story Branch \|/, "| Repos |"); print; next }
  NR==2 { print; next }
  NF>5  { $4 = " " repo " "; print; next }
  { print }' "$ledger.bak-0.3.0" > "$ledger"

for s in $stories; do
  notes="$state/stories/$s.md"
  [ -f "$notes" ] || continue
  grep -q "^- Repo $repo:" "$notes" && continue
  cp "$notes" "$notes.bak-0.3.0"
  printf '\n## Repos\n\n- Repo %s: Target %s, Story Branch feat/%s, Story PR as recorded above\n' "$repo" "$target" "$s" >> "$notes"
  echo "notes: $notes"
done
echo "migrated (backups end in .bak-0.3.0)"
