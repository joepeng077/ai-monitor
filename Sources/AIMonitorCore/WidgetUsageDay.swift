import Foundation

/// A display value for a calendar day. A missing value differs from measured zero.
public struct WidgetUsageDay: Sendable, Equatable {
    public let date: Date
    public let value: Double?

    public init(date: Date, value: Double?) {
        self.date = date
        self.value = WidgetDisplayValidation.date(date) == nil ? nil : WidgetDisplayValidation.nonnegative(value)
    }

    /// Returns the most recent complete days in the caller's calendar/time zone.
    /// The latest observation wins. Conflicting values at the same instant are unknown.
    public static func completeDays(
        _ points: [WidgetUsageDay],
        days: Int,
        now: Date,
        calendar: Calendar
    ) -> [WidgetUsageDay] {
        series(points, days: days, now: now, calendar: calendar, includesToday: false)
    }

    /// Includes the partial local day only up to and including the reference instant.
    public static func includingToday(
        _ points: [WidgetUsageDay],
        days: Int,
        now: Date,
        calendar: Calendar
    ) -> [WidgetUsageDay] {
        series(points, days: days, now: now, calendar: calendar, includesToday: true)
    }

    private static func series(
        _ points: [WidgetUsageDay],
        days: Int,
        now: Date,
        calendar: Calendar,
        includesToday: Bool
    ) -> [WidgetUsageDay] {
        guard (1...366).contains(days), WidgetDisplayValidation.date(now) != nil else { return [] }
        let today = calendar.startOfDay(for: now)
        guard WidgetDisplayValidation.date(today) != nil else { return [] }

        // Midnight can be skipped, repeated, or even followed by a skipped civil date.
        // Step just inside the previous day, then ask the calendar for its real start.
        var starts = includesToday ? [today] : []
        var earliest = today
        while starts.count < days {
            let previous = calendar.startOfDay(for: earliest.addingTimeInterval(-1))
            guard WidgetDisplayValidation.date(previous) != nil, previous < earliest else { return [] }
            starts.append(previous)
            earliest = previous
        }

        var latest: [Date: WidgetUsageDay] = [:]
        for point in points {
            guard WidgetDisplayValidation.date(point.date) != nil, point.date >= earliest,
                  includesToday ? point.date <= now : point.date < today else { continue }
            let day = calendar.startOfDay(for: point.date)
            guard let previous = latest[day], previous.date >= point.date else {
                latest[day] = point
                continue
            }
            if previous.date == point.date, previous.value != point.value {
                latest[day] = WidgetUsageDay(date: point.date, value: nil)
            }
        }
        return starts.reversed().map { day in
            WidgetUsageDay(date: day, value: latest[day]?.value)
        }
    }
}

/// Statistics for nonnegative observations. Missing samples never contribute a synthetic zero.
public enum UsageStatistics {
    public static func average(_ values: [Double?]) -> Double? {
        guard !values.isEmpty else { return nil }
        // An incremental mean stays finite even when the corresponding sum would overflow.
        var mean = 0.0
        for (index, sample) in values.enumerated() {
            guard let value = WidgetDisplayValidation.nonnegative(sample) else { return nil }
            mean += (value - mean) / Double(index + 1)
        }
        return mean
    }

    public static func total(_ values: [Double?]) -> Double? {
        guard !values.isEmpty else { return nil }
        var sum = 0.0
        for sample in values {
            guard let value = WidgetDisplayValidation.nonnegative(sample) else { return nil }
            sum += value
            guard sum.isFinite else { return nil }
        }
        return sum
    }

    /// Normalize before scaling by a view dimension, so extreme inputs do not overflow geometry.
    public static func fraction(_ value: Double?, of maximum: Double) -> Double? {
        guard let value = WidgetDisplayValidation.nonnegative(value),
              maximum.isFinite, maximum > 0, value <= maximum else { return nil }
        return value / maximum
    }
}
