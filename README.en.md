# AI Monitor

[简体中文](README.md) · [Widget catalog](docs/WIDGETS.md) · [Privacy](docs/SECURITY.md) · [Changelog](CHANGELOG.md)

**Public edition 1.6.0 (build 10)** is a local-first macOS menu bar app with 13 WidgetKit widgets. The menu and the Mac Status widget show readings from this Mac. All 12 account widgets display **未启用** (disabled). The interface is in Simplified Chinese.

## First run

Use macOS 14 or later and Xcode 27. The checked-in Xcode project is ready to build. No account setup or XcodeGen installation is required.

```sh
./scripts/verify.sh
open -n "$PWD/build/DerivedData/Build/Products/Debug/AI Monitor.app"
```

The script runs the Swift tests, builds the Debug app with developer signing disabled, and checks the versions of the host and embedded extension.

Look for the waveform icon in the menu bar. There is no persistent Dock icon or main window. Opening the panel samples the Mac. Press **⌘R** to take a new sample or **⌘Q** to quit that instance. Refresh requests an update for the public Mac widget only. WidgetKit controls delivery.

For desktop use, select your own development team for both targets in Xcode, run the signed app and open **Edit Widgets**. A successful command-line build alone does not verify widget registration. If you have another copy with the same name, use the full build path and avoid terminating processes by name.

## Reading the panel

| Label | Meaning |
| --- | --- |
| CPU 逻辑核 / 物理内存 | Logical processor count and installed physical memory. Both describe hardware capacity |
| 系统盘可用 | Free space on the root volume, with used percentage and total capacity below. Figures can differ from views that include purgeable space |
| 唤醒时长 | Time the system has been awake since boot, excluding sleep |
| 热状态 / 低电量模式 | The system thermal category and Low Power Mode setting. Neither measures temperature in degrees or battery charge |
| 已更新 / 待刷新 / 已过期 | Sample age under 5 minutes, 5 to under 15 minutes, or 15 minutes and over. Expired samples and timestamps in the future hide previous readings |
| `—` / `0` | Unknown and measured zero are distinct. Individual metrics may be missing even in a fresh sample |

The open panel rechecks sample age. The widget has its own timeline, so the two displays may briefly differ. Times are local. If a sample expires, open the menu to refresh it.

### Account presentation in 1.6.0

Only tests and offscreen previews supply synthetic account data. The display model grades remaining quota as normal (at least 40%), low (20% to under 40%) or critical (under 20%). Values between zero and 1% display as `<1%`. Each window hides its percentage and bar fill when its reset time arrives. See the [widget notes](docs/WIDGETS.md) for calendar boundaries, missing observations and monthly charges.

## Development and verification

The code uses Swift 6 and targets macOS 14+. This revision was tested with Xcode 27.3. SwiftPM builds the core library and its XCTest suite. The app and widget extension compile the same core sources. To run the checks separately, use the following commands.

```sh
swift test
xcodebuild -project AIMonitor.xcodeproj -scheme AIMonitor -configuration Debug \
  -derivedDataPath build/DerivedData build CODE_SIGNING_ALLOWED=NO
```

| Command | Result |
| --- | --- |
| `./scripts/verify.sh --enable-code-coverage` | Run tests, report LLVM coverage for the core sources, build both targets and verify bundle versions |
| `./scripts/render-previews.sh --1x` | Render synthetic and empty states to `build/cards-empty.png`, `build/cards-synthetic.png` and `build/menu-synthetic.png`. Omit `--1x` for double resolution |
| `./scripts/smoke-test.sh` | In a logged-in GUI session, launch the just-built Debug app with `open -n -W`. The new instance reports its PID, checks the main queue again after eight seconds and quits itself. The script checks both PID records |

A restricted runner may lack LaunchServices access. Recheck the bundle in a normal desktop session in that case. Offscreen previews do not exercise WidgetKit scheduling, desktop tinting or actual VoiceOver speech.

Keep `project.yml` and `AIMonitor.xcodeproj` in sync. Both Info.plist files use the project-level `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` settings. With XcodeGen installed, use `xcodegen generate` and review the diff.

**Core library migration**  Numeric readings in `MachineVitals`, including `diskPercentUsed`, as well as `MonitorSnapshot.refreshedAt` and `DeepSeekDisplayData.currencyCode` are now optional. Handle missing values explicitly. Valid legacy JSON still decodes. Only an absent `accountPlan` key permits the legacy `planLabel` fallback. See the [audit](docs/AUDIT-1.6.0.md) for details.

## Privacy and contributions

This independent public implementation uses public system metrics and SF Symbols. It has no login, import UI, account automation, network requests, telemetry, analytics SDKs or background service. It does not read API keys, cookies, tokens, Keychain items, browser profiles or another app’s private files. `LocalOnlyPolicy.permitsAccountAutomation` stays `false`.

[Contributing](CONTRIBUTING.md) · [Attribution and trademarks](NOTICE.md) · [MIT license](LICENSE)
