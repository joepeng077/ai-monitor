import SwiftUI

struct ClaudeSmallCard: View {
    let snapshot: WidgetPresentation

    var body: some View {
        VStack(spacing: 5) {
            WidgetHeader(service: .claude, snapshot: snapshot, compact: true)
            panel("5 小时", quota: snapshot.fiveHour, accent: Color(red: 0.96, green: 0.51, blue: 0.65))
            panel("每周", quota: snapshot.weekly, accent: Color(red: 0.52, green: 0.82, blue: 0.32))
        }
        .padding(10).frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(WidgetInk.primary).background { WidgetSurface(service: .claudeSmall) }
    }

    private func panel(_ title: String, quota: QuotaPresentation, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline) {
                Text(quota.percentText).font(.system(size: 18, weight: .semibold, design: .rounded)).monospacedDigit()
                Spacer(minLength: 3)
                Text(title + " · " + quota.level.label).font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(WidgetInk.secondary)
            }
            GeometryReader { geometry in
                Capsule().fill(accent.opacity(0.12))
                    .overlay(alignment: .leading) {
                        if let value = quota.remainingPercent {
                            Capsule().fill(quota.tint(accent)).frame(width: geometry.size.width * (value / 100))
                        }
                    }
            }.frame(height: 4)
            Text(quota.resetShort).font(.system(size: 9)).foregroundStyle(WidgetInk.secondary)
        }
        .lineLimit(1).minimumScaleFactor(0.8)
        .padding(.horizontal, 7).padding(.vertical, 4)
        .background(Color(red: 0.025, green: 0.095, blue: 0.13), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(quota.accessibilityValue)
    }
}

struct ClaudeDualCard: View {
    let snapshot: WidgetPresentation

    var body: some View {
        VStack(spacing: 7) {
            WidgetHeader(service: .claude, snapshot: snapshot)
            QuotaDisplayRow(title: "5 小时剩余", quota: snapshot.fiveHour, accent: WidgetService.claude.accent)
            QuotaDisplayRow(title: "每周剩余", quota: snapshot.weekly, accent: WidgetService.claude.accent)
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .claude) }
    }
}

struct ClaudeOverviewCard: View {
    let snapshot: WidgetPresentation
    var body: some View {
        UsageOverviewCard(snapshot: snapshot, service: .claude)
    }
}

struct ClaudeSquareCard: View {
    let snapshot: WidgetPresentation
    var body: some View {
        DualWindowSquare(snapshot: snapshot, service: .claude)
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
