import Foundation

public enum MonitorSource: String, Codable, CaseIterable, Sendable {
    case codex
    case claude
    case workBuddy
    case mac

    public var displayName: String {
        switch self {
        case .codex: "Codex"
        case .claude: "Claude"
        case .workBuddy: "WorkBuddy"
        case .mac: "Mac 状态"
        }
    }
}

public enum MonitorAvailability: String, Codable, Sendable {
    case ready
    case notConfigured
    case unavailable
}

/// Display-only values. There is no reader or persistent cache in the public app.
public struct MonitorSnapshot: Codable, Sendable, Equatable {
    public let source: MonitorSource
    public let availability: MonitorAvailability
    /// Optional display text. Only a ready account source may carry a plan.
    public let accountPlan: String?
    public let primaryValue: String
    public let detail: String
    /// Nil only for rejected input. No fabricated timestamp or stale text survives.
    public let refreshedAt: Date?

    private static let disabled = "未启用"
    private static func disabledDetail(for source: MonitorSource) -> String {
        source == .mac ? "未采集本机数据" : "账户自动读取已关闭"
    }

    private init(rejected source: MonitorSource) {
        self.source = source
        availability = .unavailable
        accountPlan = nil
        primaryValue = "未知"
        detail = "数据无效"
        refreshedAt = nil
    }

    public init(
        source: MonitorSource,
        availability: MonitorAvailability,
        accountPlan: String? = nil,
        primaryValue: String,
        detail: String,
        refreshedAt: Date = .now
    ) {
        guard let primary = WidgetDisplayValidation.text(primaryValue, maximumLength: 80),
              let detail = WidgetDisplayValidation.text(detail, maximumLength: 160),
              let date = WidgetDisplayValidation.date(refreshedAt)
        else {
            self = Self(rejected: source)
            return
        }

        self.source = source
        self.availability = availability
        self.refreshedAt = date
        self.accountPlan = availability == .ready && source != .mac
            ? WidgetDisplayValidation.text(accountPlan, maximumLength: 40) : nil
        switch availability {
        case .ready:
            self.primaryValue = primary
            self.detail = detail
        case .notConfigured:
            self.primaryValue = Self.disabled
            self.detail = Self.disabledDetail(for: source)
        case .unavailable:
            self.primaryValue = "未知"
            self.detail = "暂无可用数据"
        }
    }

    /// Source-compatible bridge for snapshots created by AI Monitor 1.1.0.
    @available(*, deprecated, renamed: "init(source:availability:accountPlan:primaryValue:detail:refreshedAt:)")
    public init(
        source: MonitorSource,
        availability: MonitorAvailability,
        planLabel: String?,
        primaryValue: String,
        detail: String,
        refreshedAt: Date = .now
    ) {
        self.init(
            source: source,
            availability: availability,
            accountPlan: planLabel,
            primaryValue: primaryValue,
            detail: detail,
            refreshedAt: refreshedAt
        )
    }

    /// Compatibility accessor for integrations compiled against AI Monitor 1.1.0.
    @available(*, deprecated, renamed: "accountPlan")
    public var planLabel: String? { accountPlan }

    public static func notConfigured(_ source: MonitorSource) -> MonitorSnapshot {
        MonitorSnapshot(
            source: source,
            availability: .notConfigured,
            primaryValue: disabled,
            detail: disabledDetail(for: source)
        )
    }

    /// Recover a single expected row from already supplied JSON. A decode error
    /// or wrong source must never display another provider's values in that row.
    public static func recover(_ data: Data?, for source: MonitorSource) -> MonitorSnapshot {
        guard let data, let snapshot = try? JSONDecoder().decode(Self.self, from: data),
              snapshot.source == source else { return Self(rejected: source) }
        return snapshot
    }

    public func presentation(at now: Date) -> MonitorPresentation {
        MonitorPresentation(snapshot: self, now: now)
    }

    private enum CodingKeys: String, CodingKey {
        case source
        case availability
        case accountPlan
        case planLabel
        case primaryValue
        case detail
        case refreshedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // A present current key wins even if null or malformed. A malformed
        // optional legacy field must not discard otherwise valid current data.
        let planKey: CodingKeys = container.contains(.accountPlan) ? .accountPlan : .planLabel
        self.init(
            source: try container.decode(MonitorSource.self, forKey: .source),
            availability: try container.decode(MonitorAvailability.self, forKey: .availability),
            accountPlan: try? container.decode(String.self, forKey: planKey),
            primaryValue: try container.decode(String.self, forKey: .primaryValue),
            detail: try container.decode(String.self, forKey: .detail),
            refreshedAt: try container.decode(Date.self, forKey: .refreshedAt)
        )
    }

    public func encode(to encoder: Encoder) throws {
        guard let refreshedAt else {
            throw EncodingError.invalidValue(self, .init(
                codingPath: encoder.codingPath, debugDescription: "Rejected display snapshot"
            ))
        }
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(source, forKey: .source)
        try container.encode(availability, forKey: .availability)
        try container.encodeIfPresent(accountPlan, forKey: .accountPlan)
        try container.encode(primaryValue, forKey: .primaryValue)
        try container.encode(detail, forKey: .detail)
        try container.encode(refreshedAt, forKey: .refreshedAt)
    }
}

/// Derive visible and spoken text together, using one clock and source.
public struct MonitorPresentation: Equatable, Sendable {
    public let source: MonitorSource
    public let statusText: String
    public let detailText: String
    public let freshnessText: String?
    public let accessibilityLabel: String

    fileprivate init(snapshot: MonitorSnapshot, now: Date) {
        source = snapshot.source
        var spoken = [source.displayName]
        if snapshot.availability == .ready {
            let age = DataFreshness(refreshedAt: snapshot.refreshedAt, now: now)
            if age.isUsable {
                statusText = snapshot.accountPlan ?? snapshot.primaryValue
                detailText = snapshot.accountPlan == nil
                    ? snapshot.detail : "\(snapshot.primaryValue) · \(snapshot.detail)"
                freshnessText = age.summary
                if let plan = snapshot.accountPlan { spoken.append("套餐 \(plan)") }
                spoken += [snapshot.primaryValue, snapshot.detail, age.summary]
            } else {
                statusText = "未知"
                detailText = age.summary
                freshnessText = nil
                spoken += [statusText, detailText]
            }
        } else {
            statusText = snapshot.primaryValue
            detailText = snapshot.detail
            freshnessText = nil
            spoken += [statusText, detailText]
        }
        accessibilityLabel = spoken.joined(separator: "，")
    }
}
