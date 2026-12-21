import SwiftUI

struct ClaudeSmallCard: View {
    let snapshot: PublicWidgetSnapshot
    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: "sparkle").foregroundStyle(WidgetService.claude.accent).accessibilityHidden(true)
                Text("Claude").font(.system(size: 12, weight: .semibold))
                Spacer(minLength: 0)
                Text(snapshot.refreshedAt == nil ? "未启用" : "已更新")
                    .font(.system(size: 7)).foregroundStyle(WidgetInk.muted)
            }.frame(height: 17)
            SmallQuotaPanel(title: "5 小时", quota: snapshot.fiveHour, accent: Color(red: 0.96, green: 0.51, blue: 0.65))
            SmallQuotaPanel(title: "每周", quota: snapshot.weekly, accent: Color(red: 0.52, green: 0.82, blue: 0.32))
        }
        .padding(10).frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(WidgetInk.primary).background { WidgetSurface(service: .claudeSmall) }
    }
}

struct SmallQuotaPanel: View {
    let title: String
    let quota: WidgetQuota
    let accent: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(WidgetText.percent(quota.remainingPercent)).font(.system(size: 21, weight: .semibold, design: .rounded)).monospacedDigit()
                Spacer(minLength: 3)
                Text(title).font(.system(size: 8, weight: .semibold)).foregroundStyle(WidgetInk.secondary)
            }
            GeometryReader { geometry in
                Capsule().fill(accent.opacity(0.12))
                    .overlay(alignment: .leading) {
                        if let value = quota.remainingPercent {
                            Capsule().fill(accent).frame(width: geometry.size.width * value / 100)
                        }
                    }
            }.frame(height: 5).accessibilityHidden(true)
            Text(WidgetText.reset(quota.resetsAt)).font(.system(size: 7.5)).foregroundStyle(WidgetInk.muted).lineLimit(1)
        }
        .padding(.horizontal, 7).padding(.vertical, 5)
        .background(Color(red: 0.025, green: 0.095, blue: 0.13), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }
}

struct ClaudeDualCard: View {
    let snapshot: PublicWidgetSnapshot
    var body: some View {
        VStack(spacing: 8) {
            WidgetHeader(service: .claude, plan: snapshot.accountPlan, refreshedAt: snapshot.refreshedAt)
            QuotaDisplayRow(title: "5 小时限额", quota: snapshot.fiveHour, accent: WidgetService.claude.accent)
            QuotaDisplayRow(title: "每周限额", quota: snapshot.weekly, accent: WidgetService.claude.accent)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .claude) }
    }
}

struct ClaudeOverviewCard: View {
    let snapshot: PublicWidgetSnapshot
    let now: Date
    private var points: [WidgetUsageDay] { snapshot.daySeries(days: 7, now: now, calendar: .current) }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            WidgetHeader(service: .claude, plan: snapshot.accountPlan, refreshedAt: snapshot.refreshedAt,
                         resetCount: snapshot.availableResetCount, showsResetCount: true)
            QuotaDisplayRow(title: "5 小时限额", quota: snapshot.fiveHour, accent: WidgetService.claude.accent)
            QuotaDisplayRow(title: "每周限额", quota: snapshot.weekly, accent: WidgetService.claude.accent)
            FableQuotaLine(quota: snapshot.fable)
            UsageChartHeading(title: "近 7 天用量 · Token", points: points).padding(.top, 8)
            UsageChart(points: points, accent: WidgetService.claude.accent)
                .frame(maxHeight: .infinity)
        }
        .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 17)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .claude) }
    }
}

struct FableQuotaLine: View {
    let quota: WidgetQuota
    var body: some View {
        HStack(spacing: 5) {
            Text("Fable 专属").font(.system(size: 9.5, weight: .semibold)).foregroundStyle(WidgetInk.secondary)
            Text(WidgetText.percent(quota.remainingPercent)).font(.system(size: 11, weight: .semibold))
                .foregroundStyle(quota.remainingPercent == nil ? WidgetInk.muted : WidgetService.claude.accent)
            Spacer(minLength: 2)
            Text(WidgetText.reset(quota.resetsAt)).font(.system(size: 8.5)).foregroundStyle(WidgetInk.muted).lineLimit(1)
        }.frame(height: 17).accessibilityElement(children: .combine)
    }
}

struct ClaudeSquareCard: View {
    let snapshot: PublicWidgetSnapshot
    let now: Date

    private static let cream = Color(red: 0.98, green: 0.95, blue: 0.91)
    private static let gold = Color(red: 0.98, green: 0.69, blue: 0.32)
    private static let warning = Color(red: 1.00, green: 0.40, blue: 0.37)

    private var windows: [(id: String, title: String, quota: WidgetQuota)] {
        [("fiveHour", "5 小时剩余", snapshot.fiveHour), ("weekly", "每周剩余", snapshot.weekly)]
            .filter { $0.quota.remainingPercent != nil || $0.quota.resetsAt != nil }
    }

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 154
            let windows = windows
            VStack(alignment: .leading, spacing: 0) {
                header(compact: compact)
                if windows.isEmpty {
                    Spacer(minLength: 4)
                    Text("额度未启用")
                        .font(.system(size: 15, weight: .semibold))
                    Spacer(minLength: 4)
                } else {
                    ForEach(windows, id: \.id) { window in
                        Spacer(minLength: compact ? 3 : 5)
                        quota(window.title, quota: window.quota, single: windows.count == 1, compact: compact)
                    }
                    if windows.count == 1 { Spacer(minLength: 0) }
                }
            }
            .padding(.horizontal, compact ? 12 : 15)
            .padding(.vertical, compact ? 10 : 13)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .foregroundStyle(Self.cream)
        }
    }

    private func header(compact: Bool) -> some View {
        HStack(spacing: compact ? 3 : 5) {
            Image(systemName: WidgetService.claude.symbol)
                .font(.system(size: compact ? 14 : 15, weight: .semibold))
                .foregroundStyle(WidgetService.claude.accent)
                .frame(width: 20, height: 20)
                .accessibilityHidden(true)
            Text("Claude")
                .font(.system(size: compact ? 13 : 14, weight: .semibold))
                .fixedSize()
            Spacer(minLength: 0)
            Text(snapshot.accountPlan ?? "未启用")
                .font(.system(size: compact ? 9 : 10, weight: .medium, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(Self.cream.opacity(0.69))
                .padding(.horizontal, compact ? 3 : 5)
                .frame(height: 17)
                .background(Self.cream.opacity(0.075), in: Capsule())
        }
        .frame(height: 20)
    }

    private func currentPercent(_ quota: WidgetQuota) -> Double? {
        if let resetAt = quota.resetsAt, resetAt <= now { return nil }
        return quota.remainingPercent
    }

    private func quota(_ title: String, quota: WidgetQuota, single: Bool, compact: Bool) -> some View {
        let percent = currentPercent(quota)
        let label = Text(title)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(Self.cream.opacity(0.69))
            .lineLimit(1)
        return VStack(alignment: .leading, spacing: compact ? 2 : 3) {
            if single {
                label
                Text(WidgetText.percent(percent))
                    .font(.system(size: compact ? 33 : 38, weight: .semibold, design: .rounded))
                    .tracking(-1)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    label
                    Spacer(minLength: 0)
                    Text(WidgetText.percent(percent))
                        .font(.system(size: compact ? 17 : 19, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .fixedSize()
                }
            }
            battery(percent).frame(height: single ? 13 : 10)
            Text(resetText(quota))
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(Self.cream.opacity(0.69))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .accessibilityElement(children: .combine)
    }

    private func battery(_ percent: Double?) -> some View {
        let tint: Color = percent.map { $0 < 20 ? Self.warning : ($0 < 40 ? Self.gold : WidgetService.claude.accent) }
            ?? WidgetInk.muted
        return QuotaSegments(percent: percent, accent: tint, count: 12)
            .accessibilityHidden(true)
    }

    private func resetText(_ quota: WidgetQuota) -> String {
        guard let resetAt = quota.resetsAt else {
            return quota.remainingPercent == nil ? "额度未启用" : "暂无重置时间"
        }
        guard resetAt > now else { return "等待额度更新" }
        let calendar = Calendar.current
        let clock: Date.FormatStyle = .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)
        if calendar.isDate(resetAt, inSameDayAs: now) { return resetAt.formatted(clock) + " 重置" }
        return resetAt.formatted(clock.month().day()) + " 重置"
    }
}

struct ClaudeSquareBackground: View {
    var body: some View {
        LinearGradient(colors: [
            Color(red: 0.16, green: 0.128, blue: 0.11),
            Color(red: 0.105, green: 0.096, blue: 0.088),
            Color(red: 0.085, green: 0.078, blue: 0.074)
        ], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
