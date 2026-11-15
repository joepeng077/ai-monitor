import SwiftUI
import WidgetKit

struct CodexFamilyCard: View {
    @Environment(\.widgetFamily) private var family
    let snapshot: PublicWidgetSnapshot
    let now: Date
    var body: some View {
        if family == .systemMedium {
            CodexFiveDayCard(snapshot: snapshot, now: now)
        } else {
            CodexOverviewCard(snapshot: snapshot, now: now)
        }
    }
}

struct CodexOverviewCard: View {
    let snapshot: PublicWidgetSnapshot
    let now: Date
    private var points: [WidgetUsageDay] { snapshot.daySeries(days: 7, now: now, calendar: .current) }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            WidgetHeader(service: .codex, plan: snapshot.accountPlan, refreshedAt: snapshot.refreshedAt,
                         resetCount: snapshot.availableResetCount, showsResetCount: true)
            QuotaDisplayRow(title: "5 小时限额", quota: snapshot.fiveHour, accent: WidgetService.codex.accent)
            QuotaDisplayRow(title: "每周限额", quota: snapshot.weekly, accent: WidgetService.codex.accent)
            Rectangle().fill(WidgetInk.line).frame(height: 0.5).padding(.top, 2)
            UsageChartHeading(title: "近 7 天用量 · Token", points: points).padding(.top, 2)
            UsageChart(points: points, accent: WidgetService.codex.accent).frame(maxHeight: .infinity)
        }
        .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 17)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .codex) }
    }
}

struct CodexFiveDayCard: View {
    let snapshot: PublicWidgetSnapshot
    let now: Date
    private var points: [WidgetUsageDay] { snapshot.daySeries(days: 5, now: now, calendar: .current) }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            WidgetHeader(service: .codex, plan: snapshot.accountPlan, refreshedAt: snapshot.refreshedAt,
                         resetCount: snapshot.availableResetCount, showsResetCount: true)
            HStack(alignment: .top, spacing: 18) {
                VStack(spacing: 6) {
                    CompactQuotaBlock(title: "5 小时限额", quota: snapshot.fiveHour)
                    CompactQuotaBlock(title: "每周限额", quota: snapshot.weekly)
                }.frame(width: 120)
                VStack(alignment: .leading, spacing: 6) {
                    Text("近 5 天 · Token").font(.system(size: 10, weight: .semibold)).foregroundStyle(WidgetInk.secondary)
                    UsageChart(points: points, accent: WidgetService.codex.accent, compact: true)
                        .frame(maxHeight: .infinity)
                }
            }.frame(maxHeight: .infinity)
        }
        .padding(14).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .codex) }
    }
}

struct CodexSquareCard: View {
    let snapshot: PublicWidgetSnapshot
    let now: Date

    private let service = WidgetService.codex

    var body: some View {
        let hasFiveHour = currentPercent(snapshot.fiveHour) != nil
        let hasWeekly = currentPercent(snapshot.weekly) != nil
        VStack(alignment: .leading, spacing: 7) {
            header
            if hasFiveHour && hasWeekly {
                compactQuota("5 小时剩余", quota: snapshot.fiveHour)
                compactQuota("每周剩余", quota: snapshot.weekly)
            } else if hasFiveHour {
                featuredQuota("5 小时剩余", quota: snapshot.fiveHour)
            } else if hasWeekly {
                featuredQuota("每周剩余", quota: snapshot.weekly)
            } else {
                let unavailable = snapshot.fiveHour.remainingPercent != nil ? snapshot.fiveHour : snapshot.weekly
                featuredQuota("剩余额度", quota: unavailable)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .foregroundStyle(WidgetInk.primary)
        .background { WidgetSurface(service: service) }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: service.symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(service.accent)
                .accessibilityHidden(true)
            Text(service.title).font(.system(size: 14, weight: .semibold))
                .fixedSize()
            Spacer(minLength: 3)
            if let plan = snapshot.accountPlan {
                Text(plan)
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(.white.opacity(0.07), in: Capsule())
                    .foregroundStyle(WidgetInk.secondary)
                    .accessibilityLabel("套餐 \(plan)")
                    .layoutPriority(1)
            }
        }
        .frame(height: 18)
    }

    private func compactQuota(_ title: String, quota: WidgetQuota) -> some View {
        let percent = currentPercent(quota)
        return VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(title).font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(WidgetInk.secondary)
                Spacer(minLength: 0)
                Text(WidgetText.percent(percent))
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
            battery(percent).frame(height: 10)
            resetLabel(quota)
        }
        .accessibilityElement(children: .combine)
    }

    private func featuredQuota(_ title: String, quota: WidgetQuota) -> some View {
        let percent = currentPercent(quota)
        return VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 11, weight: .semibold))
                .foregroundStyle(WidgetInk.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(percent.map { String(Int($0.rounded())) } ?? "—")
                    .font(.system(size: 37, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                if percent != nil {
                    Text("%").font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(WidgetInk.secondary)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(WidgetText.percent(percent))
            battery(percent)
            resetLabel(quota)
        }
        .accessibilityElement(children: .combine)
    }

    private func battery(_ percent: Double?) -> some View {
        let accent = percent.map { $0 <= 20 ? Color.red : service.accent } ?? WidgetInk.muted
        return QuotaSegments(percent: percent, accent: accent, count: 12)
            .accessibilityHidden(true)
    }

    private func currentPercent(_ quota: WidgetQuota) -> Double? {
        if let resetAt = quota.resetsAt, resetAt <= now { return nil }
        return quota.remainingPercent
    }

    private func resetLabel(_ quota: WidgetQuota) -> some View {
        Text(resetText(quota))
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(WidgetInk.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .monospacedDigit()
    }

    private func resetText(_ quota: WidgetQuota) -> String {
        guard quota.remainingPercent != nil else { return "额度未启用" }
        guard let resetAt = quota.resetsAt else { return WidgetText.reset(nil) }
        guard resetAt > now else { return "等待额度更新" }

        let calendar = Calendar.current
        let clock: Date.FormatStyle = .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)
        let day = clock.month().day()
        if calendar.isDate(resetAt, inSameDayAs: now) {
            return resetAt.formatted(clock) + " 重置"
        }
        let format = calendar.isDate(resetAt, equalTo: now, toGranularity: .year) ? day : day.year()
        return resetAt.formatted(format) + " 重置"
    }
}

struct CompactQuotaBlock: View {
    let title: String
    let quota: WidgetQuota
    var accent = WidgetService.codex.accent
    var usesSolidFill = false
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(title).font(.system(size: 9, weight: .medium)).foregroundStyle(WidgetInk.secondary)
                Spacer(minLength: 0)
                Text(WidgetText.percent(quota.remainingPercent)).font(.system(size: 16, weight: .semibold, design: .rounded))
                    .monospacedDigit().foregroundStyle(WidgetInk.primary)
            }
            QuotaSegments(percent: quota.remainingPercent, accent: accent, count: 12, usesSolidFill: usesSolidFill)
            Text(WidgetText.reset(quota.resetsAt)).font(.system(size: 7.5, weight: .medium))
                .foregroundStyle(WidgetInk.muted).monospacedDigit().lineLimit(1)
        }.accessibilityElement(children: .combine)
    }
}
