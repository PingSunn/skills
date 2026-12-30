#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
test_sandbox
W="$PS_WIKI_DIR"
days_ago() { python3 -c "import datetime;print(datetime.date.today()-datetime.timedelta(days=$1))"; }
today="$(days_ago 0)"
old="$(days_ago 120)"

page() {
  mkdir -p "$(dirname "$W/$1")"
  printf -- '---\ntype: %s\nsummary: s\ncreated: %s\nupdated: %s\n%s---\n\n# T\n%s\n' "$2" "$today" "$3" "$4" "${5:-}" > "$W/$1"
}

mkdir -p "$W"
printf '# Schema\n' > "$W/SCHEMA.md"

page wiki/projects/ok.md project "$today" $'status: active\nrepo: ~/x\n'
page wiki/hardware/fine.md hardware "$today" ""
printf '# Proposed rules\n' > "$W/proposed-rules.md"

out="$(bash "$SCRIPTS/lint.sh")"; rc=$?
assert_eq "clean wiki exits 0" "0" "$rc"
assert_contains "clean wiki reports 0 findings" "0 findings" "$out"
assert_not_contains "clean wiki has no check headings" "## " "$out"
bash "$SCRIPTS/lint.sh" --strict >/dev/null; assert_eq "clean --strict exits 0" "0" "$?"

page wiki/hardware/block.md hardware "$today" $'sources:\n  - https://example.com\nverified: 2026-01-01\n'
page wiki/hardware/inline.md hardware "$today" $'sources: [owner]\n'
page wiki/hardware/empty.md hardware "$today" $'sources: []\n'
page wiki/concepts/c.md concept "$today" ""
page wiki/people/p.md person "$today" ""
page wiki/decisions/d.md decision "$today" $'project: none\ndate: 2026-01-01\n'
page wiki/lessons/l.md lesson "$today" $'project: none\ndate: 2026-01-01\nseverity: minor\n'
out="$(bash "$SCRIPTS/lint.sh")"
assert_contains "pages without sources" "warning: 5 knowledge pages without sources
  wiki/concepts/c.md
  wiki/decisions/d.md
  wiki/hardware/empty.md
  wiki/hardware/fine.md
  wiki/people/p.md
" "$out"
assert_not_contains "concept and person are known page types" "unknown page types" "$out"
printf 'see [x](gone.md)\n' > "$W/log.md"
assert_eq "links in the frozen log.md are not checked" "0" "$(bash "$SCRIPTS/check-links.sh" "$W" >/dev/null; echo $?)"
rm "$W/log.md"
rm -r "$W/wiki/concepts" "$W/wiki/people"
bash "$SCRIPTS/lint.sh" --strict >/dev/null; assert_eq "missing sources do not fail --strict" "0" "$?"

page wiki/projects/stale.md project "$old" $'status: active\nrepo: ~/y\n'
page wiki/hardware/orphan.md howto "$today" ""
page wiki/projects/long.md project "$today" $'status: active\n' "$(seq 1 142)"
page wiki/projects/cap.md project "$today" $'status: active\n' "$(seq 1 141)"
page wiki/hardware/bad-fm.md hardware "$today" "" 
sed -i.bak '/^summary:/d' "$W/wiki/hardware/bad-fm.md"; rm -f "$W/wiki/hardware/bad-fm.md.bak"
page wiki/lessons/needs-keys.md lesson "$today" ""
page wiki/hardware/my-note.md hardware "$today" ""
page wiki/hardware/my-notes.md hardware "$today" ""
printf 'see [x](gone.md)\n' >> "$W/wiki/hardware/fine.md"
SECRET="AKIAABCDEFGHIJKLMNOP"
printf 'key %s\n' "$SECRET" >> "$W/wiki/hardware/fine.md"
printf 'password = hunter2hunter2\n' >> "$W/proposed-rules.md"
GHT="ghp_$(printf 'a%.0s' $(seq 1 24))"
SKK="sk-$(printf 'b%.0s' $(seq 1 24))"
PEM="-----BEGIN RSA PRIVATE KEY-----"
printf 'password: correcthorsebatterystaple\nauth_token: abcdefghijklmnopqrstuvwxyz\n%s\n%s\n%s\n' "$GHT" "$SKK" "$PEM" > "$W/wiki/hardware/secrets.md"
cat > "$W/wiki/hardware/pointers.md" <<'PTR'
secret: <your-secret-here>
password: ${DB_PASSWORD}
api_key: $API_KEY
token stored in the vault
password: stored in vault
PTR
rules="$(for i in $(seq 1 41); do printf -- '- rule %s\n' "$i"; done)"
printf '\n## Agent rules\n\n%s\n' "$rules" >> "$W/wiki/projects/ok.md"

page wiki/projects/fenced.md project "$today" $'status: active\n'
{ printf '\n## Agent rules\n\n- a\n```\n## not heading\n'; for i in $(seq 1 45); do printf 'line %s\n' "$i"; done; printf '```\n- b\n\n## Other\n'; } >> "$W/wiki/projects/fenced.md"
page wiki/hardware/prose.md hardware "$today" ""
printf 'password: required\nsecret = optional\n' >> "$W/wiki/hardware/prose.md"
page wiki/projects/a/web.md project "$today" $'status: active\n'
page wiki/projects/b/web.md project "$today" $'status: active\n'

out="$(bash "$SCRIPTS/lint.sh")"; rc=$?
assert_eq "findings without --strict exit 0" "0" "$rc"
assert_contains "broken link" "wiki/hardware/fine.md:" "$out"
assert_contains "broken link target" "gone.md" "$out"
assert_contains "retired page type" "wiki/hardware/orphan.md  howto" "$out"
assert_contains "project page over the cap" "wiki/projects/long.md  151 lines" "$out"
assert_not_contains "project page at the cap" "wiki/projects/cap.md" "$out"
assert_contains "frontmatter missing summary" "wiki/hardware/bad-fm.md  missing summary" "$out"
assert_contains "frontmatter per-type keys" "wiki/lessons/needs-keys.md  missing project, date, severity" "$out"
assert_contains "stale active project" "wiki/projects/stale.md  updated $old" "$out"
assert_contains "near-duplicate names" "also: wiki/hardware/my-notes.md" "$out"
assert_contains "secret in wiki" "AWS access key" "$out"
assert_contains "secret in proposed rules" "proposed-rules.md:" "$out"
assert_contains "Agent rules too long" "wiki/projects/ok.md  41 lines" "$out"
assert_contains "password without digit" "wiki/hardware/secrets.md:1  credential assignment" "$out"
assert_contains "auth_token without digit" "wiki/hardware/secrets.md:2  credential assignment" "$out"
assert_contains "GitHub token" "wiki/hardware/secrets.md:3  GitHub token" "$out"
assert_contains "sk- key" "wiki/hardware/secrets.md:4  API key (sk-)" "$out"
assert_contains "private key header" "wiki/hardware/secrets.md:5  private key block" "$out"
assert_not_contains "placeholders and pointers not flagged" "pointers.md:" "$out"
assert_not_contains "secret value not printed (words)" "correcthorse" "$out"
assert_not_contains "secret value not printed (ghp)" "$GHT" "$out"
assert_not_contains "secret value not printed (sk)" "$SKK" "$out"
assert_not_contains "secret value not printed (AWS)" "$SECRET" "$out"
assert_not_contains "secret value not printed (password)" "hunter2" "$out"
assert_contains "Agent rules fence-aware" "wiki/projects/fenced.md  50 lines" "$out"
assert_not_contains "prose password not a secret" "prose.md:" "$out"
assert_not_contains "project without repo is fine" "missing status, repo" "$out"
assert_not_contains "same project in two groups not duplicate" "projects/a/web.md  also" "$out"
PS_WIKI_DIR="$SANDBOX/none" bash "$SCRIPTS/lint.sh" >/dev/null 2>&1; assert_eq "missing wiki dir exits 2" "2" "$?"
bash "$SCRIPTS/lint.sh" --strict >/dev/null; assert_eq "--strict with findings exits non-zero" "1" "$?"

finish
