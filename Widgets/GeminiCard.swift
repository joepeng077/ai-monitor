import SwiftUI

struct GeminiCard: View {
    let snapshot: WidgetPresentation

    var body: some View {
        let accent = WidgetService.gemini.accent
        let chartPoints = snapshot.points(.gemini, days: 5)

        VStack(alignment: .leading, spacing: 9) {
            WidgetHeader(service: .gemini, snapshot: snapshot)
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 8) {
                    CompactQuotaBlock(title: "5 小时剩余", quota: snapshot.geminiFiveHour, accent: accent, usesSolidFill: true)
                    Spacer(minLength: 0)
                    CompactQuotaBlock(title: "每周剩余", quota: snapshot.geminiWeekly, accent: accent, usesSolidFill: true)
                }
                .frame(width: 120)

                Rectangle().fill(WidgetInk.line).frame(width: 0.5)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("近 5 天 · Token")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(WidgetInk.secondary)
                        Spacer(minLength: 0)
                        Text("今日 " + DisplayFormat.compact(chartPoints.last?.value))
                            .accessibilityLabel("今日 " + DisplayFormat.spoken(DisplayFormat.compact(chartPoints.last?.value)))
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(WidgetInk.muted)
                            .monospacedDigit()
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                    UsageChart(points: chartPoints, accent: accent, compact: true, usesSolidFill: true)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .gemini) }
    }
}
