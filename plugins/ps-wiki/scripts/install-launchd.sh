#!/usr/bin/env bash
# Usage: install-launchd.sh [install|uninstall] [interval-seconds]
set -eu

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"

action="${1:-install}"
interval="${2:-900}"
label="com.pingsunn-kit.ps-wiki.sync"
plist="$HOME/Library/LaunchAgents/$label.plist"
bin="$PS_WIKI_STATE/bin"
uid="$(id -u)"

launchctl bootout "gui/$uid/$label" >/dev/null 2>&1 || true

if [ "$action" = "uninstall" ]; then
  rm -f "$plist"
  echo "removed $label"
  exit 0
fi

wiki_ready || { echo "no git repo at $PS_WIKI_DIR" >&2; exit 1; }

mkdir -p "$bin" "$HOME/Library/LaunchAgents"
cp "$here/lib.sh" "$here/sync.sh" "$here/build-index.py" "$bin/"

cat > "$plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>$bin/sync.sh</string>
    <string>push</string>
  </array>
  <key>EnvironmentVariables</key>
  <dict>
    <key>PS_WIKI_DIR</key><string>$PS_WIKI_DIR</string>
    <key>PS_WIKI_STATE</key><string>$PS_WIKI_STATE</string>
    <key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
  </dict>
  <key>StartInterval</key><integer>$interval</integer>
  <key>RunAtLoad</key><true/>
  <key>StandardOutPath</key><string>$PS_WIKI_STATE/launchd.log</string>
  <key>StandardErrorPath</key><string>$PS_WIKI_STATE/launchd.log</string>
</dict>
</plist>
EOF

launchctl bootstrap "gui/$uid" "$plist"
echo "installed $label: sync every ${interval}s for $PS_WIKI_DIR"
