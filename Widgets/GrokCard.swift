import SwiftUI

struct GrokCard: View {
    let snapshot: WidgetPresentation

    private var quotaTitle: String {
        switch snapshot.grokScope {
        case .shared: "共享周额度剩余"
        case .standalone: "独立周额度剩余"
        case nil: "每周额度剩余"
        }
    }

    var body: some View {
        VStack(spacing: 9) {
            WidgetHeader(service: .grok, snapshot: snapshot, compact: true)
            CompactQuotaBlock(title: quotaTitle, quota: snapshot.grokWeekly,
                              accent: WidgetService.grok.accent, featured: true)
        }
        .padding(13).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .grok) }
    }
}
