import XCTest
@testable import AIMonitorCore

final class FreshnessTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let vitals = MachineVitals(logicalCoreCount: 4, memoryBytes: 1 << 30,
                                       freeDiskBytes: 0, totalDiskBytes: 100)

    func testReadingAgeBoundaries() {
        let cases: [(Double, DataFreshness.State, Bool, String)] = [
            (-0.01, .invalidClock, false, "时间异常"), (0, .fresh, true, "已更新"),
            (299.999, .fresh, true, "已更新"), (300, .aging, true, "待刷新"),
            (899.99, .aging, true, "待刷新"), (900, .expired, false, "已过期"),
            (86_400, .expired, false, "已过期")
        ]
        for (seconds, state, usable, label) in cases {
            let age = DataFreshness(refreshedAt: now.addingTimeInterval(-seconds), now: now)
            XCTAssertEqual(age.state, state)
            XCTAssertEqual(age.isUsable, usable)
            XCTAssertEqual(age.label, label)
            XCTAssertTrue(age.summary.hasPrefix(label))
            XCTAssertEqual(age.updatedTime == nil, seconds < 0)
        }
    }

    func testMissingAndInvalidTimestampsDoNotProduceClockText() {
        let missing = DataFreshness(refreshedAt: nil, now: now)
        XCTAssertEqual(missing.state, .missing)
        XCTAssertEqual(missing.summary, "时间未知")
        XCTAssertFalse(missing.isUsable)
        for seconds: Double in [.nan, .infinity, -.infinity, 1e120, -1e120] {
            let invalid = Date(timeIntervalSince1970: seconds)
            for age in [DataFreshness(refreshedAt: now, now: invalid),
                        DataFreshness(refreshedAt: invalid, now: now)] {
                XCTAssertEqual(age.state, .invalidClock)
                XCTAssertFalse(age.isUsable)
                XCTAssertNil(age.updatedTime)
            }
        }
    }

    func testTimestampUsesInjectedTimeZoneAndIncludesYearIfNeeded() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        var china = utc
        china.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Shanghai"))
        let stamp = try XCTUnwrap(utc.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 15, minute: 59)))
        let next = stamp.addingTimeInterval(120)
        XCTAssertEqual(DataFreshness(refreshedAt: stamp, now: next, calendar: utc).summary, "已更新 · 15:59")
        XCTAssertEqual(DataFreshness(refreshedAt: stamp, now: next, calendar: china).summary, "已更新 · 2026/12/31 23:59")
        XCTAssertEqual(DataFreshness(refreshedAt: next, now: next, calendar: china).updatedTime, "00:01")
    }

    func testDelayedWidgetReloadNeverReDatesOrReusesExpiredMetrics() {
        let sample = VitalsSample(vitals: vitals, refreshedAt: now)
        XCTAssertEqual(sample.nextRefresh, now.addingTimeInterval(300))
        XCTAssertEqual(sample.timelineDates.map { $0.timeIntervalSince(now) }, [0, 300, 900])
        let entries = sample.timelineDates.map(sample.presentation(at:))
        XCTAssertEqual(entries.map { $0.freshness.state }, [.fresh, .aging, .expired])
        XCTAssertEqual(entries.map { $0.display }, [vitals.display, vitals.display, MachineVitals.unknown.display])
        XCTAssertEqual(sample.presentation(at: now.addingTimeInterval(-1)).display, MachineVitals.unknown.display)
        XCTAssertEqual(sample.presentation(at: now.addingTimeInterval(3600)).display, MachineVitals.unknown.display)
        XCTAssertEqual(VitalsSample.widgetKind, "io.github.joepeng077.aimonitor.mac")
    }

    func testInvalidAndLastRepresentableTimeline() {
        let invalid = VitalsSample(vitals: vitals, refreshedAt: Date(timeIntervalSince1970: .nan))
        XCTAssertTrue(invalid.timelineDates.isEmpty)
        XCTAssertEqual(invalid.presentation(at: now).display, MachineVitals.unknown.display)
        let last = Date(timeIntervalSince1970: 253_402_300_799)
        XCTAssertEqual(VitalsSample(vitals: vitals, refreshedAt: last).timelineDates, [last])
    }

    func testLiveSampleHasIndependentCaptureTime() {
        let live = VitalsSample.read()
        XCTAssertNotNil(WidgetDisplayValidation.date(live.refreshedAt))
        XCTAssertEqual(live.timelineDates.first, live.refreshedAt)
        XCTAssertEqual(live.presentation(at: live.refreshedAt).display, live.vitals.display)
    }
}
