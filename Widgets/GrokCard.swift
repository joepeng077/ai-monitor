import SwiftUI

struct GrokCard: View {
    let snapshot: PublicWidgetSnapshot
    let now: Date

    private var expired: Bool { snapshot.grokWeekly.resetsAt.map { $0 <= now } ?? false }
    private var remainingPercent: Double? { expired ? nil : snapshot.grokWeekly.remainingPercent }
    private var quotaTitle: String {
        snapshot.grokQuotaScope == "shared" ? "共享周额度剩余" : "每周剩余额度"
    }

    private var batteryAccent: Color {
        guard let remainingPercent else { return WidgetService.grok.accent }
        if remainingPercent < 20 { return Color(red: 0.99, green: 0.43, blue: 0.42) }
        if remainingPercent < 40 { return Color(red: 1, green: 0.73, blue: 0.40) }
        return WidgetService.grok.accent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Image(systemName: WidgetService.grok.symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(WidgetService.grok.accent)
                    .accessibilityHidden(true)
                Text(WidgetService.grok.title)
                    .font(.system(size: 13, weight: .semibold))
                Spacer(minLength: 3)
                if remainingPercent == nil {
                    Text(expired ? "待更新" : "未启用")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(WidgetInk.muted)
                }
            }
            .lineLimit(1)
            .frame(height: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(quotaTitle)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(WidgetInk.secondary)

                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    let percentText = WidgetText.percent(remainingPercent)
                    Text(remainingPercent == nil ? percentText : String(percentText.dropLast()))
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    if remainingPercent != nil {
                        Text("%")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(WidgetInk.secondary)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(quotaTitle)
            .accessibilityValue(remainingPercent.map { WidgetText.percent($0) } ?? "暂无额度")
            .padding(.top, 8)

            Spacer(minLength: 4)

            QuotaSegments(percent: remainingPercent, accent: batteryAccent, count: 12)
                .accessibilityHidden(true)
            Text(WidgetText.reset(expired ? nil : snapshot.grokWeekly.resetsAt))
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(WidgetInk.secondary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.top, 6)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(WidgetInk.primary)
        .background { WidgetSurface(service: .grok) }
    }
}
