#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
test_sandbox
W="$PS_WIKI_DIR"
days_ago() { python3 -c "import datetime;print(datetime.date.today()-datetime.timedelta(days=$1))"; }
today="$(days_ago 0)"
old="$(days_ago 120)"
oldish="$(days_ago 30)"

page() {
  mkdir -p "$(dirname "$W/$1")"
  printf -- '---\ntype: %s\nsummary: s\ncreated: %s\nupdated: %s\n%s---\n\n# T\n%s\n' "$2" "$today" "$3" "$4" "${5:-}" > "$W/$1"
}

mkdir -p "$W/sources" "$W/inbox"
printf '# Schema\n' > "$W/SCHEMA.md"
printf '# Log\n' > "$W/log.md"

page wiki/projects/ok.md project "$today" $'status: active\nrepo: ~/x\n'
page wiki/concepts/fine.md concept "$today" ""
printf '[a](wiki/projects/ok.md)\n[b](wiki/concepts/fine.md)\n' > "$W/index.md"
printf -- '---\ntype: source\nsummary: s\ncreated: %s\nupdated: %s\nstatus: ingested\n---\nbody\n' "$today" "$today" > "$W/sources/2026-01-01-a.md"
printf -- '---\nkind: fact\ntarget: wiki/projects/ok.md\ncreated: %s\n---\nDraft\n' "$today" > "$W/inbox/2026-01-01-abcd1234-1.md"

out="$(bash "$SCRIPTS/lint.sh")"; rc=$?
assert_eq "clean wiki exits 0" "0" "$rc"
assert_contains "clean wiki reports 0 findings" "0 findings" "$out"
assert_not_contains "clean wiki has no check headings" "## " "$out"
bash "$SCRIPTS/lint.sh" --strict >/dev/null; assert_eq "clean --strict exits 0" "0" "$?"

page wiki/projects/stale.md project "$old" $'status: active\nrepo: ~/y\n'
page wiki/concepts/orphan.md concept "$today" ""
page wiki/concepts/bad-fm.md concept "$today" "" 
sed -i.bak '/^summary:/d' "$W/wiki/concepts/bad-fm.md"; rm -f "$W/wiki/concepts/bad-fm.md.bak"
page wiki/lessons/needs-keys.md lesson "$today" ""
page wiki/concepts/my-note.md concept "$today" ""
page wiki/concepts/my-notes.md concept "$today" ""
printf 'see [x](gone.md)\n' >> "$W/wiki/concepts/fine.md"
SECRET="AKIAABCDEFGHIJKLMNOP"
printf 'key %s\n' "$SECRET" >> "$W/wiki/concepts/fine.md"
printf 'password = hunter2hunter2\n' >> "$W/sources/2026-01-01-a.md"
printf -- '---\nkind: fact\ntarget: wiki/projects/ok.md\ncreated: %s\n---\nDraft\n' "$oldish" > "$W/inbox/2026-01-01-old00000-1.md"
rules="$(for i in $(seq 1 41); do printf -- '- rule %s\n' "$i"; done)"
printf '\n## Agent rules\n\n%s\n' "$rules" >> "$W/wiki/projects/ok.md"
printf '[s](wiki/projects/stale.md)\n[nk](wiki/lessons/needs-keys.md)\n[bf](wiki/concepts/bad-fm.md)\n[m1](wiki/concepts/my-note.md)\n[m2](wiki/concepts/my-notes.md)\n' >> "$W/index.md"

out="$(bash "$SCRIPTS/lint.sh")"; rc=$?
assert_eq "findings without --strict exit 0" "0" "$rc"
assert_contains "broken link" "wiki/concepts/fine.md:" "$out"
assert_contains "broken link target" "gone.md" "$out"
assert_contains "missing from index" "wiki/concepts/orphan.md" "$out"
assert_contains "frontmatter missing summary" "wiki/concepts/bad-fm.md  missing summary" "$out"
assert_contains "frontmatter per-type keys" "wiki/lessons/needs-keys.md  missing project, date, severity" "$out"
assert_contains "stale active project" "wiki/projects/stale.md  updated $old" "$out"
assert_contains "near-duplicate names" "also: wiki/concepts/my-notes.md" "$out"
assert_contains "secret in wiki" "AWS access key" "$out"
assert_contains "secret in sources" "sources/2026-01-01-a.md:" "$out"
assert_contains "old Draft" "inbox/2026-01-01-old00000-1.md" "$out"
assert_not_contains "recent Draft not flagged" "abcd1234" "$out"
assert_contains "Agent rules too long" "wiki/projects/ok.md  41 lines" "$out"
assert_not_contains "secret value not printed (AWS)" "$SECRET" "$out"
assert_not_contains "secret value not printed (password)" "hunter2" "$out"
bash "$SCRIPTS/lint.sh" --strict >/dev/null; assert_eq "--strict with findings exits non-zero" "1" "$?"

finish
