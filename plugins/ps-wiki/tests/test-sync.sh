#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
test_sandbox
make_fixture
printf 'index.md merge=union\nproposed-rules.md merge=union\n' > "$PS_WIKI_DIR/.gitattributes"
git -C "$PS_WIKI_DIR" add -A
git -C "$PS_WIKI_DIR" commit -q -m attributes
add_remote

page() {
  mkdir -p "$(dirname "$1")"
  printf -- '---\ntype: %s\nsummary: %s\n%s---\n\n# T\n' "$2" "$3" "${4:-}" > "$1"
}
subject() { git -C "$PS_WIKI_DIR" log -1 --format=%s; }
remote_head() { git -C "$SANDBOX/remote.git" rev-parse HEAD; }
local_head() { git -C "$PS_WIKI_DIR" rev-parse HEAD; }

page "$PS_WIKI_DIR/wiki/lessons/b.md" lesson '"Quoted: \"yes\""'
page "$PS_WIKI_DIR/wiki/lessons/a.md" lesson "Plain" $'status: superseded\n'
page "$PS_WIKI_DIR/wiki/projects/group/ทดสอบ x.md" project "Nested"
page "$PS_WIKI_DIR/wiki/lessons/a-b.md" lesson "See [the other](b.md) page"
page "$PS_WIKI_DIR/wiki/people/p.md" person "Leftover folder"
printf '# Prefs\n' > "$PS_WIKI_DIR/wiki/preferences.md"
bash "$SCRIPTS/sync.sh" push
index="$(cat "$PS_WIKI_DIR/index.md")"
assert_eq "push commits and pushes" "$(local_head)" "$(remote_head)"
assert_contains "default message names the changed pages" "wiki sync: lessons/a-b, lessons/a, lessons/b, people/p, preferences and 1 more (" "$(subject)"
assert_contains "lessons sorted, with status" "## Lessons

- [a](wiki/lessons/a.md) — Plain (superseded)
- [a-b](wiki/lessons/a-b.md) — See the other page
- [b](wiki/lessons/b.md) — Quoted: \"yes\"" "$index"
assert_contains "page without frontmatter is listed" "[preferences](wiki/preferences.md) — (no summary)" "$index"
assert_contains "folders outside the schema are still listed" "## People" "$index"
assert_eq "index links resolve" "0" "$(bash "$SCRIPTS/check-links.sh" "$PS_WIKI_DIR" >/dev/null; echo $?)"

head="$(local_head)"
bash "$SCRIPTS/sync.sh" push
assert_eq "nothing changed: no commit" "$head" "$(local_head)"

printf 'hand edit\n' >> "$PS_WIKI_DIR/index.md"
bash "$SCRIPTS/sync.sh" push
assert_eq "hand edits to index.md are replaced" "$index" "$(cat "$PS_WIKI_DIR/index.md")"

printf 'x\n' >> "$PS_WIKI_DIR/wiki/lessons/a.md"
bash "$SCRIPTS/sync.sh" push 'lesson a: why it
broke'
assert_contains "summary becomes the message, on one line" "wiki sync: lesson a: why it broke (" "$(subject)"

git clone -q "$SANDBOX/remote.git" "$SANDBOX/other"
git -C "$SANDBOX/other" config user.name other
git -C "$SANDBOX/other" config user.email other@example.invalid
page "$SANDBOX/other/wiki/lessons/a2.md" lesson "From the other machine"
printf -- '- rule other\n' >> "$SANDBOX/other/proposed-rules.md"
PS_WIKI_DIR="$SANDBOX/other" PS_WIKI_STATE="$SANDBOX/state2" bash "$SCRIPTS/sync.sh" push
page "$PS_WIKI_DIR/wiki/lessons/a3.md" lesson "From this machine"
printf -- '- rule here\n' >> "$PS_WIKI_DIR/proposed-rules.md"
bash "$SCRIPTS/sync.sh" push
assert_eq "both machines wrote: no sync error" "no" "$([ -f "$PS_WIKI_STATE/sync-error" ] && echo yes || echo no)"
assert_eq "both machines wrote: pushed" "$(local_head)" "$(remote_head)"
assert_eq "index has each page once" "1 1" "$(grep -c 'a2.md' "$PS_WIKI_DIR/index.md") $(grep -c 'a3.md' "$PS_WIKI_DIR/index.md")"
assert_eq "both rule candidates survive" "2" "$(grep -c '^- rule' "$PS_WIKI_DIR/proposed-rules.md")"
assert_eq "tree is clean after sync" "" "$(git -C "$PS_WIKI_DIR" status --porcelain)"

printf 'end\n' >> "$PS_WIKI_DIR/wiki/lessons/a.md"
run_hook session-end.sh '{"session_id":"s","cwd":"/tmp"}'
for _ in $(seq 1 20); do [ -z "$(git -C "$PS_WIKI_DIR" status --porcelain)" ] && [ "$(local_head)" = "$(remote_head)" ] && break; sleep 0.5; done
assert_contains "SessionEnd commits and pushes" "end" "$(git -C "$SANDBOX/remote.git" show HEAD:wiki/lessons/a.md)"

hold_sync_lock
sed 's/tries=40/tries=2/' "$SCRIPTS/sync.sh" > "$SANDBOX/sync-short.sh"
cp "$SCRIPTS/lib.sh" "$SCRIPTS/build-index.py" "$SANDBOX/"
printf 'locked\n' >> "$PS_WIKI_DIR/wiki/lessons/a.md"
out="$(bash "$SANDBOX/sync-short.sh" push 2>&1)"; rc=$?
assert_eq "a sync that cannot get the lock fails" "1" "$rc"
assert_contains "and says nothing was synced" "nothing was synced" "$out"
{ kill -9 "$HOLDER"; wait "$HOLDER"; } 2>/dev/null
bash "$SANDBOX/sync-short.sh" push
assert_eq "a killed holder leaves no lock behind" "$(local_head)" "$(remote_head)"
assert_eq "and the edit is committed" "" "$(git -C "$PS_WIKI_DIR" status --porcelain)"

git -C "$SANDBOX/other" pull -q
page "$SANDBOX/other/wiki/lessons/clash.md" lesson "Theirs"
PS_WIKI_DIR="$SANDBOX/other" PS_WIKI_STATE="$SANDBOX/state2" bash "$SCRIPTS/sync.sh" push
page "$PS_WIKI_DIR/wiki/lessons/clash.md" lesson "Ours"
out="$(bash "$SCRIPTS/sync.sh" push 2>&1)"; rc=$?
assert_eq "a conflict fails the sync" "1" "$rc"
assert_contains "and says why" "hit a conflict" "$out"
assert_eq "and keeps the local version" "0" "$(grep -q Ours "$PS_WIKI_DIR/wiki/lessons/clash.md"; echo $?)"
git -C "$PS_WIKI_DIR" merge -q -X ours "origin/$(git -C "$PS_WIKI_DIR" symbolic-ref --short HEAD)" >/dev/null
bash "$SCRIPTS/sync.sh" push; rc=$?
assert_eq "after a merge by hand the sync succeeds" "0" "$rc"
assert_eq "and clears the error" "no" "$([ -f "$PS_WIKI_STATE/sync-error" ] && echo yes || echo no)"

BIN="$SANDBOX/launchd-bin"
mkdir -p "$BIN" "$SANDBOX/fakebin"
cat > "$SANDBOX/fakebin/launchctl" <<'FAKE'
#!/usr/bin/env bash
echo "$*" >> "$SANDBOX/launchctl.log"
[ "$1" = print ] || exit 0
case "$2" in
  gui/*/*) exit 113 ;;
  gui/*) [ "${FAKE_GUI:-1}" = 1 ] ;;
  system/*) [ "${FAKE_DAEMON:-0}" = 1 ] ;;
esac
FAKE
export SANDBOX
chmod +x "$SANDBOX/fakebin/launchctl"
PATH="$SANDBOX/fakebin:$PATH" bash "$SCRIPTS/install-launchd.sh" install >/dev/null
printf 'job\n' >> "$PS_WIKI_DIR/wiki/lessons/a.md"
/usr/bin/env -i HOME="$HOME" PS_WIKI_DIR="$PS_WIKI_DIR" PS_WIKI_STATE="$PS_WIKI_STATE" GIT_CONFIG_NOSYSTEM=1 \
  PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin \
  /bin/bash "$PS_WIKI_STATE/bin/background.sh"
assert_eq "copied 15-minute job script commits and pushes" "$(local_head)" "$(remote_head)"
assert_contains "copied job script names the page" "wiki sync: lessons/a (" "$(subject)"
assert_contains "with a GUI login the job is a LaunchAgent" "bootstrap gui/$(id -u) $HOME/Library/LaunchAgents/" "$(cat "$SANDBOX/launchctl.log")"

assert_contains "the job wakes on the queue folder" "<string>$PS_WIKI_STATE/queue</string>" "$(cat "$HOME/Library/LaunchAgents/com.pingsunn-kit.ps-wiki.sync.plist")"

: > "$SANDBOX/launchctl.log"
out="$(FAKE_GUI=0 PATH="$SANDBOX/fakebin:$PATH" bash "$SCRIPTS/install-launchd.sh" install)"
daemon="$PS_WIKI_STATE/com.pingsunn-kit.ps-wiki.sync.$(id -un).plist"
assert_not_contains "without a GUI login nothing is bootstrapped" "bootstrap" "$(cat "$SANDBOX/launchctl.log")"
assert_contains "without a GUI login it prints the sudo command" "sudo launchctl bootstrap system /Library/LaunchDaemons/" "$out"
assert_contains "the daemon runs as the user" "<key>UserName</key><string>$(id -un)</string>" "$(cat "$daemon")"
assert_contains "the daemon label holds the user name" "<key>Label</key><string>com.pingsunn-kit.ps-wiki.sync.$(id -un)</string>" "$(cat "$daemon")"
assert_contains "the daemon has the user's HOME" "<key>HOME</key><string>$HOME</string>" "$(cat "$daemon")"
if command -v plutil >/dev/null 2>&1; then
  assert_contains "the daemon plist is valid" "OK" "$(plutil -lint "$daemon")"
fi
if [ "$(uname -s)" = Darwin ]; then
  out="$(FAKE_DAEMON=1 PATH="$SANDBOX/fakebin:$PATH" bash "$SCRIPTS/setup.sh" check 2>/dev/null)"
  assert_not_contains "check sees a loaded daemon" "background sync not installed" "$out"
fi

NEW="$SANDBOX/new"
PS_WIKI_DIR="$NEW" bash "$SCRIPTS/setup.sh" scaffold >/dev/null
assert_eq "scaffold creates only what the schema names" ".gitattributes .gitignore SCHEMA.md index.md proposed-rules.md wiki" "$(find "$NEW" -mindepth 1 -maxdepth 1 ! -name .git -exec basename {} \; | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
out="$(PS_WIKI_DIR="$NEW" bash "$SCRIPTS/setup.sh" scaffold)"
assert_contains "scaffold is idempotent" "nothing new" "$out"
out="$(PS_WIKI_DIR="$NEW" bash "$SCRIPTS/setup.sh" check 2>/dev/null)"
assert_contains "check accepts the layout" "ok	layout" "$out"
assert_contains "check sees the union merges" "ok	union-merge" "$out"

finish
