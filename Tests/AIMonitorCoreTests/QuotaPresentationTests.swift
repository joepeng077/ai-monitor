import XCTest
@testable import AIMonitorCore

final class QuotaPresentationTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testThresholdsStayConsistentWithVisibleDigitsAndSpeech() {
        let cases: [(Double, QuotaLevel, String, String)] = [
            (0, .critical, "0%", "紧张"), (0.9, .critical, "<1%", "紧张"),
            (1, .critical, "1%", "紧张"), (20.nextDown, .critical, "19%", "紧张"),
            (20, .low, "20%", "偏低"), (40.nextDown, .low, "39%", "偏低"),
            (40, .normal, "40%", "正常"), (99.99, .normal, "99%", "正常"),
            (100, .normal, "100%", "正常")
        ]
        for (value, level, digits, label) in cases {
            let view = WidgetQuota(remainingPercent: value).presentation(at: now)
            XCTAssertEqual(view.level, level)
            XCTAssertEqual(view.percentText, digits)
            XCTAssertEqual(view.level.label, label)
            XCTAssertTrue(view.accessibilityValue.contains(label))
            XCTAssertTrue(view.accessibilityValue.contains(value == 0.9 ? "不足1%" : digits))
            XCTAssertFalse(view.isExpired)
            XCTAssertTrue(view.hasWindow)
        }
    }

    func testInvalidPercentIsNeverAHealthyOrEmptyQuota() {
        for value: Double? in [nil, -1, .infinity, -.infinity, .nan, 100.nextUp] {
            let view = WidgetQuota(remainingPercent: value).presentation(at: now)
            XCTAssertEqual(QuotaLevel(remainingPercent: value), .unknown)
            XCTAssertEqual(view.level.label, "未知")
            XCTAssertFalse(view.hasWindow)
            XCTAssertEqual(view.percentText, "—")
            XCTAssertNil(view.segmentFill(index: 0, count: 12))
            XCTAssertFalse(view.accessibilityValue.contains("0%"))
            XCTAssertTrue(view.accessibilityValue.contains("剩余额度未知"))
        }
    }

    func testWindowExpiresAtExactInstantEvenIfTheValueIsZero() {
        for value: Double? in [nil, 0, 100] {
            for delta: Double in [0, -0.001, -3_600] {
                let view = WidgetQuota(remainingPercent: value, resetsAt: now.addingTimeInterval(delta)).presentation(at: now)
                XCTAssertTrue(view.isExpired)
                XCTAssertTrue(view.hasWindow)
                XCTAssertNil(view.remainingPercent)
                XCTAssertNil(view.resetTime)
                XCTAssertNil(view.countdown)
                XCTAssertEqual(view.level, .unknown)
                XCTAssertTrue(view.resetText.contains("待更新"))
                XCTAssertFalse(view.accessibilityValue.contains("%"))
            }
        }
    }

    func testResetWithoutAmountRemainsIndependent() {
        let view = WidgetQuota(resetsAt: now.addingTimeInterval(600)).presentation(at: now)
        XCTAssertEqual(view.level, .unknown)
        XCTAssertTrue(view.hasWindow)
        XCTAssertTrue(view.accessibilityValue.contains("10分"))
        XCTAssertEqual(view.resetShort, "10分后重置")
        XCTAssertEqual(WidgetQuota(remainingPercent: 0).presentation(at: now).resetText, "重置时间未知")
    }

    func testInvalidResetInvalidatesAssociatedValueButMissingResetDoesNot() {
        for seconds: Double in [.infinity, .nan, -.infinity, 1e100] {
            let date = Date(timeIntervalSince1970: seconds)
            let rejected = WidgetQuota(remainingPercent: 80, resetsAt: date)
            XCTAssertNil(rejected.resetsAt)
            XCTAssertNil(rejected.remainingPercent)
            let badClock = WidgetQuota(remainingPercent: 80, resetsAt: now).presentation(at: date)
            XCTAssertNil(badClock.remainingPercent)
            XCTAssertNil(badClock.resetTime)
            XCTAssertNil(DisplayTime.countdown(until: date, now: now))
            XCTAssertNil(DisplayTime.countdown(until: now, now: date))
        }
        XCTAssertEqual(WidgetQuota(remainingPercent: 80).presentation(at: now).remainingPercent, 80)
    }

    func testCountdownNeverShowsZeroOrNegativeBeforeReset() {
        let cases: [(Double, String?)] = [
            (-1, nil), (0, nil), (0.1, "不足1分钟"), (59.999, "不足1分钟"),
            (60, "1分"), (60.1, "2分"), (3599, "1小时"), (3600, "1小时"),
            (3660, "1小时1分"), (86400, "1天"), (176400, "2天1小时")
        ]
        for (delta, text) in cases {
            XCTAssertEqual(DisplayTime.countdown(until: now.addingTimeInterval(delta), now: now), text)
        }
    }

    func testAbsoluteCountdownAndLocalResetAcrossSpringDST() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Los_Angeles"))
        let start = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 8, hour: 1, minute: 30)))
        let reset = start.addingTimeInterval(3600)
        let view = WidgetQuota(remainingPercent: 10, resetsAt: reset).presentation(at: start, calendar: calendar)
        XCTAssertEqual(view.resetTime, "03:30")
        XCTAssertEqual(view.resetText, "03:30 重置 · 还剩1小时")
        let next = WidgetQuota(resetsAt: reset.addingTimeInterval(86_400)).presentation(at: start, calendar: calendar)
        XCTAssertEqual(next.resetTime, "3/9 03:30")
    }

    func testCountdownAndDateCrossCalendarYear() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Shanghai"))
        let start = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23, minute: 59)))
        let view = WidgetQuota(resetsAt: start.addingTimeInterval(60)).presentation(at: start, calendar: calendar)
        XCTAssertEqual(view.resetTime, "2027/1/1 00:00")
        XCTAssertTrue(view.accessibilityValue.contains("2027/1/1 00:00"))
    }

    func testSegmentsRepresentPartialZeroAndFullWithoutOutOfRangeGeometry() {
        let quota = WidgetQuota(remainingPercent: 37.5).presentation(at: now)
        XCTAssertEqual((0..<4).map { quota.segmentFill(index: $0, count: 4) }, [1, 0.5, 0, 0])
        for (index, count) in [(-1, 1), (0, 0), (0, -1), (12, 12), (Int.max, Int.max)] {
            XCTAssertNil(quota.segmentFill(index: index, count: count))
        }
        XCTAssertEqual(WidgetQuota(remainingPercent: 0).presentation(at: now).segmentFill(index: 0, count: 10), 0)
        XCTAssertEqual(WidgetQuota(remainingPercent: 100).presentation(at: now).segmentFill(index: 11, count: 12), 1)
    }
}
