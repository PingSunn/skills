#!/usr/bin/env bash
set -u

. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
capture_guard

input="$(cat 2>/dev/null || true)"
prompt="$(json_field .prompt "$input")"

wiki_ready || { printf '{}'; exit 0; }
[ -n "$prompt" ] || { printf '{}'; exit 0; }

lower="$(printf '%s' "$prompt" | tr '[:upper:]' '[:lower:]')"
ctx=""

if printf '%s' "$lower" | grep -Eq 'https?://' \
  && printf '%s' "$lower" | grep -Eq 'ingest|remember|save (this|it)|add (this|it) to (the )?(wiki|brain)|เก็บ|จำ|บันทึก|อ่านแล้วสรุป'; then
  ctx="[ps-wiki] The prompt gives a link to keep. The ps-wiki:ingest skill files it into the wiki (raw copy in sources/, then wiki pages, index.md and log.md)."
elif printf '%s' "$lower" | grep -Eq 'ingest|เอาเข้า (wiki|brain)|เข้า brain|เข้า wiki'; then
  ctx="[ps-wiki] The prompt asks to add material to the wiki. The ps-wiki:ingest skill covers that."
elif printf '%s' "$lower" | grep -Eq 'remember (this|that)|จำไว้|จำอันนี้|จำด้วย|จดไว้|lesson learned|บทเรียน|ห้ามพลาดอีก|ตัดสินใจ(ว่า|แล้ว)|we decided|decision:'; then
  ctx="[ps-wiki] The prompt states a decision, lesson or fact to remember. The ps-wiki:log skill records it in the wiki (decision, lesson or project update)."
fi

[ -n "$ctx" ] || { printf '{}'; exit 0; }
jq -n --arg ctx "$ctx" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: $ctx}}'
