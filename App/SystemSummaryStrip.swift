import SwiftUI

struct SystemSummaryStrip: View {
    let display: VitalsDisplay

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                metric(display.cpu)
                metric(display.memory)
                metric(display.disk)
            }
            HStack(spacing: 8) {
                metric(display.uptime)
                metric(display.thermal)
                metric(display.power)
            }
            Text("系统盘 · \(display.diskDetail)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .accessibilityHidden(true) // Spoken as part of the disk metric.
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
    }

    private func metric(_ metric: VitalsMetric) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(metric.title).font(.caption).foregroundStyle(.secondary)
            Text(metric.value).font(.subheadline.bold()).monospacedDigit()
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(metric.accessibilityLabel)
    }
}
