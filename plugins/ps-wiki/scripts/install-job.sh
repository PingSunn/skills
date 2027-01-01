#!/usr/bin/env bash
# Usage: install-job.sh [install|uninstall] [interval-seconds]
set -eu

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib.sh"

action="${1:-install}"
interval="${2:-900}"
label="com.pingsunn-kit.ps-wiki.sync"
plist="$HOME/Library/LaunchAgents/$label.plist"
bin="$PS_WIKI_STATE/bin"
uid="$(id -u)"

copy_scripts() {
  rm -rf "$bin"
  mkdir -p "$bin" "$PS_WIKI_STATE/queue"
  for f in $JOB_FILES; do cp "$here/$f" "$bin/$f"; done
}

if [ "$(uname -s)" != Darwin ]; then
  cron="$(crontab -l 2>/dev/null | grep -vF "$bin/background.sh" || true)"
  if [ "$action" = "uninstall" ]; then
    printf '%s\n' "$cron" | crontab -
    rm -rf "$bin"
    echo "removed the cron line"
    exit 0
  fi
  configured || { echo "$CONFIG is missing or incomplete" >&2; exit 1; }
  claude="$(command -v claude)" || { echo "claude is not on PATH" >&2; exit 1; }
  copy_scripts
  printf '%s\n' "$cron" "*/15 * * * * PATH=$(dirname "$claude"):/usr/local/bin:/usr/bin:/bin PS_WIKI_STATE=$PS_WIKI_STATE /bin/bash $bin/background.sh >> $PS_WIKI_STATE/job.log 2>&1" | sed '/^$/d' | crontab -
  echo "installed a cron line: every 15 minutes"
  exit 0
fi

launchctl bootout "gui/$uid/$label" >/dev/null 2>&1 || true

daemon=0
daemon_label="$label.$(id -un)"
if launchctl print "system/$daemon_label" >/dev/null 2>&1 || ! launchctl print "gui/$uid" >/dev/null 2>&1; then daemon=1; fi

if [ "$action" = "uninstall" ]; then
  rm -rf "$bin"
  rm -f "$plist"
  if launchctl print "system/$daemon_label" >/dev/null 2>&1; then
    echo "the job runs as a LaunchDaemon; remove it in a terminal with:"
    echo "sudo launchctl bootout system/$daemon_label; sudo rm -f /Library/LaunchDaemons/$daemon_label.plist"
    exit 0
  fi
  echo "removed $label"
  exit 0
fi

configured || { echo "$CONFIG is missing or incomplete" >&2; exit 1; }

user_key=""
if [ "$daemon" = 1 ]; then
  rm -f "$plist"
  label="$daemon_label"
  plist="$PS_WIKI_STATE/$label.plist"
  user_key="<key>UserName</key><string>$(id -un)</string>"
fi

copy_scripts
mkdir -p "$(dirname "$plist")"

cat > "$plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$label</string>
  $user_key
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>$bin/background.sh</string>
  </array>
  <key>EnvironmentVariables</key>
  <dict>
    <key>HOME</key><string>$HOME</string>
    <key>PS_WIKI_STATE</key><string>$PS_WIKI_STATE</string>
    <key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
  </dict>
  <key>QueueDirectories</key><array><string>$PS_WIKI_STATE/queue</string></array>
  <key>StartInterval</key><integer>$interval</integer>
  <key>RunAtLoad</key><true/>
  <key>StandardOutPath</key><string>$PS_WIKI_STATE/launchd.log</string>
  <key>StandardErrorPath</key><string>$PS_WIKI_STATE/launchd.log</string>
</dict>
</plist>
EOF

if [ "$daemon" = 1 ]; then
  echo "without a desktop login the job must be a LaunchDaemon. Run this in a terminal (it asks for your password):"
  cat <<EOF
sudo launchctl bootout system/$daemon_label 2>/dev/null; \\
sudo install -o root -g wheel -m 644 "$plist" /Library/LaunchDaemons/$daemon_label.plist && \\
sudo launchctl bootstrap system /Library/LaunchDaemons/$daemon_label.plist
EOF
  exit 0
fi

launchctl bootstrap "gui/$uid" "$plist"
echo "installed $label: runs on every queued session and every ${interval}s"
