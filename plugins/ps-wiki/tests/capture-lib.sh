#!/usr/bin/env bash
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
test_sandbox
make_fixture

SID="abcd1234-0000-4000-8000-000000000001"
QUEUE="$PS_WIKI_STATE/notion-queue"
BIN="$SANDBOX/bin"
mkdir -p "$BIN"
cat > "$BIN/claude" <<'FAKE'
#!/usr/bin/env bash
case "$*" in *notion-create-pages*) exec fake-notion "$@" ;; esac
printf '%s\nenv=%s\n' "$*" "${PS_WIKI_CAPTURE_RUN:-}" >> "$FAKE_CLAUDE_LOG"
cat > "$FAKE_CLAUDE_LOG.stdin"
[ "${FAKE_CLAUDE_EXIT:-0}" -eq 0 ] || exit "$FAKE_CLAUDE_EXIT"
cat "$FAKE_CLAUDE_OUT"
FAKE
cat > "$BIN/fake-notion" <<'FAKE'
#!/usr/bin/env bash
printf '%s\nenv=%s\n' "$*" "${PS_WIKI_CAPTURE_RUN:-}" >> "$NOTION_LOG"
cat > "$NOTION_LOG.stdin"
mode="${FAKE_NOTION:-}"
[ "$mode" = down ] && { echo "no connector" >&2; exit 1; }
[ "$mode" = hang ] && exec sleep 30
url=https://notion.invalid/p/00000000000000000000000000000001
entries="$(sed -n '/^<entries>$/,/^<\/entries>$/p' "$NOTION_LOG.stdin" | sed '1d;$d')"
[ "$mode" = partial ] && entries="$(jq -c '[.[] | select(.source | endswith("/1"))]' <<<"$entries")"
case "$mode" in
  exists|lie|unrelated)
    parent=collection://knowledge; [ "$mode" = unrelated ] && parent=collection://projects
    [ "$mode" != lie ] && { jq -nc '{type:"assistant",message:{content:[{type:"tool_use",id:"s1",name:"mcp__claude_ai_Notion__notion-fetch",input:{id:"00000000-0000-0000-0000-000000000001"}}]}}'
      jq -nc --arg p "$parent" '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"s1",content:({text:("<parent-data-source url=\"" + $p + "\" name=\"x\"/>")}|tostring)}]}}'; }
    jq -nc --arg u "$url" --argjson e "$entries" '{type:"result",structured_output:{existing:[$e[]|{source,url:$u}]}}'
    exit 0 ;;
esac
error=false parent=knowledge status=Unverified
[ "$mode" = wrong-parent ] && parent=projects
[ "$mode" = wrong-status ] && status=Current
if [ "$mode" = refused ]; then error=true; else jq -r '.[].source' <<<"$entries" >> "$NOTION_DB"; fi
jq -nc --argjson e "$entries" --arg parent "$parent" --arg status "$status" '{type:"assistant",message:{content:[{type:"tool_use",id:"c1",name:"mcp__claude_ai_Notion__notion-create-pages",input:{parent:{data_source_id:$parent},pages:[$e[]|{properties:{Name:.title,Source:.source,Status:$status,"Related to":["x"]}}]}}]}}'
jq -nc --argjson e "$entries" --argjson err "$error" --arg u "$url" '{type:"user",message:{content:[{type:"tool_result",tool_use_id:"c1",is_error:$err,content:[{type:"text",text:({pages:[$e[]|{url:$u}]}|tostring)}]}]}}'
[ "$mode" = dies-after-create ] && { printf '{"type":"assis'; exit 1; }
jq -nc '{type:"result",structured_output:{existing:[]}}'
FAKE
chmod +x "$BIN/claude" "$BIN/fake-notion"
export PATH="$BIN:$PATH"
export FAKE_CLAUDE_LOG="$SANDBOX/claude.log" FAKE_CLAUDE_OUT="$SANDBOX/claude.out"
export NOTION_LOG="$SANDBOX/notion.log" NOTION_DB="$SANDBOX/notion.db"

user_line() { jq -nc --arg t "$1" '{type:"user",message:{role:"user",content:$t}}'; }
asst_line() { jq -nc --arg t "$1" '{type:"assistant",message:{role:"assistant",content:[{type:"text",text:$t}]}}'; }

TR="$SANDBOX/t.jsonl"
fresh_transcript() {
  : > "$TR"
  local i
  for i in 1 2 3; do
    user_line "prompt $i about pnpm" >> "$TR"
    asst_line "answer $i" >> "$TR"
  done
}

item() {
  jq -nc --arg k "$1" --arg s "$2" --arg x "$3" --arg e "${4:-quote}" '{kind:$k,scope:$s,title:"T",summary:"S",text:$x,evidence:$e}'
}
items() { printf '%s\n' "$@" | jq -sc '{type:"result",structured_output:{items:.}}' > "$FAKE_CLAUDE_OUT"; }

install_job() {
  mkdir -p "$PS_WIKI_STATE/bin" "$PS_WIKI_STATE/queue"
  cp "$SCRIPTS"/* "$PS_WIKI_STATE/bin/"
}
capture() { bash "$SCRIPTS/capture-run.sh" "${1:-$SID}" "${2:-$TR}" "${3:-$FIXTURE_CWD}"; }
reset() {
  find "$PS_WIKI_STATE" -mindepth 1 -maxdepth 1 ! -name config.json -exec rm -rf {} +
  rm -rf "$FAKE_CLAUDE_LOG" "$FAKE_CLAUDE_LOG.stdin" "$NOTION_LOG" "$NOTION_LOG.stdin" "$NOTION_DB"
  unset FAKE_CLAUDE_EXIT FAKE_NOTION
  install_job
  fresh_transcript
  items "$(item lesson project "Use pnpm, not npm.")"
}
list() { ls "$1" 2>/dev/null | tr '\n' ' '; }
waiting() { list "$QUEUE"; }
entry() { jq -c . "$QUEUE/$SID-$1.json"; }
pages() { [ ! -f "$NOTION_DB" ] || LC_ALL=C sort "$NOTION_DB" | tr '\n' ' '; }
cursor() { cat "$PS_WIKI_STATE/capture-$SID.cursor" 2>/dev/null || printf none; }
calls() { [ -f "$FAKE_CLAUDE_LOG" ] && grep -c -- '--model' "$FAKE_CLAUDE_LOG" || printf 0; }
hook_json() { jq -nc --arg s "$SID" --arg t "$TR" --arg c "${1:-$FIXTURE_CWD}" --arg src "${2:-resume}" '{session_id:$s,transcript_path:$t,cwd:$c,source:$src}'; }
