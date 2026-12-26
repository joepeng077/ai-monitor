import XCTest
@testable import AIMonitorCore

final class UsageSeriesTests: XCTestCase {
    private func calendar(_ zone: String) throws -> Calendar {
        var result = Calendar(identifier: .gregorian)
        result.timeZone = try XCTUnwrap(TimeZone(identifier: zone))
        return result
    }

    private func noon(_ year: Int, _ month: Int, _ day: Int, in calendar: Calendar) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)))
    }

    func testWindowBoundsAndMissingObservations() throws {
        let calendar = try calendar("UTC")
        let now = try noon(2025, 1, 1, in: calendar)
        for days in [Int.min, -1, 0, 367, Int.max] {
            XCTAssertTrue(WidgetUsageDay.completeDays([], days: days, now: now, calendar: calendar).isEmpty)
            XCTAssertTrue(WidgetUsageDay.includingToday([], days: days, now: now, calendar: calendar).isEmpty)
        }
        let series = WidgetUsageDay.completeDays([], days: 366, now: now, calendar: calendar)
        XCTAssertEqual(series.count, 366)
        XCTAssertEqual(series.first?.date, calendar.startOfDay(for: try noon(2024, 1, 1, in: calendar)))
        XCTAssertTrue(series.allSatisfy { $0.value == nil })
    }

    func testTodayIncludesNowButRejectsFutureAndExcludesTodayFromCompleteDays() throws {
        let calendar = try calendar("Asia/Shanghai")
        let now = try noon(2024, 3, 1, in: calendar)
        let today = calendar.startOfDay(for: now)
        let points = [
            WidgetUsageDay(date: now.addingTimeInterval(0.1), value: 100),
            WidgetUsageDay(date: now, value: 0),
            WidgetUsageDay(date: today, value: 8),
            WidgetUsageDay(date: today.addingTimeInterval(-0.1), value: 9)
        ]
        let series = WidgetUsageDay.includingToday(points, days: 2, now: now, calendar: calendar)
        XCTAssertEqual(series.map { calendar.component(.day, from: $0.date) }, [29, 1])
        XCTAssertEqual(series.map(\.value), [9, 0])
        XCTAssertEqual(WidgetUsageDay.completeDays(points, days: 1, now: now, calendar: calendar).first?.value, 9)
        XCTAssertEqual(WidgetUsageDay.includingToday(points, days: 1, now: today, calendar: calendar).first?.value, 8)
    }

    func testLatestUnknownAndConflictingTiesDoNotResurrectOldMeasurements() throws {
        let calendar = try calendar("UTC")
        let now = try noon(2026, 9, 8, in: calendar)
        let older = WidgetUsageDay(date: now.addingTimeInterval(-1), value: 7)
        let first = WidgetUsageDay(date: now, value: 3)
        let second = WidgetUsageDay(date: now, value: 4)
        let missing = WidgetUsageDay(date: now, value: nil)
        for points in [[first, second, older], [older, second, first, second], [first, missing], [missing, older]] {
            XCTAssertEqual(WidgetUsageDay.includingToday(points, days: 1, now: now, calendar: calendar).map(\.value), [nil])
        }
        let sample = WidgetUsageDay.includingToday([older, first, first], days: 1, now: now, calendar: calendar)
        XCTAssertEqual(sample.first?.value, 3)
    }

    func testInvalidDatesNeverReachCalendarOrBecomeMeasurements() throws {
        let calendar = try calendar("UTC")
        for seconds in [Double.nan, .infinity, -.infinity, .greatestFiniteMagnitude, -62_135_596_801, 253_402_300_800] {
            let badDate = Date(timeIntervalSince1970: seconds)
            let point = WidgetUsageDay(date: badDate, value: 5)
            XCTAssertNil(point.value)
            XCTAssertTrue(WidgetUsageDay.completeDays([], days: 1, now: badDate, calendar: calendar).isEmpty)
            let now = Date(timeIntervalSince1970: 0)
            XCTAssertEqual(WidgetUsageDay.includingToday([point], days: 1, now: now, calendar: calendar).map(\.value), [nil])
        }
        let minimum = Date(timeIntervalSince1970: -62_135_596_800)
        XCTAssertTrue(WidgetUsageDay.completeDays([], days: 1, now: minimum, calendar: calendar).isEmpty)
        let local = try self.calendar("Asia/Shanghai")
        XCTAssertTrue(WidgetUsageDay.includingToday([], days: 1, now: minimum, calendar: local).isEmpty)
    }

    func testRepeatedHourUsesAbsoluteOrderingAndLocalDate() throws {
        let calendar = try calendar("America/Los_Angeles")
        let now = try noon(2026, 11, 2, in: calendar)
        let start = calendar.startOfDay(for: try noon(2026, 11, 1, in: calendar))
        let points = [
            WidgetUsageDay(date: start.addingTimeInterval(2.5 * 3600), value: 8),
            WidgetUsageDay(date: start.addingTimeInterval(1.5 * 3600), value: 5)
        ]
        let series = WidgetUsageDay.includingToday(points, days: 2, now: now, calendar: calendar)
        XCTAssertEqual(series.map(\.value), [8, nil])
        XCTAssertEqual(calendar.startOfDay(for: now).timeIntervalSince(start), 25 * 3600)
    }

    func testMidnightGapDoesNotShiftPreviousObservationToOneAM() throws {
        let calendar = try calendar("America/Sao_Paulo")
        let now = try noon(2018, 11, 4, in: calendar)
        let yesterday = try noon(2018, 11, 3, in: calendar)
        let points = [WidgetUsageDay(date: yesterday, value: 21)]
        let series = WidgetUsageDay.includingToday(points, days: 2, now: now, calendar: calendar)
        XCTAssertEqual(series.map { calendar.component(.hour, from: $0.date) }, [0, 1])
        XCTAssertEqual(series.map(\.value), [21, nil])
        XCTAssertEqual(WidgetUsageDay.completeDays(points, days: 1, now: now, calendar: calendar).first?.value, 21)
    }

    func testSkippedCivilDayHasNoPhantomBucket() throws {
        let calendar = try calendar("Pacific/Apia")
        let now = try noon(2012, 1, 1, in: calendar)
        let series = WidgetUsageDay.completeDays([], days: 3, now: now, calendar: calendar)
        XCTAssertEqual(series.map { calendar.component(.day, from: $0.date) }, [28, 29, 31])
    }

    func testSameInstantBelongsToDifferentLocalDays() throws {
        let utc = try calendar("UTC")
        let shanghai = try calendar("Asia/Shanghai")
        let now = try noon(2026, 1, 1, in: utc).addingTimeInterval(6 * 3600)
        let point = WidgetUsageDay(date: now.addingTimeInterval(-3 * 3600), value: 8)
        XCTAssertEqual(WidgetUsageDay.includingToday([point], days: 2, now: now, calendar: utc).map(\.value), [nil, 8])
        XCTAssertEqual(WidgetUsageDay.includingToday([point], days: 2, now: now, calendar: shanghai).map(\.value), [8, nil])
    }

    func testStatisticsRequireAllSamplesAndPreserveZero() {
        for values: [Double?] in [[], [nil], [1, nil], [0, -1], [.infinity], [.nan]] {
            XCTAssertNil(UsageStatistics.average(values))
            XCTAssertNil(UsageStatistics.total(values))
        }
        XCTAssertEqual(UsageStatistics.average([0, 2, 4]), 2)
        XCTAssertEqual(UsageStatistics.total([0, 2, 4]), 6)
        XCTAssertEqual(UsageStatistics.total([0, 0]), 0)
        XCTAssertEqual(UsageStatistics.average([0]), 0)
    }

    func testStatisticsRemainFiniteOrUnknownForExtremeInputs() {
        let limit = Double.greatestFiniteMagnitude
        XCTAssertNil(UsageStatistics.total([limit, limit]))
        XCTAssertEqual(UsageStatistics.average([limit, limit]), limit)
        XCTAssertEqual(UsageStatistics.average([limit, 0]), limit / 2)
        XCTAssertEqual(UsageStatistics.fraction(limit, of: limit), 1)
        XCTAssertEqual(UsageStatistics.fraction(limit / 2, of: limit), 0.5)
    }

    func testInvalidFractionsCannotProduceGeometry() {
        for value: Double? in [nil, -1, .infinity, .nan, 100.01] {
            XCTAssertNil(UsageStatistics.fraction(value, of: 100))
        }
        for maximum in [Double.nan, .infinity, -1, 0] {
            XCTAssertNil(UsageStatistics.fraction(0, of: maximum))
        }
        XCTAssertEqual(UsageStatistics.fraction(0, of: 100), 0)
        XCTAssertEqual(UsageStatistics.fraction(10, of: 100), 0.1)
    }
}
