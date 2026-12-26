import XCTest
@testable import AIMonitorCore

final class DisplayFormatTests: XCTestCase {
    func testBadNumbersAreUnknownForEveryUnit() {
        for value: Double? in [nil, -1, .infinity, -.infinity, .nan] {
            for unit: DisplayFormat.UsageUnit in [.tokens, .money, .percent] {
                XCTAssertEqual(unit.text(value), "—")
                XCTAssertEqual(DisplayFormat.spoken(unit.text(value)), "未知")
            }
            XCTAssertEqual(DisplayFormat.money(value, currency: "CNY"), "—")
        }
    }

    func testRealZeroAndNegativeZeroNeverLookMissing() {
        for value in [0.0, -0.0] {
            XCTAssertEqual(DisplayFormat.compact(value), "0")
            XCTAssertEqual(DisplayFormat.percent(value), "0%")
            XCTAssertEqual(DisplayFormat.cost(value), "0.00")
            XCTAssertEqual(DisplayFormat.money(value, currency: "CNY"), "¥0.00")
        }
    }

    func testSmallPositiveNumbersDoNotRoundToZero() {
        for value in [Double.leastNonzeroMagnitude, 0.001, 0.00999] {
            XCTAssertEqual(DisplayFormat.compact(value), "<0.01")
            XCTAssertEqual(DisplayFormat.cost(value), "<0.01")
            XCTAssertEqual(DisplayFormat.money(value, currency: "USD"), "<$0.01")
            XCTAssertEqual(DisplayFormat.spoken(DisplayFormat.percent(value)), "不足1%")
        }
        XCTAssertEqual(DisplayFormat.cost(0.01), "0.01")
    }

    func testChineseCompactUnitsAndBoundedExtremeText() {
        XCTAssertEqual(DisplayFormat.compact(9_999), "9999")
        XCTAssertEqual(DisplayFormat.compact(10_000), "1万")
        XCTAssertEqual(DisplayFormat.compact(12_345), "1.2万")
        XCTAssertEqual(DisplayFormat.compact(100_000_000), "1亿")
        XCTAssertEqual(DisplayFormat.cost(251_000_000), "2.51亿")
        for value in [1e12, Double.greatestFiniteMagnitude] {
            let label = DisplayFormat.compact(value)
            XCTAssertTrue(label.contains("E"))
            XCTAssertLessThanOrEqual(label.count, 10)
            XCTAssertFalse(label.contains("∞"))
        }
    }

    func testCurrencyCodeValidationAndDisplay() {
        XCTAssertEqual(DisplayFormat.money(12.34, currency: " cny "), "¥12.34")
        XCTAssertEqual(DisplayFormat.money(100, currency: "usd"), "$100.00")
        XCTAssertEqual(DisplayFormat.money(1.2, currency: "EUR"), "EUR 1.20")
        XCTAssertEqual(DisplayFormat.money(1, currency: nil), "—")
        for invalid in ["", "ZZZ", "x", "ＣＮＹ", "u$d", "USD\n", "CNY\u{202E}", "123"] {
            let display = DeepSeekDisplayData(balance: 10, currencyCode: invalid, flashMonthCost: 1, proMonthCost: 2,
                                              dailyCosts: [.init(date: .now, value: 2)])
            XCTAssertNil(display.currencyCode)
            XCTAssertNil(display.balance)
            XCTAssertNil(display.flashMonthCost)
            XCTAssertNil(display.proMonthCost)
            XCTAssertTrue(display.dailyCosts.isEmpty)
            XCTAssertEqual(DisplayFormat.money(10, currency: invalid), "—")
        }
    }

    func testModelNamesAreBoundedAndTrimmed() {
        XCTAssertEqual(WidgetModelUsage(name: "  模型 A  ", value: 0).name, "模型 A")
        for name in ["", " \n", "A\u{0000}B", String(repeating: "模", count: 81)] {
            let model = WidgetModelUsage(name: name, value: 0)
            XCTAssertEqual(model.name, "未命名模型")
            XCTAssertEqual(model.value, 0)
        }
    }

    func testModelLegendIsBoundedAndTotalIncludesTailOnlyWhenKnown() {
        func legend(_ amounts: [Double?]) -> [WidgetModelUsage] {
            CreditDisplayData(models: amounts.enumerated().map {
                .init(name: "M\($0.offset)", value: $0.element)
            }).chartModels
        }
        XCTAssertTrue(legend([]).isEmpty)
        XCTAssertEqual(legend([0, 1, 2]).map(\.name), ["M0", "M1", "M2"])
        let large = legend([0, 1, 2, 3, 4])
        XCTAssertEqual(large.map(\.name), ["M0", "M1", "其他模型"])
        XCTAssertEqual(large.map(\.value), [0, 1, 9])
        XCTAssertEqual(legend([1, 2, nil, 0]).map(\.value), [1, 2, nil])
        XCTAssertNil(legend([1, 2, .greatestFiniteMagnitude, .greatestFiniteMagnitude]).last?.value)
    }
}
