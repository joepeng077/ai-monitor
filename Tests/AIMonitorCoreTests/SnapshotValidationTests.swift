import XCTest
@testable import AIMonitorCore

final class SnapshotValidationTests: XCTestCase {
    private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private func snapshot(
        _ state: MonitorAvailability = .ready,
        source: MonitorSource = .codex,
        primary: String = "94%",
        detail: String = "每周剩余",
        date: Date? = nil
    ) -> MonitorSnapshot {
        MonitorSnapshot(
            source: source, availability: state, accountPlan: " Free ",
            primaryValue: primary, detail: detail, refreshedAt: date ?? now
        )
    }

    private func assertRejected(
        _ value: MonitorSnapshot,
        source: MonitorSource = .codex,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        XCTAssertEqual(value.source, source, file: file, line: line)
        XCTAssertFalse(LocalOnlyPolicy.accepts(snapshot: value), file: file, line: line)
        XCTAssertEqual(value.availability, .unavailable, file: file, line: line)
        XCTAssertNil(value.accountPlan, file: file, line: line)
        XCTAssertNil(value.refreshedAt, file: file, line: line)
        XCTAssertEqual(value.primaryValue, "未知", file: file, line: line)
        XCTAssertEqual(value.detail, "数据无效", file: file, line: line)
        XCTAssertThrowsError(try JSONEncoder().encode(value), file: file, line: line)
    }

    func testNullOrWrongTypeCurrentPlanCannotResurrectLegacyLabel() throws {
        for raw in ["null", "false", "42", "[]", "{}"] {
            let json = """
            {"source":"codex","availability":"ready","primaryValue":"94%","detail":"每周剩余",
             "accountPlan":\(raw),"planLabel":"Old","refreshedAt":800000000}
            """
            let decoded = try JSONDecoder().decode(MonitorSnapshot.self, from: Data(json.utf8))
            XCTAssertNil(decoded.accountPlan)
            XCTAssertEqual(decoded.presentation(at: now).statusText, "94%")
            XCTAssertEqual(decoded.presentation(at: now).detailText, "每周剩余")
        }
    }

    func testMalformedLegacyPlanDoesNotDiscardCurrentData() throws {
        let json = """
        {"source":"codex","availability":"ready","primaryValue":"94%","detail":"每周剩余",
         "accountPlan":" Free ","planLabel":{},"refreshedAt":800000000}
        """
        let decoded = try JSONDecoder().decode(MonitorSnapshot.self, from: Data(json.utf8))
        XCTAssertEqual(decoded, snapshot())
    }

    func testOnlyCurrentDisplayFieldsRoundTrip() throws {
        let value = snapshot(primary: " 94% ", detail: " 每周剩余 ")
        let bytes = try JSONEncoder().encode(value)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        XCTAssertEqual(Set(object.keys), ["source", "availability", "primaryValue", "detail", "accountPlan", "refreshedAt"])
        XCTAssertEqual(MonitorSnapshot.recover(bytes, for: .codex), snapshot())
    }

    func testTextLimitsAreInclusiveAndUnicodeAware() {
        let primary = String(repeating: "标", count: 80)
        let detail = String(repeating: "测", count: 160)
        let value = snapshot(primary: primary, detail: detail)
        XCTAssertTrue(LocalOnlyPolicy.accepts(snapshot: value))
        XCTAssertEqual(value.primaryValue, primary)
        XCTAssertEqual(value.detail, detail)
        assertRejected(snapshot(primary: primary + "字"))
        assertRejected(snapshot(detail: detail + "字"))
    }

    func testControlsAndPathologicalGraphemesRejectedAtBothTextBoundaries() {
        let combining = "x" + String(repeating: "\u{0301}", count: 4_096)
        for bad in ["", "  ", "a\u{0000}b", "x\n", "\t前", "a\u{2028}b", "a\u{202E}b", combining] {
            assertRejected(snapshot(primary: bad))
            assertRejected(snapshot(detail: bad))
        }
    }

    func testInvalidDateCannotBeReformattedOrEncoded() {
        for seconds in [Double.nan, .infinity, -.infinity, 1e100, -1e100] {
            assertRejected(snapshot(date: Date(timeIntervalSince1970: seconds)))
        }
    }

    func testDecoderCannotBypassRequiredFieldValidation() throws {
        for (key, invalid) in [("primaryValue", "\u{0000}"), ("detail", String(repeating: "x", count: 161))] {
            var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(snapshot())) as? [String: Any])
            object[key] = invalid
            let data = try JSONSerialization.data(withJSONObject: object)
            assertRejected(try JSONDecoder().decode(MonitorSnapshot.self, from: data))
        }
        let extremeDate = """
        {"source":"codex","availability":"ready","primaryValue":"94%","detail":"每周剩余","refreshedAt":1e100}
        """
        assertRejected(MonitorSnapshot.recover(Data(extremeDate.utf8), for: .codex))
    }

    func testRecoverMissingMalformedAndWrongSource() throws {
        assertRejected(.recover(nil, for: .codex))
        for malformed in ["", "{", "null", "[]", "{}", #"{"source":"codex","availability":"ready"}"#] {
            assertRejected(.recover(Data(malformed.utf8), for: .codex))
        }
        let bytes = try JSONEncoder().encode(snapshot())
        assertRejected(.recover(bytes, for: .claude), source: .claude)
        let fields = try XCTUnwrap(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        for key in ["source", "availability", "primaryValue", "detail", "refreshedAt"] {
            for replacement in [nil, NSNull(), [42]] as [Any?] {
                var object = fields
                object[key] = replacement
                let data = try JSONSerialization.data(withJSONObject: object)
                assertRejected(.recover(data, for: .codex))
            }
        }
    }

    func testDisabledSourcesNeverAdvertiseImportOrAccountValues() throws {
        XCTAssertFalse(LocalOnlyPolicy.permitsAccountAutomation)
        for source in MonitorSource.allCases {
            let value = snapshot(.notConfigured, source: source)
            let display = value.presentation(at: now)
            XCTAssertEqual(display.source, source)
            XCTAssertEqual(display, MonitorSnapshot.notConfigured(source).presentation(at: now))
            XCTAssertEqual(display.statusText, "未启用")
            XCTAssertTrue(display.accessibilityLabel.contains(source.displayName))
            XCTAssertFalse(display.accessibilityLabel.contains("导入"))
            XCTAssertNil(display.freshnessText)
            XCTAssertNil(value.accountPlan)
            let json = String(decoding: try JSONEncoder().encode(value), as: UTF8.self)
            XCTAssertFalse(json.contains("94%"))
            XCTAssertFalse(json.contains("Free"))
        }
    }

    func testUnavailableAndLocalSystemRowsSuppressAccountPlan() {
        let disabled = snapshot(.unavailable)
        XCTAssertNil(disabled.accountPlan)
        XCTAssertEqual(disabled.presentation(at: now).statusText, "未知")
        XCTAssertFalse(disabled.presentation(at: now).accessibilityLabel.contains("94%"))
        let local = snapshot(source: .mac)
        XCTAssertNil(local.accountPlan)
        XCTAssertEqual(local.presentation(at: now).statusText, "94%")
    }

    func testVoiceOverIncludesFreshnessAndClarifiesPlan() {
        let value = snapshot()
        for interval in [0, DataFreshness.refreshInterval, DataFreshness.expiryInterval - 1] {
            let clock = now.addingTimeInterval(interval)
            let display = value.presentation(at: clock)
            let summary = DataFreshness(refreshedAt: now, now: clock).summary
            XCTAssertEqual(display.source, .codex)
            XCTAssertEqual(display.statusText, "Free")
            XCTAssertEqual(display.detailText, "94% · 每周剩余")
            XCTAssertEqual(display.freshnessText, summary)
            XCTAssertEqual(display.accessibilityLabel, "Codex，套餐 Free，94%，每周剩余，\(summary)")
        }
    }

    func testExpiryAndClockRollbackHidePlanAndUsageIncludingVoiceOver() {
        let value = snapshot()
        for clock in [now.addingTimeInterval(DataFreshness.expiryInterval),
                      now.addingTimeInterval(-1), Date(timeIntervalSinceReferenceDate: .nan)] {
            let display = value.presentation(at: clock)
            XCTAssertEqual(display.statusText, "未知")
            XCTAssertEqual(display.detailText, DataFreshness(refreshedAt: now, now: clock).summary)
            XCTAssertNil(display.freshnessText)
            XCTAssertFalse(display.accessibilityLabel.contains("94%"))
            XCTAssertFalse(display.accessibilityLabel.contains("Free"))
            XCTAssertFalse(display.accessibilityLabel.contains("每周剩余"))
        }
    }
}
