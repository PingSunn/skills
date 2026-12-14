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
if [ -n "$first_prompt" ] && jq -r . <<<"$first_prompt" | grep -Eq '^ps-factory role: (Manager|Lead Dev)'; then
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

Find durable things worth keeping and propose each as one Draft. Capture:
- a repeated mistake, or a correction the user had to retype (kind: lesson, or agent-rule when it is a standing instruction)
- a review catch (lesson)
- a decision with its reason (decision)
- a lesson learned (lesson)
- a project update: something shipped, started or changed (project-update)
- a standing instruction for how agents must work on a project (agent-rule; target is that project's page, text is a bullet for its "Agent rules" section)
- a fact the user wants kept (fact)

Rules:
- Use the index to pick a target: a relative path under wiki/ ending in .md (e.g. wiki/projects/foo.md). Read the target page with your tools first and drop anything it already says. If no page fits, pick the most fitting path for a new page.
- text is the proposed wording, ready to paste into the target page. evidence is a short quote from the transcript.
- Never put a secret value (API key, token, password, private key, connection string with credentials) in a Draft. Say where the secret lives instead.
- Skip chit-chat, one-off task details, code that lives in the repo, and anything already in the wiki. Fewer, sharper Drafts beat many. Return an empty list when nothing qualifies.
- The session ran in: $cwd

<index.md>
$index
</index.md>

<transcript>
$(cat "$tmp/trimmed.txt")
</transcript>
PROMPT

schema='{"type":"object","properties":{"drafts":{"type":"array","items":{"type":"object","properties":{"kind":{"type":"string","enum":["decision","lesson","project-update","fact","agent-rule"]},"target":{"type":"string"},"text":{"type":"string"},"evidence":{"type":"string"}},"required":["kind","target","text","evidence"]}}},"required":["drafts"]}'

out="$(cd "$PS_WIKI_DIR" && PS_WIKI_CAPTURE_RUN=1 claude -p \
  --model "$model" \
  --tools "Read,Grep,Glob" \
  --no-session-persistence \
  --disable-slash-commands \
  --strict-mcp-config \
  --output-format json \
  --json-schema "$schema" \
  < "$tmp/prompt.txt" 2>"$tmp/claude.err")" || { log_line "extractor failed: $(head -c 300 "$tmp/claude.err" | tr '\n' ' ')"; exit 0; }

if ! jq -e '.structured_output.drafts | type == "array"' >/dev/null 2>&1 <<<"$out"; then
  log_line "extractor returned no structured drafts"
  exit 0
fi

secret_re='-----BEGIN [A-Z ]*PRIVATE KEY-----|sk-[A-Za-z0-9_-]{16,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|xox[abprs]-[A-Za-z0-9-]{10,}|eyJ[A-Za-z0-9_-]{8,}\.eyJ[A-Za-z0-9_-]{8,}\.|[Bb]earer [A-Za-z0-9._~+/=-]{20,}|[a-z]+://[^/[:space:]:@]+:[^/[:space:]@]{3,}@|([Pp]ass(word|wd)?|[Ss]ecret|[Tt]oken|[Aa]pi[_-]?[Kk]ey|[Cc]lient[_-]?[Ss]ecret)[[:space:]]*[:=][[:space:]]*["'"'"']?[^[:space:]"'"'"']{6,}'

mkdir -p "$PS_WIKI_DIR/inbox"
date_str="$(date +%F)"
sid8="${sid:0:8}"
n=0
written=0
dropped=0
count="$(jq '.structured_output.drafts | length' <<<"$out")"
i=0
while [ "$i" -lt "$count" ]; do
  d="$(jq -c ".structured_output.drafts[$i]" <<<"$out")"
  i=$((i + 1))
  kind="$(jq -r '.kind // ""' <<<"$d")"
  target="$(jq -r '.target // ""' <<<"$d")"
  text="$(jq -r '.text // ""' <<<"$d")"
  evidence="$(jq -r '.evidence // ""' <<<"$d")"
  case "$kind" in decision|lesson|project-update|fact|agent-rule) ;; *) dropped=$((dropped + 1)); continue ;; esac
  case "$target" in
    wiki/*.md) ;;
    *) dropped=$((dropped + 1)); continue ;;
  esac
  case "/$target/" in */../*|*/./*|*//*) dropped=$((dropped + 1)); continue ;; esac
  printf '%s' "$target" | grep -Eq '^[A-Za-z0-9._/ -]+$' || { dropped=$((dropped + 1)); continue; }
  [ -n "$text" ] || { dropped=$((dropped + 1)); continue; }
  if printf '%s\n%s' "$text" "$evidence" | grep -Eq -e "$secret_re"; then
    dropped=$((dropped + 1))
    continue
  fi
  while :; do
    n=$((n + 1))
    file="$PS_WIKI_DIR/inbox/$date_str-$sid8-$n.md"
    [ -e "$file" ] || break
  done
  {
    printf -- '---\nkind: %s\ntarget: %s\nsession: %s\ncreated: %s\n---\n\n%s\n\n> evidence: "%s"\n' \
      "$kind" "$target" "$sid" "$date_str" "$text" "$(printf '%s' "$evidence" | tr '\n' ' ' | sed 's/"/'"'"'/g')"
  } > "$tmp/draft.md"
  if ( set -o noclobber; cat "$tmp/draft.md" > "$file" ) 2>/dev/null; then
    written=$((written + 1))
  else
    dropped=$((dropped + 1))
  fi
done

printf '%s' "$total" > "$cursor_file"
log_line "captured: $written written, $dropped dropped"

if [ "$written" -gt 0 ]; then
  bash "$here/sync.sh" push >/dev/null 2>&1 || true
fi
exit 0
