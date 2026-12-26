import Foundation

/// An independent quota window. An explicitly corrupt expiry invalidates the reading.
public struct WidgetQuota: Sendable, Equatable {
    public let remainingPercent: Double?
    public let resetsAt: Date?

    public init(remainingPercent: Double? = nil, resetsAt: Date? = nil) {
        self.resetsAt = WidgetDisplayValidation.date(resetsAt)
        self.remainingPercent = resetsAt != nil && self.resetsAt == nil
            ? nil : WidgetDisplayValidation.percent(remainingPercent)
    }

    public func presentation(at now: Date, calendar: Calendar = .current) -> QuotaPresentation {
        QuotaPresentation(self, now: now, calendar: calendar)
    }
}

public enum QuotaLevel: Sendable, Equatable {
    case unknown, critical, low, normal

    public init(remainingPercent: Double?) {
        guard let value = WidgetDisplayValidation.percent(remainingPercent) else {
            self = .unknown
            return
        }
        self = value < 20 ? .critical : value < 40 ? .low : .normal
    }

    public var label: String {
        switch self {
        case .unknown: "未知"
        case .critical: "紧张"
        case .low: "偏低"
        case .normal: "正常"
        }
    }
}

/// Widgets receive only the evaluated percentage. No view can accidentally draw a stale bar.
public struct QuotaPresentation: Sendable, Equatable {
    public let remainingPercent: Double?
    public let isExpired: Bool
    public let resetTime: String?
    public let countdown: String?

    fileprivate init(_ quota: WidgetQuota, now: Date, calendar: Calendar) {
        let validClock = WidgetDisplayValidation.date(now) != nil
        isExpired = validClock && quota.resetsAt.map { $0 <= now } == true
        remainingPercent = validClock && !isExpired ? quota.remainingPercent : nil
        if validClock, let reset = quota.resetsAt, reset > now {
            resetTime = DisplayTime.timestamp(reset, relativeTo: now, calendar: calendar)
            countdown = DisplayTime.countdown(until: reset, now: now)
        } else {
            resetTime = nil
            countdown = nil
        }
    }

    public var level: QuotaLevel { QuotaLevel(remainingPercent: remainingPercent) }
    public var percentText: String { DisplayFormat.percent(remainingPercent) }
    public var hasWindow: Bool { remainingPercent != nil || resetTime != nil || isExpired }

    public var resetShort: String {
        if isExpired { return "已到重置时间，待更新" }
        guard let countdown else { return "重置时间未知" }
        return "\(countdown)后重置"
    }

    public var resetText: String {
        guard let resetTime, let countdown else { return resetShort }
        return "\(resetTime) 重置 · 还剩\(countdown)"
    }

    public var accessibilityValue: String {
        if !hasWindow { return "剩余额度未知" }
        let amount = remainingPercent == nil ? "剩余额度未知" :
            "剩余\(DisplayFormat.spoken(percentText))，\(level.label)"
        return "\(amount)，\(resetText)"
    }

    public func segmentFill(index: Int, count: Int) -> Double? {
        guard let remainingPercent, index >= 0, index < count else { return nil }
        return min(1, max(0, remainingPercent / 100 * Double(count) - Double(index)))
    }
}
