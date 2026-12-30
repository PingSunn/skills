#!/usr/bin/env bash
# Usage: capture-run.sh <session_id> <transcript_path> <cwd>
set -u

[ -d "${HOME:-}" ] && [ -d "${PS_WIKI_DIR:-$HOME/ps-wiki}" ] || exit 0

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"
capture_guard

sid="${1:-}"
transcript="${2:-}"
cwd="${3:-$PWD}"

model="${PS_WIKI_CAPTURE_MODEL:-sonnet}"
min_prompts="${PS_WIKI_CAPTURE_MIN_PROMPTS:-3}"
max_chars="${PS_WIKI_CAPTURE_MAX_CHARS:-120000}"
log="$PS_WIKI_STATE/capture.log"

log_line() {
  printf '%s %s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "${sid:0:8}" "$1" >> "$log"
  if [ "$(wc -l < "$log")" -gt 400 ]; then
    tail -n 200 "$log" > "$log.tmp" && mv "$log.tmp" "$log"
  fi
}

case "$sid" in ''|*[!A-Za-z0-9_-]*) exit 0 ;; esac
[ -f "$transcript" ] || exit 0
wiki_ready || exit 0
case "$cwd" in
  "$HOME/.orca/bots"|"$HOME/.orca/bots/"*) exit 0 ;;
esac
in_wiki "$cwd" && exit 0

key="$(session_key "$sid")"
cursor_file="$PS_WIKI_STATE/capture-$key.cursor"
lock="$PS_WIKI_STATE/capture-$key.lock"

if ! mkdir "$lock" 2>/dev/null; then
  [ -n "$(find "$lock" -maxdepth 0 -mmin +30 2>/dev/null)" ] || exit 0
  rm -rf "$lock"
  mkdir "$lock" 2>/dev/null || exit 0
fi
tmp="$(mktemp -d "${TMPDIR:-/tmp}/ps-wiki-capture.XXXXXX")"
trap 'rm -rf "$tmp"; rmdir "$lock" 2>/dev/null || true' EXIT

typed_prompts='
  def text: if (.message.content|type) == "string" then .message.content
            else [.message.content[]? | select(.type == "text") | .text] | join("\n") end;
  select(.type == "user" and (.isMeta != true) and (.isCompactSummary != true) and (.isSidechain != true))
  | text
  | select(length > 0)
  | select(test("^\\s*(<command-|<local-command|<system-reminder|<task-notification|<bash-|Caveat:|Stop hook feedback:|\\[Request interrupted)") | not)'

first_prompt="$(jq -r "$typed_prompts"' | @json' "$transcript" 2>/dev/null | head -n 1)"
if [ -n "$first_prompt" ] && jq -r . <<<"$first_prompt" | grep -Eq '^ps-factory role: (Story Lead|QA|Manager|Lead Dev)'; then
  exit 0
fi

total="$(wc -l < "$transcript" | tr -d ' ')"
from=0
[ -f "$cursor_file" ] && from="$(tr -dc '0-9' < "$cursor_file")"
[ -n "$from" ] || from=0
[ "$from" -le "$total" ] || from=0
[ "$from" -lt "$total" ] || exit 0

tail -n +"$((from + 1))" "$transcript" | head -n "$((total - from))" > "$tmp/unread.jsonl"

prompts="$(jq -r "$typed_prompts"' | "x"' "$tmp/unread.jsonl" 2>/dev/null | wc -l | tr -d ' ')"
[ "$prompts" -ge "$min_prompts" ] || exit 0

jq -r '
  def text: if (.message.content|type) == "string" then .message.content
            else [.message.content[]? | select(.type == "text") | .text] | join("\n") end;
  select((.type == "user" or .type == "assistant") and (.isMeta != true) and (.isCompactSummary != true) and (.isSidechain != true))
  | (text) as $t
  | select(($t | length) > 0)
  | select($t | test("^\\s*(<command-|<local-command|<system-reminder|<task-notification|<bash-|Caveat:|Stop hook feedback:|\\[Request interrupted)") | not)
  | (if .type == "user" then "USER: " else "ASSISTANT: " end) + ($t | .[0:4000])
' "$tmp/unread.jsonl" > "$tmp/trimmed.txt" 2>/dev/null
if [ "$(wc -c < "$tmp/trimmed.txt")" -gt "$max_chars" ]; then
  tail -c "$max_chars" "$tmp/trimmed.txt" > "$tmp/trimmed.cut" && mv "$tmp/trimmed.cut" "$tmp/trimmed.txt"
fi

index="$(head -c 30000 "$PS_WIKI_DIR/index.md" 2>/dev/null || true)"

cat > "$tmp/prompt.txt" <<PROMPT
You are the Capture step of the user's wiki (second brain). Below is the unread part of one Claude Code session transcript (user and assistant text only), and the wiki's index.md. Your working directory is the wiki; you may only read it.

Find durable things worth keeping and return each as one item. The script writes items straight into the wiki with no review, so return only what the transcript clearly supports. Kinds:
- lesson: a mistake, a correction the user had to repeat, or a review catch, with what to do next time
- decision: a choice the user made or approved, with its reason
- fact: something durable the user wants kept (a setup detail, a constraint, where something lives)
- rule: a standing instruction for how agents must work, everywhere or on one project. It waits for the user's approval.

Never return project updates: no progress, status, PR or merge state, releases or "what was done". Git has those.

Rules:
- target is a path under wiki/ ending in .md. Use the index to find a page that fits, and read it with your tools. Drop anything it already says.
- Exception: when an existing lesson page covers a mistake that happened again in this session, return a lesson with that page as target and one line on what happened again.
- When no page fits, a lesson may name a new page wiki/lessons/<kebab-case>.md and a decision a new page wiki/decisions/<kebab-case>.md. A fact needs an existing page.
- A rule targets wiki/agent-rules.md (every project), wiki/preferences.md (a default to confirm) or the project's page.
- title is a short page title. summary is one sentence for the index. severity is for lessons.
- text is the wording to store: one or two sentences for an existing page, a short Markdown body without a title for a new page (for a lesson: what went wrong, the rule next time, why). No links; write page names in backticks.
- evidence is a short quote from the transcript.
- Never return a secret value (API key, token, password, private key, connection string with credentials). Say where the secret lives instead.
- Skip chit-chat, one-off task details and code that lives in the repo. Fewer, sharper items beat many. Return an empty list when nothing qualifies.
- The session ran in: $cwd

<index.md>
$index
</index.md>

<transcript>
$(cat "$tmp/trimmed.txt")
</transcript>
PROMPT

schema='{"type":"object","properties":{"items":{"type":"array","items":{"type":"object","properties":{"kind":{"type":"string","enum":["lesson","decision","fact","rule"]},"target":{"type":"string"},"title":{"type":"string"},"summary":{"type":"string"},"severity":{"type":"string","enum":["minor","moderate","major"]},"text":{"type":"string"},"evidence":{"type":"string"}},"required":["kind","target","title","summary","text","evidence"]}}},"required":["items"]}'

out="$(cd "$PS_WIKI_DIR" && PS_WIKI_CAPTURE_RUN=1 claude -p \
  --model "$model" \
  --tools "Read,Grep,Glob" \
  --no-session-persistence \
  --disable-slash-commands \
  --strict-mcp-config \
  --output-format json \
  --json-schema "$schema" \
  < "$tmp/prompt.txt" 2>"$tmp/claude.err")" || { log_line "extractor failed: $(head -c 300 "$tmp/claude.err" | tr '\n' ' ')"; exit 0; }

if ! jq -e '.structured_output.items | type == "array"' >/dev/null 2>&1 <<<"$out"; then
  log_line "extractor returned no structured items"
  exit 0
fi

secret_re='-----BEGIN [A-Z ]*PRIVATE KEY-----|sk-[A-Za-z0-9_-]{16,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|xox[abprs]-[A-Za-z0-9-]{10,}|eyJ[A-Za-z0-9_-]{8,}\.eyJ[A-Za-z0-9_-]{8,}\.|[Bb]earer [A-Za-z0-9._~+/=-]{20,}|[a-z]+://[^/[:space:]:@]+:[^/[:space:]@]{3,}@|([Pp]ass(word|wd)?|[Ss]ecret|[Tt]oken|[Aa]pi[_-]?[Kk]ey|[Cc]lient[_-]?[Ss]ecret)[[:space:]]*[:=][[:space:]]*["'"'"']?[^[:space:]"'"'"']{6,}'

today="$(date +%F)"
sid8="${sid:0:8}"
proposed="$PS_WIKI_DIR/proposed-rules.md"

one_line() {
  printf '%s' "$1" | tr '\n' ' ' | sed -E 's/[[:space:]]+/ /g; s/^ *(- )?//; s/ $//'
}

valid_target() {
  case "$1" in wiki/*.md) ;; *) return 1 ;; esac
  case "/$1/" in */../*|*/./*|*//*) return 1 ;; esac
  printf '%s' "$1" | grep -Eq '^[A-Za-z0-9._/ -]+$'
}

propose_rule() {
  local target="$1" text evidence
  text="$(one_line "$2")"
  evidence="$(one_line "$3")"
  [ -f "$proposed" ] || cp "$here/../templates/proposed-rules.md" "$proposed" || return 1
  grep -qF -- "$text" "$proposed" && return 1
  printf -- '- %s (session %s) for %s: %s Evidence: "%s"\n' \
    "$today" "$sid8" "$target" "$text" "$evidence" >> "$proposed"
}

append_note() {
  local file="$1" text
  text="$(one_line "$2")"
  grep -qF -- "$text" "$file" && return 1
  NOTE="- $today (session $sid8): $text" TODAY="$today" awk '
    NR == 1 && /^---[[:space:]]*$/ { fm = 1; print; next }
    fm && /^---[[:space:]]*$/ { fm = 0 }
    fm && /^updated:/ { print "updated: " ENVIRON["TODAY"]; next }
    skip && /^[[:space:]]*$/ { skip = 0; next }
    { skip = 0; print }
    !done && /^## Captured[[:space:]]*$/ { print ""; print ENVIRON["NOTE"]; done = 1; skip = 1 }
    END { if (!done) { print ""; print "## Captured"; print ""; print ENVIRON["NOTE"] } }
  ' "$file" > "$tmp/page.md" && cat "$tmp/page.md" > "$file"
}

create_page() {
  local file="$1" kind="$2" title="$3" summary="$4" severity="$5" text="$6" project=none page
  if page="$(project_page_for "$cwd")"; then
    project="[$(basename "$page" .md)](../${page#"$PS_WIKI_DIR"/wiki/})"
  fi
  mkdir -p "$(dirname "$file")"
  {
    printf -- '---\ntype: %s\nsummary: %s\nproject: "%s"\ndate: %s\n' \
      "$kind" "$(one_line "$summary" | jq -Rs .)" "$project" "$today"
    [ "$kind" = lesson ] && printf 'severity: %s\n' "${severity:-minor}"
    [ "$kind" = decision ] && printf 'sources: ["session %s"]\nverified: %s\n' "$sid8" "$today"
    printf 'sessions: [%s]\ncreated: %s\nupdated: %s\ntags: []\n---\n\n# %s\n\n%s\n' \
      "$sid8" "$today" "$today" "$(one_line "$title")" "$text"
  } > "$file"
}

store_item() {
  local d="$1" kind target title summary severity text evidence file
  kind="$(jq -r '.kind // ""' <<<"$d")"
  target="$(jq -r '.target // ""' <<<"$d")"
  title="$(jq -r '.title // ""' <<<"$d")"
  summary="$(jq -r '.summary // ""' <<<"$d")"
  severity="$(jq -r '.severity // ""' <<<"$d")"
  text="$(jq -r '.text // ""' <<<"$d")"
  evidence="$(jq -r '.evidence // ""' <<<"$d")"

  case "$kind" in lesson|decision|fact|rule) ;; *) return 1 ;; esac
  valid_target "$target" && [ -n "$text" ] || return 1
  printf '%s\n%s\n%s\n%s' "$title" "$summary" "$text" "$evidence" | grep -Eq -e "$secret_re" && return 1

  if [ "$kind" = rule ]; then
    propose_rule "$target" "$text" "$evidence" || return 1
    stored="$stored, rule candidate"
    return 0
  fi

  file="$PS_WIKI_DIR/$target"
  [ "$file" -ef "$(rules_page)" ] && return 1
  [ "$file" -ef "$PS_WIKI_DIR/wiki/preferences.md" ] && return 1
  if [ -f "$file" ]; then
    append_note "$file" "$text" || return 1
  else
    printf '%s %s' "$kind" "$target" \
      | grep -Eq '^(lesson wiki/lessons|decision wiki/decisions)/[a-z0-9][a-z0-9-]*\.md$' || return 1
    [ -n "$title" ] && [ -n "$summary" ] || return 1
    create_page "$file" "$kind" "$title" "$summary" "$severity" "$text" || return 1
  fi
  stored="$stored, $kind $(basename "$target" .md)"
}

bash "$here/sync.sh" pull >/dev/null 2>&1 || true
lock_acquire 240 || { log_line "wiki is locked; nothing written"; exit 0; }
trap 'lock_release; rm -rf "$tmp"; rmdir "$lock" 2>/dev/null || true' EXIT

stored=""
written=0
dropped=0
while IFS= read -r item; do
  if store_item "$item"; then written=$((written + 1)); else dropped=$((dropped + 1)); fi
done < <(jq -c '.structured_output.items[]' <<<"$out")

printf '%s' "$total" > "$cursor_file"
log_line "captured: $written written, $dropped dropped"

lock_release
trap 'rm -rf "$tmp"; rmdir "$lock" 2>/dev/null || true' EXIT

if [ "$written" -gt 0 ]; then
  bash "$here/sync.sh" push "capture $sid8: ${stored#, }" >/dev/null 2>&1 || true
fi
exit 0
