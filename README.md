# BatteryIconFix

[简体中文](README.zh-CN.md) · [How it works](docs/design.md) · [MITNC-1.0](LICENSE)

Show a mouse icon for a Bluetooth mouse that macOS lists as a keyboard in the built-in Batteries widget.

| Before | After |
| :---: | :---: |
| ![Keyboard icon, 66%](docs/before.png) | ![Mouse icon, 70%](docs/after.png) |

Cropped screenshots of the same Inphic IN10 at different times. The helper copies the battery level reported by macOS.

**Experimental.** The original single-device helper was verified on an Inphic IN10 running macOS 27.3. The configurable version has passed discovery and dry-run matching on that setup. Other models, OS versions and a full login cycle still need testing.

## Try it

Use a Mac with Xcode Command Line Tools. If needed, run `xcode-select --install` first. Download and extract the source, open Terminal in the project folder, and wake your mouse.

```sh
make
./build/BatteryIconFix list
```

The list includes Bluetooth batteries marked as keyboards. A **mouse + keyboard HID** label means the device advertises both functions. Some keyboards do too. Check the name and IDs before selecting. **Unverified** means the HID match was inconclusive. Skip any device you cannot identify.

```sh
./install.sh
```

Enter the number of your mouse or press Return to cancel. The installer builds locally, checks the selection and starts a per-user login agent. Run it without sudo. Keep SIP enabled. If the icon stays a keyboard, turn the mouse off for eight seconds, then reconnect it with the helper running.

## What to expect

- One selected mouse per user. The helper leaves input behavior, Bluetooth pairing and firmware alone.
- At startup and on macOS accessory power notifications, it mirrors the selected battery with a Mouse category. There is no periodic polling. Notifications can also come from other accessories.
- The original battery stays in the system. The widget can collapse the two records by source ID. Order matters, and other battery apps may show both.
- A mouse without a macOS battery entry cannot be fixed this way. Identical matching entries are skipped. If you rename the device or switch mice, uninstall and select again.
- Private IOKit interfaces and widget behavior can change. If the icon is wrong after login, reconnect the mouse. If it persists, uninstall and report your macOS version and model.

## Check or remove

```sh
launchctl print "gui/$(id -u)/local.batteryiconfix.agent"
./build/BatteryIconFix check "$HOME/Library/Application Support/BatteryIconFix/device.json"
```

The check is read-only. It verifies the physical battery match. Look at the widget to confirm the actual icon.

```sh
./uninstall.sh
```

This unloads the agent, removes its login item, binary and device selection, and lets the native widget return to its default display. The source folder is separate. Stop any earlier IN10 helper before installing.

## Privacy and contributions

The agent runs locally. It stores a device name, transport and available vendor/product IDs. It does not capture input events or send telemetry. See [design and paths](docs/design.md).

Run `make test` before submitting changes. [Compatibility reports](CONTRIBUTING.md) are welcome, especially for other mice.

## License

[MIT + NO CLAUDE 1.0](LICENSE) · `LicenseRef-MITNC-1.0` · [License project](https://github.com/the-shop/mitnc)

BatteryIconFix is source-available. The license excludes Anthropic and the other parties defined in Section 2, including for model training and evaluation. Keep the required notices and exclusion when redistributing. See the full terms before contributing or reusing the code.
