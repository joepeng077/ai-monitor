import Foundation

/// Shared boundary for display-only values. No account adapters or persistence.
enum WidgetDisplayValidation {
    static func nonnegative(_ value: Double?) -> Double? {
        guard let value, value.isFinite, value >= 0 else { return nil }
        return value == 0 ? 0 : value // Canonicalize IEEE negative zero before formatting.
    }

    static func percent(_ value: Double?) -> Double? {
        guard let value = nonnegative(value), value <= 100 else { return nil }
        return value
    }

    /// Keep extreme and non-finite intervals away from Calendar and formatters.
    /// Proleptic Gregorian years 1 through 9999, UTC.
    static func date(_ value: Date?) -> Date? {
        guard let value, (-62_135_596_800.0..<253_402_300_800.0).contains(value.timeIntervalSince1970)
        else { return nil }
        return value
    }

    static func text(_ value: String?, maximumLength: Int) -> String? {
        // Bound bytes too: one grapheme can contain arbitrarily many combining marks.
        guard let value, value.utf8.count <= 4096,
              value.unicodeScalars.allSatisfy({
                  !CharacterSet.controlCharacters.contains($0) && !CharacterSet.newlines.contains($0)
              })
        else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed.count <= maximumLength else { return nil }
        return trimmed
    }

    static func currency(_ value: String) -> String? {
        guard let code = text(value, maximumLength: 3),
              code.utf8.count == 3, code.utf8.allSatisfy({ (65...90).contains($0) || (97...122).contains($0) })
        else { return nil }
        let upper = code.uppercased()
        return Locale.commonISOCurrencyCodes.contains(upper) ? upper : nil
    }
}
