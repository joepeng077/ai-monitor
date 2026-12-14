import Foundation

/// Display-only input to the public widget layouts. Production widgets use `.empty`.
/// This is not an importer, cache, account reader, or network response schema.
public struct PublicWidgetSnapshot: Sendable, Equatable {
    public let accountPlan: String?
    public let refreshedAt: Date?
    public let fiveHour: WidgetQuota
    public let weekly: WidgetQuota
    public let fable: WidgetQuota
    public let availableResetCount: Int?
    public let dailyUsage: [WidgetUsageDay]
    public let deepSeek: DeepSeekDisplayData?
    public let credits: CreditDisplayData?
    public let geminiFiveHour: WidgetQuota
    public let geminiWeekly: WidgetQuota
    public let geminiAccountPlan: String?
    public let geminiUsageDays: [WidgetUsageDay]
    public let grokWeekly: WidgetQuota
    /// Either "shared" or "standalone" when the quota scope is known.
    public let grokQuotaScope: String?
    /// 豆包工作 monthly quota window.
    public let doubaoMonthly: WidgetQuota
    public let doubaoAccountPlan: String?
    /// Month-to-date used percentage observed for each day, 0...100.
    public let doubaoUsedDays: [WidgetUsageDay]

    public static let empty = PublicWidgetSnapshot()

    public init(
        accountPlan: String? = nil,
        refreshedAt: Date? = nil,
        fiveHour: WidgetQuota = WidgetQuota(),
        weekly: WidgetQuota = WidgetQuota(),
        fable: WidgetQuota = WidgetQuota(),
        availableResetCount: Int? = nil,
        dailyUsage: [WidgetUsageDay] = [],
        deepSeek: DeepSeekDisplayData? = nil,
        credits: CreditDisplayData? = nil,
        geminiFiveHour: WidgetQuota = WidgetQuota(),
        geminiWeekly: WidgetQuota = WidgetQuota(),
        geminiAccountPlan: String? = nil,
        geminiUsageDays: [WidgetUsageDay] = [],
        grokWeekly: WidgetQuota = WidgetQuota(),
        grokQuotaScope: String? = nil,
        doubaoMonthly: WidgetQuota = WidgetQuota(),
        doubaoAccountPlan: String? = nil,
        doubaoUsedDays: [WidgetUsageDay] = []
    ) {
        self.accountPlan = WidgetDisplayValidation.text(accountPlan, maximumLength: 40)
        self.refreshedAt = refreshedAt
        self.fiveHour = fiveHour
        self.weekly = weekly
        self.fable = fable
        self.availableResetCount = availableResetCount.flatMap { $0 >= 0 ? $0 : nil }
        self.dailyUsage = dailyUsage
        self.deepSeek = deepSeek
        self.credits = credits
        self.geminiFiveHour = geminiFiveHour
        self.geminiWeekly = geminiWeekly
        self.geminiAccountPlan = WidgetDisplayValidation.text(geminiAccountPlan, maximumLength: 40)
        self.geminiUsageDays = geminiUsageDays
        self.grokWeekly = grokWeekly
        self.doubaoMonthly = doubaoMonthly
        self.doubaoAccountPlan = WidgetDisplayValidation.text(doubaoAccountPlan, maximumLength: 40)
        self.doubaoUsedDays = doubaoUsedDays.filter { ($0.value ?? 0) <= 100 }
        switch grokQuotaScope {
        case "shared", "standalone":
            self.grokQuotaScope = grokQuotaScope
        default:
            self.grokQuotaScope = nil
        }
    }

    public func daySeries(days: Int, now: Date, calendar: Calendar) -> [WidgetUsageDay] {
        WidgetUsageDay.completeDays(dailyUsage, days: days, now: now, calendar: calendar)
    }
}
