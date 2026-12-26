import SwiftUI
import WidgetKit

struct CodexFamilyCard: View {
    @Environment(\.widgetFamily) private var family
    let snapshot: WidgetPresentation

    var body: some View {
        if family == .systemMedium {
            CodexFiveDayCard(snapshot: snapshot)
        } else {
            CodexOverviewCard(snapshot: snapshot)
        }
    }
}

struct CodexOverviewCard: View {
    let snapshot: WidgetPresentation
    var body: some View {
        UsageOverviewCard(snapshot: snapshot, service: .codex)
    }
}

struct CodexFiveDayCard: View {
    let snapshot: WidgetPresentation

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            WidgetHeader(service: .codex, snapshot: snapshot, showsResetCount: true)
            HStack(alignment: .top, spacing: 18) {
                VStack(spacing: 6) {
                    CompactQuotaBlock(title: "5 小时剩余", quota: snapshot.fiveHour)
                    CompactQuotaBlock(title: "每周剩余", quota: snapshot.weekly)
                }.frame(width: 120)
                VStack(alignment: .leading, spacing: 6) {
                    Text("近 5 天 · Token").font(.system(size: 10, weight: .semibold)).foregroundStyle(WidgetInk.secondary)
                    UsageChart(points: snapshot.points(.tokens, days: 5), accent: WidgetService.codex.accent, compact: true)
                }
            }.frame(maxHeight: .infinity)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .codex) }
    }
}

struct CodexSquareCard: View {
    let snapshot: WidgetPresentation
    var body: some View {
        DualWindowSquare(snapshot: snapshot, service: .codex)
            .background { WidgetSurface(service: .codex) }
    }
}
