import SwiftUI

enum RefreshPhase { case idle, refreshing, refreshed }

struct MonitorMenuFooter: View {
    let phase: RefreshPhase
    let refresh: () -> Void
    let quit: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button(action: refresh) {
                Label("刷新本机", systemImage: "arrow.clockwise")
            }
            .disabled(phase == .refreshing)
            .keyboardShortcut("r", modifiers: .command)
            .help("重新读取本机状态，并请求更新 Mac 状态小组件")
            Spacer(minLength: 2)
            if phase == .refreshing {
                Text("读取中…").font(.caption)
            } else if phase == .refreshed {
                Label("本机已刷新", systemImage: "checkmark").font(.caption)
            }
            Spacer(minLength: 2)
            Button("退出", systemImage: "power", action: quit)
                .keyboardShortcut("q", modifiers: .command)
                .help("退出 AI Monitor")
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}
