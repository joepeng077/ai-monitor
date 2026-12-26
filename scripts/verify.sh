#!/bin/bash
# Run from any directory. No installation, widget registration or app launch.
set -euo pipefail
cd "$(dirname "$0")/.."

swift test "$@"
for flag in "$@"; do
    if [[ "$flag" == "--enable-code-coverage" ]]; then
        xcrun llvm-cov report .build/debug/*.xctest/Contents/MacOS/*Tests \
            -instr-profile .build/debug/codecov/default.profdata Sources/AIMonitorCore
    fi
done
xcodebuild -project AIMonitor.xcodeproj -scheme AIMonitor -configuration Debug \
    -derivedDataPath build/DerivedData build CODE_SIGNING_ALLOWED=NO

app="build/DerivedData/Build/Products/Debug/AI Monitor.app"
extension="$app/Contents/PlugIns/AI Monitor Widgets.appex"
version=$(awk -F'"' '/^    MARKETING_VERSION:/ { print $2 }' project.yml)
revision=$(awk -F'"' '/^    CURRENT_PROJECT_VERSION:/ { print $2 }' project.yml)
for bundle in "$app" "$extension"; do
    plist="$bundle/Contents/Info.plist"
    actual=$(plutil -extract CFBundleShortVersionString raw "$plist")
    build=$(plutil -extract CFBundleVersion raw "$plist")
    if [[ "$actual" != "$version" || "$build" != "$revision" ]]; then
        echo "$bundle has version $actual ($build), expected $version ($revision)." >&2
        exit 1
    fi
    echo "Verified $bundle $actual ($build)"
done
