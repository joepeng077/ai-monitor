import SwiftUI
import WidgetKit

/// 豆包工作 monthly quota layouts. The public build renders the empty snapshot.
struct DoubaoCard: View {
    let snapshot: PublicWidgetSnapshot
    let now: Date
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family == .systemSmall {
            DoubaoSquareCard(snapshot: snapshot, now: now)
        } else {
            DoubaoBarCard(snapshot: snapshot, now: now)
        }
    }
}

private enum DoubaoQuotaState {
    static func remaining(_ snapshot: PublicWidgetSnapshot, now: Date) -> Double? {
        expired(snapshot, now: now) ? nil : snapshot.doubaoMonthly.remainingPercent
    }

    static func expired(_ snapshot: PublicWidgetSnapshot, now: Date) -> Bool {
        snapshot.doubaoMonthly.resetsAt.map { $0 <= now } ?? false
    }

    static func accent(for remaining: Double?) -> Color {
        guard let remaining else { return WidgetService.doubao.accent }
        if remaining < 20 { return Color(red: 0.99, green: 0.43, blue: 0.42) }
        if remaining < 40 { return Color(red: 1, green: 0.73, blue: 0.40) }
        return WidgetService.doubao.accent
    }

    static func usedDays(_ snapshot: PublicWidgetSnapshot, now: Date) -> [WidgetUsageDay] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) else { return [] }
        return WidgetUsageDay.completeDays(
            snapshot.doubaoUsedDays.filter { $0.date <= now },
            days: 5,
            now: tomorrow,
            calendar: calendar
        )
    }
}

private struct DoubaoBigPercent: View {
    let remaining: Double?
    let size: CGFloat

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            let text = WidgetText.percent(remaining)
            Text(remaining == nil ? text : String(text.dropLast()))
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .monospacedDigit()
            if remaining != nil {
                Text("%")
                    .font(.system(size: size * 0.45, weight: .semibold))
                    .foregroundStyle(WidgetInk.secondary)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}

struct DoubaoBarCard: View {
    let snapshot: PublicWidgetSnapshot
    let now: Date

    var body: some View {
        let remaining = DoubaoQuotaState.remaining(snapshot, now: now)
        let expired = DoubaoQuotaState.expired(snapshot, now: now)

        VStack(alignment: .leading, spacing: 9) {
            WidgetHeader(service: .doubao, plan: snapshot.doubaoAccountPlan, refreshedAt: snapshot.refreshedAt)
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("每月额度剩余")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(WidgetInk.secondary)
                    DoubaoBigPercent(remaining: remaining, size: 32)
                        .padding(.top, 2)
                    QuotaSegments(percent: remaining, accent: DoubaoQuotaState.accent(for: remaining), count: 10, usesSolidFill: true)
                        .padding(.top, 5)
                    Spacer(minLength: 4)
                    Text(expired ? "待更新" : WidgetText.reset(snapshot.doubaoMonthly.resetsAt))
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(WidgetInk.secondary)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(width: 120)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("每月额度剩余")
                .accessibilityValue(remaining.map { WidgetText.percent($0) } ?? "暂无额度")

                Rectangle().fill(WidgetInk.line).frame(width: 0.5)

                VStack(alignment: .leading, spacing: 6) {
                    Text("近 5 天 · 月额度已用")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(WidgetInk.secondary)
                        .lineLimit(1)
                    UsageChart(points: DoubaoQuotaState.usedDays(snapshot, now: now), accent: WidgetService.doubao.accent,
                               compact: true, usesSolidFill: true, isPercent: true)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(WidgetInk.primary)
        .background { WidgetSurface(service: .doubao) }
    }
}

struct DoubaoSquareCard: View {
    let snapshot: PublicWidgetSnapshot
    let now: Date

    var body: some View {
        let remaining = DoubaoQuotaState.remaining(snapshot, now: now)
        let expired = DoubaoQuotaState.expired(snapshot, now: now)

        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Image(systemName: WidgetService.doubao.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(WidgetService.doubao.accent)
                    .accessibilityHidden(true)
                Text(WidgetService.doubao.title)
                    .font(.system(size: 13, weight: .semibold))
                Spacer(minLength: 3)
                if remaining == nil {
                    Text(expired ? "待更新" : "未启用")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(WidgetInk.muted)
                } else if let plan = snapshot.doubaoAccountPlan {
                    Text(plan)
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(WidgetInk.secondary)
                }
            }
            .lineLimit(1)
            .frame(height: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text("每月额度剩余")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(WidgetInk.secondary)
                DoubaoBigPercent(remaining: remaining, size: 40)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("每月额度剩余")
            .accessibilityValue(remaining.map { WidgetText.percent($0) } ?? "暂无额度")
            .padding(.top, 8)

            Spacer(minLength: 4)

            QuotaSegments(percent: remaining, accent: DoubaoQuotaState.accent(for: remaining), count: 12, usesSolidFill: true)
                .accessibilityHidden(true)
            Text(WidgetText.reset(expired ? nil : snapshot.doubaoMonthly.resetsAt))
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
        .background { WidgetSurface(service: .doubao) }
    }
}
