#!/bin/bash
set -eu
if [[ $(uname -s) != Darwin || $EUID == 0 ]]; then
    echo "Run as the logged-in macOS user, without sudo." >&2
    exit 1
fi
label=local.batteryiconfix.agent
job="gui/$UID/$label"
dir="$HOME/Library/Application Support/BatteryIconFix"
if launchctl print "$job" >/dev/null 2>&1; then
    launchctl bootout "$job"
fi
rm -f "$HOME/Library/LaunchAgents/$label.plist"
if [[ -d "$dir" && ! -L "$dir" ]]; then
    rm -f "$dir/BatteryIconFix" "$dir/device.json"
    rmdir "$dir" 2>/dev/null || echo "Left additional files in $dir"
fi
echo "BatteryIconFix removed. The widget may take a moment to refresh."
