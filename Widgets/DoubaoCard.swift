import SwiftUI
import WidgetKit

struct DoubaoCard: View {
    let snapshot: WidgetPresentation
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family == .systemSmall {
            DoubaoSquareCard(snapshot: snapshot)
        } else {
            DoubaoBarCard(snapshot: snapshot)
        }
    }
}

struct DoubaoBarCard: View {
    let snapshot: WidgetPresentation

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            WidgetHeader(service: .doubao, snapshot: snapshot)
            HStack(spacing: 12) {
                CompactQuotaBlock(title: "每月剩余", quota: snapshot.doubaoMonthly,
                                  accent: WidgetService.doubao.accent, usesSolidFill: true, featured: true)
                    .frame(width: 120)
                Rectangle().fill(WidgetInk.line).frame(width: 0.5)
                VStack(alignment: .leading, spacing: 6) {
                    Text("近 5 天 · 月额度已用")
                        .font(.system(size: 10, weight: .semibold)).foregroundStyle(WidgetInk.secondary)
                    UsageChart(points: snapshot.points(.doubao, days: 5), accent: WidgetService.doubao.accent,
                               unit: .percent, compact: true, usesSolidFill: true)
                }
            }
        }
        .padding(14).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .doubao) }
    }
}

struct DoubaoSquareCard: View {
    let snapshot: WidgetPresentation

    var body: some View {
        VStack(spacing: 9) {
            WidgetHeader(service: .doubao, snapshot: snapshot, compact: true)
            CompactQuotaBlock(title: "每月剩余", quota: snapshot.doubaoMonthly,
                              accent: WidgetService.doubao.accent, usesSolidFill: true, featured: true)
        }
        .padding(13).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .doubao) }
    }
}
