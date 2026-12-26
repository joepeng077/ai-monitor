import SwiftUI

@main
struct PulseMonitorApp: App {
    #if DEBUG
    /// Explicit, process-local smoke test. Never discover or terminate other running copies.
    init() {
        guard CommandLine.arguments.contains("--ai-monitor-launch-check") else { return }
        DispatchQueue.main.async {
            let pid = ProcessInfo.processInfo.processIdentifier
            FileHandle.standardOutput.write(Data("started \(pid)\n".utf8))
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                if NSApplication.shared.isRunning {
                    FileHandle.standardOutput.write(Data("alive \(pid)\n".utf8))
                }
                NSApplication.shared.terminate(nil)
            }
        }
    }
    #endif

    var body: some Scene {
        MenuBarExtra("AI Monitor", systemImage: "waveform.path.ecg") {
            MonitorMenu()
        }
        .menuBarExtraStyle(.window)
    }
}
