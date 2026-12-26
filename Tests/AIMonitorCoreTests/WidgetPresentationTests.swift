import XCTest
@testable import AIMonitorCore

final class WidgetPresentationTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func populated(stamp: Date?) -> PublicWidgetSnapshot {
        let window = WidgetQuota(remainingPercent: 72, resetsAt: now.addingTimeInterval(3600))
        let history = [WidgetUsageDay(date: now.addingTimeInterval(-86_400), value: 42)]
        return PublicWidgetSnapshot(
            accountPlan: "Free", refreshedAt: stamp, fiveHour: window, weekly: window, fable: window,
            availableResetCount: 0, dailyUsage: history,
            deepSeek: .init(balance: 9, flashMonthCost: 1, proMonthCost: 3, dailyCosts: history),
            credits: .init(remaining: 12, used: 88, total: 100, dailyCosts: history),
            geminiFiveHour: window, geminiWeekly: window, geminiAccountPlan: "Test", geminiUsageDays: history,
            grokWeekly: window, grokQuotaScope: "standalone",
            doubaoMonthly: window, doubaoAccountPlan: "示例", doubaoUsedDays: history
        )
    }

    func testEmptyProductionEntryAlwaysSaysDisabled() {
        let display = PublicWidgetSnapshot.empty.presentation(at: now)
        XCTAssertTrue(display.isDisabled)
        XCTAssertEqual(display.updateText, "未启用")
        XCTAssertEqual(display.compactUpdate, "未启用")
        XCTAssertFalse(display.fiveHour.hasWindow)
        XCTAssertNil(display.deepSeek)
        XCTAssertNil(display.credits)
        XCTAssertFalse(LocalOnlyPolicy.permitsAccountAutomation)
    }

    func testMissingStaleAndFutureSamplesHideAllPayloadsIncludingCharts() {
        let cases: [(Date?, DataFreshness.State)] = [
            (nil, .missing), (now.addingTimeInterval(-900), .expired),
            (now.addingTimeInterval(0.001), .invalidClock), (Date(timeIntervalSince1970: .nan), .invalidClock)
        ]
        for (stamp, expected) in cases {
            let display = populated(stamp: stamp).presentation(at: now, calendar: utc)
            XCTAssertFalse(display.isDisabled)
            XCTAssertEqual(display.freshness.state, expected)
            XCTAssertEqual(display.updateText, display.freshness.summary)
            XCTAssertEqual(display.compactUpdate, display.freshness.label)
            XCTAssertNil(display.accountPlan)
            XCTAssertNil(display.geminiAccountPlan)
            XCTAssertNil(display.doubaoAccountPlan)
            XCTAssertNil(display.grokScope)
            XCTAssertNil(display.deepSeek)
            XCTAssertNil(display.credits)
            XCTAssertEqual(display.resetCountText, "可重置 —")
            for quota in [display.fiveHour, display.weekly, display.fable, display.geminiFiveHour,
                          display.geminiWeekly, display.grokWeekly, display.doubaoMonthly, display.creditQuota] {
                XCTAssertFalse(quota.hasWindow)
                XCTAssertEqual(quota.level, .unknown)
            }
            for series: WidgetPresentation.Series in [.tokens, .gemini, .doubao, .costs, .credits] {
                XCTAssertEqual(display.points(series, days: 2).map(\.value), [nil, nil])
            }
        }
    }

    func testAgingReadingRetainsValidMeasurementsAndExactZero() {
        let display = populated(stamp: now.addingTimeInterval(-301)).presentation(at: now, calendar: utc)
        XCTAssertEqual(display.freshness.state, .aging)
        XCTAssertEqual(display.accountPlan, "Free")
        XCTAssertEqual(display.geminiAccountPlan, "Test")
        XCTAssertEqual(display.doubaoAccountPlan, "示例")
        XCTAssertEqual(display.grokScope, .standalone)
        XCTAssertEqual(display.creditQuota.remainingPercent, 12)
        XCTAssertEqual(display.resetCountText, "可重置 0 次")
        XCTAssertEqual(display.deepSeek?.flashMonthCost, 1)
        XCTAssertEqual(display.deepSeek?.proMonthCost, 3)
        for series: WidgetPresentation.Series in [.tokens, .costs, .credits] {
            XCTAssertEqual(display.points(series, days: 2).map(\.value), [nil, 42])
        }
        for series: WidgetPresentation.Series in [.gemini, .doubao] {
            XCTAssertEqual(display.points(series, days: 2).map(\.value), [42, nil])
        }
    }

    func testEveryServiceEvaluatesItsOwnWindow() {
        let expired = WidgetQuota(remainingPercent: 75, resetsAt: now)
        let zero = WidgetQuota(remainingPercent: 0, resetsAt: now.addingTimeInterval(1))
        let display = PublicWidgetSnapshot(
            refreshedAt: now, fiveHour: expired, weekly: zero, fable: expired,
            geminiFiveHour: zero, geminiWeekly: expired, grokWeekly: expired, doubaoMonthly: expired
        ).presentation(at: now)
        for quota in [display.fiveHour, display.fable, display.geminiWeekly, display.grokWeekly, display.doubaoMonthly] {
            XCTAssertTrue(quota.isExpired)
            XCTAssertNil(quota.remainingPercent)
        }
        XCTAssertEqual(display.weekly.remainingPercent, 0)
        XCTAssertEqual(display.geminiFiveHour.remainingPercent, 0)
    }

    func testTodayRejectsLaterThanCaptureAndInvalidLatestDoesNotResurrectOldPercent() {
        let points = [WidgetUsageDay(date: now.addingTimeInterval(-90), value: 1),
                      WidgetUsageDay(date: now.addingTimeInterval(-60), value: 110),
                      WidgetUsageDay(date: now.addingTimeInterval(-30), value: 7)]
        let data = PublicWidgetSnapshot(refreshedAt: now.addingTimeInterval(-60),
                                        geminiUsageDays: points, doubaoUsedDays: points)
        let display = data.presentation(at: now, calendar: utc)
        XCTAssertEqual(display.points(.gemini, days: 1).map(\.value), [110])
        XCTAssertEqual(display.points(.doubao, days: 1).map(\.value), [nil])
    }

    func testRolloverHidesMonthlyCostsOnlyInAffectedTimeZone() throws {
        let stamp = try XCTUnwrap(utc.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 15, minute: 59)))
        var china = utc
        china.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Shanghai"))
        let next = stamp.addingTimeInterval(120)
        let data = PublicWidgetSnapshot(refreshedAt: stamp, deepSeek: .init(
            balance: 0, currencyCode: " usd ", flashMonthCost: 5, proMonthCost: 6,
            dailyCosts: [.init(date: stamp, value: 3)]
        ))
        let local = data.presentation(at: next, calendar: china)
        XCTAssertNil(local.deepSeek?.flashMonthCost)
        XCTAssertNil(local.deepSeek?.proMonthCost)
        XCTAssertEqual(local.deepSeek?.currencyCode, "USD")
        XCTAssertEqual(local.deepSeek?.balance, 0)
        XCTAssertEqual(local.points(.costs, days: 1).first?.value, 3)
        XCTAssertEqual(data.presentation(at: next, calendar: utc).deepSeek?.flashMonthCost, 5)
    }

    func testCreditExpirySuppressesCurrentAmountsButPreservesHistory() {
        let credits = CreditDisplayData(remaining: 2, used: 98, total: 100, nextCycle: now,
                                        dailyCosts: [.init(date: now.addingTimeInterval(-86_400), value: 0)])
        let display = PublicWidgetSnapshot(refreshedAt: now, credits: credits).presentation(at: now, calendar: utc)
        XCTAssertTrue(display.creditQuota.isExpired)
        XCTAssertNil(display.credits?.remaining)
        XCTAssertNil(display.credits?.used)
        XCTAssertNil(display.credits?.total)
        XCTAssertEqual(display.points(.credits, days: 1).first?.value, 0)
    }

    func testCreditValidationRejectsImpossibleAmountsAndInvalidCycles() {
        let excess = CreditDisplayData(remaining: 11, used: 12, total: 10)
        XCTAssertNil(excess.remaining)
        XCTAssertNil(excess.used)
        XCTAssertNil(excess.quota.remainingPercent)
        let badDate = CreditDisplayData(remaining: 0, used: 10, total: 10, nextCycle: Date(timeIntervalSince1970: .infinity))
        XCTAssertNil(badDate.remaining)
        XCTAssertNil(badDate.used)
        XCTAssertNil(badDate.total)
        XCTAssertNil(badDate.nextCycle)
        XCTAssertNil(CreditDisplayData(remaining: 0, total: 0).quota.remainingPercent)
        XCTAssertEqual(CreditDisplayData(remaining: 0, total: 10).quota.remainingPercent, 0)
        XCTAssertEqual(CreditDisplayData(remaining: 2, total: nil).remaining, 2)
        XCTAssertNil(CreditDisplayData(remaining: .leastNonzeroMagnitude, total: .greatestFiniteMagnitude).quota.remainingPercent)
        XCTAssertEqual(CreditDisplayData(remaining: .greatestFiniteMagnitude, total: .greatestFiniteMagnitude).quota.remainingPercent, 100)
    }
}
