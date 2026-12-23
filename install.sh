#!/bin/bash
set -eu
umask 077
cd "$(dirname "$0")"
if [[ $(uname -s) != Darwin || $EUID == 0 ]]; then
    echo "Run as the logged-in macOS user, without sudo." >&2
    exit 1
fi
label=local.batteryiconfix.agent
domain="gui/$UID"
dir="$HOME/Library/Application Support/BatteryIconFix"
plist="$HOME/Library/LaunchAgents/$label.plist"
if [[ -e "$dir" || -e "$plist" ]] || launchctl print "$domain/$label" >/dev/null 2>&1; then
    echo "Already installed. Run ./uninstall.sh before reinstalling." >&2
    exit 1
fi
if launchctl print "$domain/local.in10.battery" >/dev/null 2>&1; then
    echo "Stop the legacy IN10 helper first to avoid duplicate sources." >&2
    exit 1
fi
make
tmp=$(mktemp -d)
trap 'rm -f "$tmp/device.json" "$tmp/agent.plist"; rmdir "$tmp"' EXIT
./build/BatteryIconFix select "$tmp/device.json"
./build/BatteryIconFix check "$tmp/device.json"
file="$tmp/agent.plist"
plutil -create xml1 "$file"
plutil -insert Label -string "$label" "$file"
plutil -insert ProgramArguments -array "$file"
plutil -insert ProgramArguments.0 -string "$dir/BatteryIconFix" "$file"
plutil -insert ProgramArguments.1 -string run "$file"
plutil -insert ProgramArguments.2 -string "$dir/device.json" "$file"
plutil -insert RunAtLoad -bool YES "$file"
plutil -insert KeepAlive -bool YES "$file"
plutil -insert ThrottleInterval -integer 15 "$file"
plutil -insert ProcessType -string Background "$file"
plutil -lint "$file"
mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Application Support"
mkdir "$dir"
install -m 700 build/BatteryIconFix "$dir/BatteryIconFix"
install -m 600 "$tmp/device.json" "$dir/device.json"
install -m 600 "$file" "$plist"
if ! launchctl bootstrap "$domain" "$plist"; then
    echo "Could not load the agent. Run ./uninstall.sh to remove installed files." >&2
    exit 1
fi
echo "Installed. Turn your mouse off for 8 seconds and reconnect if the keyboard icon remains."
