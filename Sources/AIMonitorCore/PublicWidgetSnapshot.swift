import Foundation

/// Display-only input to the public widget layouts. Production widgets use `.empty`.
/// This is not an importer, cache, account reader, or network response schema.
public struct PublicWidgetSnapshot: Sendable, Equatable {
    public let accountPlan: String?
    public let refreshedAt: Date?
    fileprivate let invalidTimestamp: Bool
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
    public enum Scope: String, Sendable { case shared, standalone }
    public let grokScope: Scope?
    public var grokQuotaScope: String? { grokScope?.rawValue }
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
        self.refreshedAt = WidgetDisplayValidation.date(refreshedAt)
        self.invalidTimestamp = refreshedAt != nil && self.refreshedAt == nil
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
        // A newer invalid observation must not bring back yesterday's or an earlier value.
        self.doubaoUsedDays = doubaoUsedDays.map {
            WidgetUsageDay(date: $0.date, value: WidgetDisplayValidation.percent($0.value))
        }
        self.grokScope = grokQuotaScope.flatMap(Scope.init(rawValue:))
    }

    public func daySeries(days: Int, now: Date, calendar: Calendar) -> [WidgetUsageDay] {
        WidgetUsageDay.completeDays(dailyUsage, days: days, now: now, calendar: calendar)
    }

    public func presentation(at now: Date, calendar: Calendar = .current) -> WidgetPresentation {
        WidgetPresentation(self, now: now, calendar: calendar)
    }
}

/// The only account model consumed by the views. Refuse all dated payload fields together
/// on expiry or clock rollback, then apply each independent window's reset boundary.
public struct WidgetPresentation: Sendable {
    public let freshness: DataFreshness
    public let isDisabled: Bool
    public var accountPlan: String? { data.accountPlan }
    public let fiveHour: QuotaPresentation
    public let weekly: QuotaPresentation
    public let fable: QuotaPresentation
    public var availableResetCount: Int? { data.availableResetCount }
    public let deepSeek: DeepSeekDisplayData?
    public let credits: CreditDisplayData?
    public let creditQuota: QuotaPresentation
    public let geminiFiveHour: QuotaPresentation
    public let geminiWeekly: QuotaPresentation
    public var geminiAccountPlan: String? { data.geminiAccountPlan }
    public let grokWeekly: QuotaPresentation
    public var grokScope: PublicWidgetSnapshot.Scope? { data.grokScope }
    public let doubaoMonthly: QuotaPresentation
    public var doubaoAccountPlan: String? { data.doubaoAccountPlan }
    private let data: PublicWidgetSnapshot
    private let now: Date
    private let calendar: Calendar

    fileprivate init(_ raw: PublicWidgetSnapshot, now: Date, calendar: Calendar) {
        self.now = now
        self.calendar = calendar
        isDisabled = raw == .empty
        freshness = raw.invalidTimestamp ? .invalid :
            DataFreshness(refreshedAt: raw.refreshedAt, now: now, calendar: calendar)
        let current = freshness.isUsable ? raw : .empty
        data = current
        fiveHour = current.fiveHour.presentation(at: now, calendar: calendar)
        weekly = current.weekly.presentation(at: now, calendar: calendar)
        fable = current.fable.presentation(at: now, calendar: calendar)
        deepSeek = current.refreshedAt.flatMap { current.deepSeek?.current(sampledAt: $0, now: now, calendar: calendar) }
        credits = current.credits?.current(at: now)
        creditQuota = (credits?.quota ?? WidgetQuota()).presentation(at: now, calendar: calendar)
        geminiFiveHour = current.geminiFiveHour.presentation(at: now, calendar: calendar)
        geminiWeekly = current.geminiWeekly.presentation(at: now, calendar: calendar)
        grokWeekly = current.grokWeekly.presentation(at: now, calendar: calendar)
        doubaoMonthly = current.doubaoMonthly.presentation(at: now, calendar: calendar)
    }

    public var updateText: String { isDisabled ? "未启用" : freshness.summary }
    public var compactUpdate: String { isDisabled ? "未启用" : freshness.label }
    public var resetCountText: String {
        availableResetCount.map { "可重置 \($0) 次" } ?? "可重置 —"
    }

    public enum Series: Sendable { case tokens, gemini, doubao, costs, credits }

    public func points(_ series: Series, days: Int) -> [WidgetUsageDay] {
        let input: [WidgetUsageDay]
        switch series {
        case .tokens: input = data.dailyUsage
        case .gemini: input = data.geminiUsageDays
        case .doubao: input = data.doubaoUsedDays
        case .costs: input = deepSeek?.dailyCosts ?? []
        case .credits: input = credits?.dailyCosts ?? []
        }
        // The date axis is anchored at rendering time, observations at sampling time.
        let observed = data.refreshedAt.map { stamp in input.filter { $0.date <= stamp } } ?? []
        switch series {
        case .gemini, .doubao:
            return WidgetUsageDay.includingToday(observed, days: days, now: now, calendar: calendar)
        default:
            return WidgetUsageDay.completeDays(observed, days: days, now: now, calendar: calendar)
        }
    }
}
