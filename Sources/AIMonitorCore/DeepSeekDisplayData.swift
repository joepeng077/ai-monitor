import Foundation

/// Presentation values only; no API credentials or account identifiers.
public struct DeepSeekDisplayData: Sendable, Equatable {
    public let balance: Double?
    public let currencyCode: String?
    public let flashMonthCost: Double?
    public let proMonthCost: Double?
    public let dailyCosts: [WidgetUsageDay]

    public init(
        balance: Double? = nil,
        currencyCode: String = "CNY",
        flashMonthCost: Double? = nil,
        proMonthCost: Double? = nil,
        dailyCosts: [WidgetUsageDay] = []
    ) {
        // The schema defaults to CNY. Never relabel a malformed explicit code as yuan.
        let code = WidgetDisplayValidation.currency(currencyCode)
        self.currencyCode = code
        self.balance = code == nil ? nil : WidgetDisplayValidation.nonnegative(balance)
        self.flashMonthCost = code == nil ? nil : WidgetDisplayValidation.nonnegative(flashMonthCost)
        self.proMonthCost = code == nil ? nil : WidgetDisplayValidation.nonnegative(proMonthCost)
        self.dailyCosts = code == nil ? [] : dailyCosts
    }

    func current(sampledAt date: Date, now: Date, calendar: Calendar) -> Self {
        guard let currencyCode, !calendar.isDate(date, equalTo: now, toGranularity: .month) else { return self }
        return Self(balance: balance, currencyCode: currencyCode, dailyCosts: dailyCosts)
    }
}
