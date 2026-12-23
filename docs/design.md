# How the workaround works

## Discovery

The CLI reads accessory power sources with IOKit. It offers Bluetooth entries whose category is Keyboard and whose source ID and capacity are numeric. It looks for a matching IOHIDDevice by product name and available vendor/product IDs. Generic Desktop usages 2 and 6 together suggest a composite mouse. This hint never selects a device by itself.

A configuration identifies a model by exact name, transport and available IDs. The same model can match a replacement unit. Two concurrent indistinguishable keyboard sources disable publication until only one is left. The configuration omits Bluetooth addresses and transient power source IDs.

## Publication and ordering

The agent reserves an empty source, then reads a snapshot at startup. It subscribes before taking the snapshot to avoid missing an event. The three Darwin notifications cover attachment, capacity and power-source changes. Publishing also fires notifications, so identical snapshots are ignored. On disconnect the agent releases its record and reserves an empty slot for the next connection.

The mirror copies the original details including the current Power Source ID and replaces only Accessory Category. This ID is distinct from the opaque handle used to update a process-owned source. The agent never edits another process's record. A system component that takes the first matching ID can display the mirror. An earlier physical entry can win on login or after a helper restart. Reconnect after starting the helper to give it an earlier slot. There is no guaranteed public API for this behavior.

Apple reference material: [IOKit private declarations](https://github.com/apple-oss-distributions/IOKitUser/blob/main/ps.subproj/IOPowerSourcesPrivate.h) and [power source management](https://github.com/apple-oss-distributions/PowerManagement/blob/main/pmconfigd/BatteryTimeRemaining.m). Widget deduplication is an observation on the tested Mac.

## Files installed for the current user

- `~/Library/Application Support/BatteryIconFix/BatteryIconFix`
- `~/Library/Application Support/BatteryIconFix/device.json`
- `~/Library/LaunchAgents/local.batteryiconfix.agent.plist`

The agent uses private IOKit functions. A launch failure may indicate an incompatible macOS version. Use the uninstall script if the process repeatedly exits. No privileged service or network endpoint is required.

## Manual verification

1. Record the original widget icon and confirm the selected device appears in the list.
2. Install, disconnect the mouse for eight seconds and reconnect. Look for one mouse icon.
3. Watch a capacity change and compare with the read-only check command.
4. Disconnect and verify the entry disappears. Reconnect and check again after login.
5. Uninstall and confirm default behavior returns.

The automated installer test uses a temporary home directory and substitutes the device picker and launch service. It does not test the desktop widget.
