import Foundation

/// One numeric convention for labels, charts and VoiceOver in the Chinese UI.
public enum DisplayFormat {
    public static let unknown = "—"
    private static let locale = Locale(identifier: "zh_CN")

    /// Keep the displayed integer on the same side of 20 / 40 / 100 as the reading.
    public static func percent(_ value: Double?) -> String {
        guard let value = WidgetDisplayValidation.percent(value) else { return unknown }
        if value > 0 && value < 1 { return "<1%" }
        return "\(Int(value))%"
    }

    public static func compact(_ value: Double?) -> String {
        guard let value = WidgetDisplayValidation.nonnegative(value) else { return unknown }
        if value >= 1e12 { return scientific(value) }
        if value >= 1e8 { return decimal(value / 1e8, digits: 0...2) + "亿" }
        if value >= 1e4 { return decimal(value / 1e4, digits: 0...1) + "万" }
        return value > 0 && value < 0.01 ? "<0.01" : decimal(value, digits: 0...2)
    }

    public static func cost(_ value: Double?) -> String {
        guard let value = WidgetDisplayValidation.nonnegative(value) else { return unknown }
        if value >= 1e8 { return compact(value) }
        return value > 0 && value < 0.01 ? "<0.01" : decimal(value, digits: 2...2)
    }

    public static func money(_ value: Double?, currency: String?) -> String {
        guard let currency, let code = WidgetDisplayValidation.currency(currency),
              let value = WidgetDisplayValidation.nonnegative(value) else { return unknown }
        let prefix = code == "CNY" ? "¥" : code == "USD" ? "$" : code + " "
        let amount = cost(value)
        return amount.hasPrefix("<") ? "<" + prefix + amount.dropFirst() : prefix + amount
    }

    public static func spoken(_ formatted: String) -> String {
        if formatted == unknown { return "未知" }
        return formatted.replacingOccurrences(of: "<", with: "不足")
    }

    public enum UsageUnit: Sendable {
        case tokens, money, percent

        public func text(_ value: Double?) -> String {
            switch self {
            case .tokens: DisplayFormat.compact(value)
            case .money: DisplayFormat.cost(value)
            case .percent: DisplayFormat.percent(value)
            }
        }
    }

    private static func decimal(_ value: Double, digits: ClosedRange<Int>) -> String {
        value.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(digits)))
    }

    private static func scientific(_ value: Double) -> String {
        value.formatted(.number.locale(locale).notation(.scientific).precision(.significantDigits(1...3)))
    }
}
