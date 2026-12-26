import SwiftUI
import WidgetKit

@MainActor
private final class MenuModel: ObservableObject {
    @Published private(set) var sample: VitalsSample?
    @Published private(set) var phase: RefreshPhase = .idle
    @Published var request: UUID?

    func load() async {
        let manual = request != nil
        phase = .refreshing
        let result = await Task.detached(priority: .userInitiated) { VitalsSample.read() }.value
        guard !Task.isCancelled else { return }
        sample = result
        if manual {
            WidgetCenter.shared.reloadTimelines(ofKind: VitalsSample.widgetKind)
            phase = .refreshed
            try? await Task.sleep(for: .seconds(2))
        }
        if !Task.isCancelled { phase = .idle }
    }
}

struct MonitorMenu: View {
    @StateObject private var model = MenuModel()

    var body: some View {
        // Update age while the panel is visible. Sample only on open or by request.
        TimelineView(.periodic(from: model.sample?.refreshedAt ?? .now, by: 60)) { _ in
            MonitorPanel(sample: model.sample, now: .now, phase: model.phase) {
                model.request = UUID()
            } quit: {
                NSApplication.shared.terminate(nil)
            }
        }
        .task(id: model.request) { await model.load() }
        .onDisappear { model.request = nil }
    }
}

/// The same stateless panel is used for offscreen checks with synthetic samples.
struct MonitorPanel: View {
    let sample: VitalsSample?
    let now: Date
    let phase: RefreshPhase
    let refresh: () -> Void
    let quit: () -> Void

    private let providers: [(source: MonitorSource, symbol: String)] = [
        (.codex, "terminal"), (.claude, "sparkles"), (.workBuddy, "rectangle.3.group")
    ]

    var body: some View {
        let presentation = sample?.presentation(at: now)
        VStack(spacing: 0) {
            MonitorMenuHeader(freshness: presentation?.freshness)
            Divider()
            SystemSummaryStrip(display: presentation?.display ?? MachineVitals.unknown.display)
            Divider()
            ForEach(providers, id: \.source) { provider in
                ProviderStatusRow(
                    display: MonitorSnapshot.notConfigured(provider.source).presentation(at: now),
                    systemImage: provider.symbol
                )
                if provider.source != providers.last?.source {
                    Divider().padding(.leading, 42)
                }
            }
            Divider()
            MonitorMenuFooter(phase: phase, refresh: refresh, quit: quit)
        }
        .frame(width: 336)
    }
}
