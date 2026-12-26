#!/bin/bash
# Only the Debug instance created by open -n sees the flag and terminates itself.
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/build/DerivedData/Build/Products/Debug/AI Monitor.app"
if [[ ! -x "$app/Contents/MacOS/AI Monitor" ]]; then
    echo "Build the Debug app with scripts/verify.sh first." >&2
    exit 1
fi
if [[ "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" != io.github.joepeng077.aimonitor ]]; then
    echo "Unexpected bundle identifier." >&2
    exit 1
fi
# Older builds do not recognize this option and would stay open indefinitely.
if ! grep -aFq -- '--ai-monitor-launch-check' "$app/Contents/MacOS/AI Monitor" "$app/Contents/MacOS/AI Monitor.debug.dylib"; then
    echo "Rebuild this checkout with scripts/verify.sh before running the smoke test." >&2
    exit 1
fi
output=$(mktemp "${TMPDIR:-/tmp}/ai-monitor-launch-check.XXXXXX")
open -n -W -g --stdout "$output" "$app" --args --ai-monitor-launch-check
awk '
    $1 == "started" && $2 ~ /^[1-9][0-9]*$/ { pid = $2 }
    $1 == "alive" && pid && $2 == pid { ok = 1 }
    END {
        if (!ok) { print "Launch check failed"; exit 1 }
        print "Debug PID", pid, "remained responsive for 8 seconds and exited."
    }
' "$output"
