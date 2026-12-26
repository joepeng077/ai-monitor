import SwiftUI

struct MacVitalsCard: View {
    let sample: VitalsSample
    let now: Date

    var body: some View {
        let (freshness, display) = sample.presentation(at: now)
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Image(systemName: WidgetService.mac.symbol)
                    .foregroundStyle(WidgetService.mac.accent).accessibilityHidden(true)
                Text(WidgetService.mac.title).font(.system(size: 14, weight: .semibold))
                Spacer(minLength: 2)
                Text(freshness.summary)
                    .font(.system(size: 10, weight: .medium)).monospacedDigit()
                    .foregroundStyle(freshness.isUsable ? WidgetInk.secondary : Color.orange)
            }
            .accessibilityElement(children: .combine)
            Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 7) {
                GridRow {
                    column(display.cpu)
                    column(display.memory)
                    column(display.disk)
                }
                GridRow {
                    column(display.uptime)
                    column(display.thermal)
                    column(display.power)
                }
            }
            HStack(spacing: 6) {
                Image(systemName: "internaldrive").foregroundStyle(WidgetService.mac.accent)
                Text("系统盘 · " + display.diskDetail).monospacedDigit()
            }
            .font(.system(size: 10, weight: .medium)).foregroundStyle(WidgetInk.secondary)
            .accessibilityHidden(true)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .foregroundStyle(WidgetInk.primary)
        .padding(.horizontal, 15).padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .mac) }
    }

    private func column(_ metric: VitalsMetric) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(metric.title).font(.system(size: 10, weight: .medium)).foregroundStyle(WidgetInk.secondary)
            Text(metric.value).font(.system(size: 15, weight: .semibold, design: .rounded)).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(metric.accessibilityLabel)
    }
}
