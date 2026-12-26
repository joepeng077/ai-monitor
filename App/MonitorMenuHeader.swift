import SwiftUI

struct MonitorMenuHeader: View {
    let freshness: DataFreshness?

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: "waveform.path.ecg")
                .foregroundStyle(.tint)
            Text("AI Monitor").font(.headline)
            Spacer(minLength: 2)
            Text(freshness?.summary ?? "正在读取本机状态")
                .font(.caption.monospacedDigit())
                .foregroundStyle(freshness?.isUsable == false ? Color.orange : Color.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("AI Monitor，本机模式，\(freshness?.summary ?? "正在读取本机状态")")
    }
}
