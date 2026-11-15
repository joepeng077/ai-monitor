import SwiftUI

struct GeminiCard: View {
    let snapshot: PublicWidgetSnapshot
    let now: Date

    private var points: [WidgetUsageDay] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) else { return [] }
        return WidgetUsageDay.completeDays(
            snapshot.geminiUsageDays.filter { $0.date <= now },
            days: 5,
            now: tomorrow,
            calendar: calendar
        )
    }

    var body: some View {
        let accent = WidgetService.gemini.accent
        let chartPoints = points

        VStack(alignment: .leading, spacing: 9) {
            WidgetHeader(service: .gemini, plan: snapshot.geminiAccountPlan, refreshedAt: snapshot.refreshedAt)
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 8) {
                    CompactQuotaBlock(title: "5 小时限额", quota: snapshot.geminiFiveHour, accent: accent, usesSolidFill: true)
                    Spacer(minLength: 0)
                    CompactQuotaBlock(title: "每周限额", quota: snapshot.geminiWeekly, accent: accent, usesSolidFill: true)
                }
                .frame(width: 120)

                Rectangle().fill(WidgetInk.line).frame(width: 0.5)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("近 5 天 · Token")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(WidgetInk.secondary)
                        Spacer(minLength: 0)
                        Text("今日 " + WidgetText.compact(chartPoints.last?.value))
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
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .gemini) }
    }
}
