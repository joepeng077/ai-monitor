import Foundation

/// Display age is always measured against the entry's clock, never a second Date.now.
public struct DataFreshness: Equatable, Sendable {
    public enum State: Equatable, Sendable {
        case missing, invalidClock, fresh, aging, expired
    }

    public static let refreshInterval: TimeInterval = 5 * 60
    public static let expiryInterval: TimeInterval = 15 * 60
    public let state: State
    public let updatedTime: String?

    static let invalid = DataFreshness()
    private init() {
        state = .invalidClock
        updatedTime = nil
    }

    public init(refreshedAt: Date?, now: Date, calendar: Calendar = .current) {
        guard let refreshedAt else {
            state = .missing
            updatedTime = nil
            return
        }
        guard WidgetDisplayValidation.date(refreshedAt) != nil, WidgetDisplayValidation.date(now) != nil,
              refreshedAt <= now else {
            self = .invalid
            return
        }
        let age = now.timeIntervalSince(refreshedAt)
        state = age >= Self.expiryInterval ? .expired : age >= Self.refreshInterval ? .aging : .fresh
        updatedTime = DisplayTime.timestamp(refreshedAt, relativeTo: now, calendar: calendar)
    }

    public var isUsable: Bool { state == .fresh || state == .aging }

    public var label: String {
        switch state {
        case .missing: "时间未知"
        case .invalidClock: "时间异常"
        case .fresh: "已更新"
        case .aging: "待刷新"
        case .expired: "已过期"
        }
    }

    public var summary: String {
        updatedTime.map { "\(label) · \($0)" } ?? label
    }
}

enum DisplayTime {
    /// The caller supplies both the calendar and its zone, including for the clock digits.
    static func timestamp(_ date: Date, relativeTo now: Date, calendar: Calendar) -> String {
        let digits = Date.VerbatimFormatStyle(
            format: "\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)",
            locale: Locale(identifier: "en_US_POSIX"), timeZone: calendar.timeZone, calendar: calendar
        )
        let clock = date.formatted(digits)
        if calendar.isDate(date, inSameDayAs: now) { return clock }
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        let prefix = calendar.isDate(date, equalTo: now, toGranularity: .year)
            ? "" : "\(calendar.component(.year, from: date))/"
        return "\(prefix)\(month)/\(day) \(clock)"
    }

    /// Round up to a whole minute; longer intervals show two significant units.
    static func countdown(until end: Date, now: Date) -> String? {
        guard WidgetDisplayValidation.date(end) != nil, WidgetDisplayValidation.date(now) != nil,
              end > now else { return nil }
        let seconds = end.timeIntervalSince(now)
        if seconds < 60 { return "不足1分钟" }
        let minutes = Int(ceil(seconds / 60))
        let hours = minutes / 60
        if hours >= 24 {
            let roundedHours = (minutes + 59) / 60
            let remainder = roundedHours % 24
            return "\(roundedHours / 24)天" + (remainder == 0 ? "" : "\(remainder)小时")
        }
        let remainder = minutes % 60
        return (hours == 0 ? "" : "\(hours)小时") + (remainder == 0 ? "" : "\(remainder)分")
    }
}
