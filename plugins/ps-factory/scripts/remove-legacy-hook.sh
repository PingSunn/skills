#!/usr/bin/env bash
# TODO: delete this script (and step 3 of skills/init) once no machine has the pre-plugin install left.
# Removes the SessionStart hook that the old `npx skills` install of ps-factory added; the plugin ships its own.
set -euo pipefail

settings="${1:-$HOME/.claude/settings.json}"
legacy_cmd="bash $HOME/.claude/skills/ps-factory/scripts/rehydrate.sh"

[ -f "$settings" ] || { echo "No $settings: nothing to remove."; exit 0; }
if ! jq -e --arg cmd "$legacy_cmd" 'any(.hooks.SessionStart[]?.hooks[]?; .command == $cmd)' "$settings" >/dev/null; then
  echo "No legacy ps-factory hook in $settings: nothing to remove."
  exit 0
fi

cp "$settings" "$settings.bak-ps-factory"
tmp=$(mktemp)
jq --arg cmd "$legacy_cmd" '
  .hooks.SessionStart |= (map(.hooks |= map(select(.command != $cmd))) | map(select(.hooks | length > 0)))
  | if .hooks.SessionStart == [] then del(.hooks.SessionStart) else . end
  | if .hooks == {} then del(.hooks) else . end
' "$settings" > "$tmp"
mv "$tmp" "$settings"

echo "Removed the legacy ps-factory SessionStart hook from $settings (backup: $settings.bak-ps-factory)"
