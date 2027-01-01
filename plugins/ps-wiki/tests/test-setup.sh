#!/usr/bin/env bash
set -u
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
test_sandbox
make_fixture

FAKE="$SANDBOX/fakebin"
mkdir -p "$FAKE"
cat > "$FAKE/launchctl" <<'EOS'
#!/usr/bin/env bash
echo "$*" >> "$SANDBOX/launchctl.log"
[ "$1" = print ] || exit 0
case "$2" in
  gui/*/*) grep -q bootstrap "$SANDBOX/launchctl.log" ;;
  gui/*) [ "${FAKE_GUI:-1}" = 1 ] ;;
  *) exit 113 ;;
esac
EOS
cat > "$FAKE/crontab" <<'EOS'
#!/usr/bin/env bash
if [ "$1" = -l ]; then cat "$SANDBOX/crontab"; else cat > "$SANDBOX/crontab.new" && mv "$SANDBOX/crontab.new" "$SANDBOX/crontab"; fi
EOS
printf '#!/bin/sh\necho "${FAKE_OS:-Darwin}"\n' > "$FAKE/uname"
printf '#!/bin/sh\nexit 0\n' > "$FAKE/claude"
chmod +x "$FAKE"/*
export SANDBOX PATH="$FAKE:$PATH"
setup() { bash "$SCRIPTS/setup.sh" "$@"; }
PLIST="$HOME/Library/LaunchAgents/com.pingsunn-kit.ps-wiki.sync.plist"

out="$(setup check)"; rc=$?
assert_contains "check wants the job" "fail	job	background job not installed" "$out"
assert_eq "and fails" "1" "$rc"
mkdir -p "$PS_WIKI_STATE/bin" && printf 'old\n' > "$PS_WIKI_STATE/bin/sync.sh"
setup job >/dev/null
assert_eq "the job holds only its own scripts" "background.sh capture-run.sh lib.sh notion-push.sh " "$(ls "$PS_WIKI_STATE/bin" | tr '\n' ' ')"
assert_contains "the job wakes on the queue folder" "<string>$PS_WIKI_STATE/queue</string>" "$(cat "$PLIST")"
assert_contains "with a desktop login it is a LaunchAgent" "bootstrap gui/$(id -u) $PLIST" "$(cat "$SANDBOX/launchctl.log")"
out="$(setup check)"; rc=$?
assert_eq "check passes" "0" "$rc"
assert_not_contains "without a complaint" "fail" "$out"
printf 'x\n' >> "$PS_WIKI_STATE/bin/lib.sh"
assert_contains "check sees another version" "another plugin version" "$(setup check)"

: > "$SANDBOX/launchctl.log"
out="$(FAKE_GUI=0 setup job)"
assert_contains "without a desktop login it prints the sudo command" "sudo launchctl bootstrap system /Library/LaunchDaemons/" "$out"
assert_not_contains "and loads nothing" "bootstrap" "$(cat "$SANDBOX/launchctl.log")"
assert_contains "the daemon runs as the user" "<key>UserName</key><string>$(id -un)</string>" "$(cat "$PS_WIKI_STATE"/*.plist)"

export FAKE_OS=Linux
printf '0 1 * * * other\n' > "$SANDBOX/crontab"
setup job >/dev/null; setup job >/dev/null
assert_eq "Linux: one cron line, others kept" "1 1" "$(grep -c 'bin/background.sh' "$SANDBOX/crontab") $(grep -c other "$SANDBOX/crontab")"
assert_contains "Linux: cron finds claude" "PATH=$FAKE:" "$(cat "$SANDBOX/crontab")"
assert_contains "Linux: check sees the job" "ok	job" "$(setup check)"
setup job-uninstall >/dev/null
assert_eq "Linux: uninstall keeps the other line" "0 1 * * * other" "$(cat "$SANDBOX/crontab")"

printf '{}' > "$PS_WIKI_STATE/config.json"
assert_contains "check wants a complete config" "fail	config" "$(setup check)"
assert_eq "no job without a config" "1" "$(setup job >/dev/null 2>&1; echo $?)"

finish
