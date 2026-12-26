import Foundation

public struct CreditDisplayData: Sendable, Equatable {
    public let remaining: Double?
    public let used: Double?
    public let total: Double?
    public let nextCycle: Date?
    public let dailyCosts: [WidgetUsageDay]
    public let models: [WidgetModelUsage]

    public init(
        remaining: Double? = nil,
        used: Double? = nil,
        total: Double? = nil,
        nextCycle: Date? = nil,
        dailyCosts: [WidgetUsageDay] = [],
        models: [WidgetModelUsage] = []
    ) {
        let cycle = WidgetDisplayValidation.date(nextCycle)
        let limit = WidgetDisplayValidation.nonnegative(total)
        let validCycle = nextCycle == nil || cycle != nil
        func amount(_ value: Double?) -> Double? {
            guard validCycle, let value = WidgetDisplayValidation.nonnegative(value),
                  limit.map({ value <= $0 }) ?? true else { return nil }
            return value
        }
        self.remaining = amount(remaining)
        self.used = amount(used)
        self.total = validCycle ? limit : nil
        self.nextCycle = cycle
        self.dailyCosts = dailyCosts
        self.models = models
    }

    public var quota: WidgetQuota {
        guard let remaining, let total, total > 0 else { return WidgetQuota(resetsAt: nextCycle) }
        let ratio = remaining / total * 100
        guard ratio != 0 || remaining == 0 else { return WidgetQuota(resetsAt: nextCycle) }
        return WidgetQuota(remainingPercent: ratio, resetsAt: nextCycle)
    }

    /// Completed historical costs can still be shown across a cycle boundary.
    func current(at now: Date) -> Self {
        guard WidgetDisplayValidation.date(now) != nil, nextCycle.map({ $0 > now }) ?? true else {
            return Self(nextCycle: nextCycle, dailyCosts: dailyCosts, models: models)
        }
        return self
    }
}
