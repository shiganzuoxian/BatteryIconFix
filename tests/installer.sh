#!/bin/bash
# Exercise real plist/file operations under a temporary HOME. Never load a job.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/Test Home"
export PATH="$tmp:$PATH"
mkdir -p "$HOME" "$tmp/project/build"
cp install.sh uninstall.sh "$tmp/project/"
cd "$tmp/project"
printf 'all:\n\t@true\n' > Makefile
cat > build/BatteryIconFix <<'STUB'
#!/bin/bash
case "$1" in
select) echo '{}' > "$2" ;;
check) test -s "$2" ;;
*) exit 1 ;;
esac
STUB
cat > "$tmp/launchctl" <<'STUB'
#!/bin/bash
case "$1" in
print) [[ "$2" == */local.batteryiconfix.agent && -f "$HOME/running" ]] ;;
bootstrap) test -f "$3" && touch "$HOME/running" ;;
bootout) rm "$HOME/running" ;;
*) exit 1 ;;
esac
STUB
chmod +x build/BatteryIconFix "$tmp/launchctl"
[[ $(command -v launchctl) == "$tmp/launchctl" ]]
./install.sh
dir="$HOME/Library/Application Support/BatteryIconFix"
plist="$HOME/Library/LaunchAgents/local.batteryiconfix.agent.plist"
[[ -x "$dir/BatteryIconFix" && -s "$dir/device.json" && -f "$HOME/running" ]]
[[ $(plutil -extract ProgramArguments.0 raw "$plist") == "$dir/BatteryIconFix" ]]
[[ $(plutil -extract ProgramArguments.2 raw "$plist") == "$dir/device.json" ]]
if ./install.sh; then exit 1; fi
./uninstall.sh
[[ ! -e "$dir" && ! -e "$plist" && ! -e "$HOME/running" ]]
echo "Isolated installer test passed."
