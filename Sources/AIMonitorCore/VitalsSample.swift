import Foundation

/// One immutable capture shared by the timeline entries until WidgetKit grants a reload.
public struct VitalsSample: Sendable {
    public static let widgetKind = "io.github.joepeng077.aimonitor.mac"
    public let vitals: MachineVitals
    public let refreshedAt: Date

    public init(vitals: MachineVitals, refreshedAt: Date) {
        self.vitals = vitals
        self.refreshedAt = refreshedAt
    }

    public static func read() -> Self {
        let vitals = MachineVitals.read()
        return Self(vitals: vitals, refreshedAt: .now)
    }

    public var nextRefresh: Date { refreshedAt.addingTimeInterval(DataFreshness.refreshInterval) }

    public var timelineDates: [Date] {
        guard WidgetDisplayValidation.date(refreshedAt) != nil else { return [] }
        return [refreshedAt, nextRefresh, refreshedAt.addingTimeInterval(DataFreshness.expiryInterval)]
            .compactMap(WidgetDisplayValidation.date)
    }

    public func presentation(at now: Date) -> (freshness: DataFreshness, display: VitalsDisplay) {
        let freshness = DataFreshness(refreshedAt: refreshedAt, now: now)
        return (freshness, (freshness.isUsable ? vitals : .unknown).display)
    }
}
