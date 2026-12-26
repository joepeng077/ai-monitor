#!/bin/bash
# Draw the real views using in-memory fixtures. Neither @main app entry point is linked.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/ModuleCache
sources=(Sources/AIMonitorCore/*.swift)
for source in App/*.swift Widgets/*.swift; do
    case "$source" in
        App/PulseMonitorApp.swift|Widgets/MonitorWidgets.swift) continue ;;
    esac
    sources+=("$source")
done
swiftc -swift-version 6 -parse-as-library -module-cache-path "$PWD/build/ModuleCache" \
    "${sources[@]}" scripts/RenderCheck.swift -o build/render-check
TZ=Asia/Shanghai ./build/render-check "$@"
