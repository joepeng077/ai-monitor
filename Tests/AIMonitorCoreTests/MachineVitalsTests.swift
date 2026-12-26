import XCTest
@testable import AIMonitorCore

final class MachineVitalsTests: XCTestCase {
    private func sample(
        cores: Int? = 12,
        memory: UInt64? = 16 << 30,
        free: Int64? = 7_000_000_000,
        total: Int64? = 10_000_000_000,
        uptime: TimeInterval? = 90_061,
        thermal: ProcessInfo.ThermalState? = .nominal,
        lowPower: Bool? = false
    ) -> MachineVitals {
        MachineVitals(
            logicalCoreCount: cores, memoryBytes: memory, freeDiskBytes: free,
            totalDiskBytes: total, uptime: uptime, thermalState: thermal, isLowPowerModeEnabled: lowPower
        )
    }

    func testMenuAndWidgetShareExplicitHardwareLabels() {
        let vitals = sample()
        let display = vitals.display
        XCTAssertEqual(display.cpu.title, "CPU 逻辑核")
        XCTAssertEqual(display.cpu.value, "12 核")
        XCTAssertEqual(display.memory.value, ByteCountFormatter.string(fromByteCount: 16 << 30, countStyle: .memory))
        XCTAssertEqual(display.memory.value, vitals.memoryText)
        XCTAssertTrue(display.memory.accessibilityLabel.contains("物理内存总量"))
        XCTAssertEqual(display.disk.value, ByteCountFormatter.string(fromByteCount: 7_000_000_000, countStyle: .file))
        let total = ByteCountFormatter.string(fromByteCount: 10_000_000_000, countStyle: .file)
        XCTAssertEqual(display.diskDetail, "已用 30% · 共 \(total)")
        XCTAssertTrue(display.disk.accessibilityLabel.contains("系统盘可用空间"))
        XCTAssertTrue(display.disk.accessibilityLabel.contains("总容量\(total)"))
        XCTAssertTrue(display.disk.accessibilityLabel.contains("已用比例30%"))
    }

    func testNoObservationDisplaysUnknownRatherThanZerosOrHealthyDefaults() {
        let display = MachineVitals.unknown.display
        for metric in [display.cpu, display.memory, display.disk, display.uptime, display.thermal, display.power] {
            XCTAssertEqual(metric.value, "—")
            XCTAssertTrue(metric.accessibilityLabel.contains("未知"))
            XCTAssertFalse(metric.accessibilityLabel.contains("—"))
        }
        XCTAssertNil(MachineVitals.unknown.diskPercentUsed)
        XCTAssertEqual(MachineVitals.unknown.memoryText, "—")
        XCTAssertEqual(display.diskDetail, "已用 — · 共 —")
    }

    func testLegacyInitializerDoesNotSupplyInventedMetrics() {
        let vitals = MachineVitals(logicalCoreCount: 8, memoryBytes: 1 << 30, freeDiskBytes: 1, totalDiskBytes: 2)
        XCTAssertNil(vitals.uptime)
        XCTAssertNil(vitals.thermalState)
        XCTAssertNil(vitals.isLowPowerModeEnabled)
        XCTAssertEqual(vitals.diskPercentUsed, 50)
    }

    func testInvalidCoreAndMemoryInputsAreIsolated() {
        for count in [Int.min, -1, 0] {
            XCTAssertNil(sample(cores: count).logicalCoreCount)
            XCTAssertEqual(sample(cores: count).display.cpu.value, "—")
        }
        for bytes: UInt64 in [0, UInt64(Int64.max) + 1, .max] {
            let vitals = sample(memory: bytes)
            XCTAssertNil(vitals.memoryBytes)
            XCTAssertEqual(vitals.memoryText, "—")
            XCTAssertEqual(vitals.diskPercentUsed, 30)
        }
        XCTAssertNotEqual(sample(memory: UInt64(Int64.max)).memoryText, "—")
    }

    func testMissingInvalidAndContradictoryDiskMeasurements() {
        for total: Int64? in [nil, .min, -1, 0] {
            let vitals = sample(free: 0, total: total)
            XCTAssertNil(vitals.totalDiskBytes)
            XCTAssertNil(vitals.freeDiskBytes)
            XCTAssertNil(vitals.diskPercentUsed)
            XCTAssertEqual(vitals.display.disk.value, "—")
        }
        for free: Int64? in [nil, .min, -1, 101, .max] {
            let vitals = sample(free: free, total: 100)
            XCTAssertNil(vitals.freeDiskBytes)
            XCTAssertNil(vitals.diskPercentUsed)
            XCTAssertEqual(vitals.totalDiskBytes, 100)
            XCTAssertEqual(vitals.display.disk.value, "—")
            XCTAssertEqual(vitals.display.cpu.value, "12 核")
        }
    }

    func testDiskRoundingAvoidsTruncationAndFalseEndpoints() {
        XCTAssertEqual(sample(free: 171, total: 200).diskPercentUsed, 15)
        XCTAssertEqual(sample(free: Int64.max / 2, total: .max).diskPercentUsed, 50)
        XCTAssertEqual(sample(free: 71, total: 100).diskPercentUsed, 29)
        XCTAssertEqual(sample(free: 2, total: 3).diskPercentUsed, 33)
        XCTAssertEqual(sample(free: 1, total: 3).diskPercentUsed, 67)
        let nearlyFull = sample(free: 1, total: .max).display
        XCTAssertTrue(nearlyFull.diskDetail.contains(">99%"))
        XCTAssertTrue(nearlyFull.disk.accessibilityLabel.contains("超过 99%"))
        let nearlyEmpty = sample(free: Int64.max - 1, total: .max).display
        XCTAssertTrue(nearlyEmpty.diskDetail.contains("<1%"))
        XCTAssertTrue(nearlyEmpty.disk.accessibilityLabel.contains("不足 1%"))
    }

    func testMeasuredZeroAndFullDiskAreValid() {
        let full = sample(free: 0, total: .max)
        XCTAssertEqual(full.diskPercentUsed, 100)
        XCTAssertEqual(full.display.disk.value, "0 B")
        XCTAssertTrue(full.display.diskDetail.contains("已用 100%"))
        let empty = sample(free: .max, total: .max)
        XCTAssertEqual(empty.diskPercentUsed, 0)
        XCTAssertTrue(empty.display.diskDetail.contains("已用 0%"))
    }

    func testUptimeRolloversAndSpokenMinutePrecision() {
        let cases: [(TimeInterval, String)] = [
            (0, "0 分钟"), (0.01, "不足 1 分钟"), (59.99, "不足 1 分钟"),
            (60, "1分钟"), (3599, "59分钟"), (3600, "1时0分"),
            (86399, "23时59分"), (86400, "1天0时"), (90061, "1天1时")
        ]
        for (seconds, expected) in cases {
            XCTAssertEqual(sample(uptime: seconds).display.uptime.value, expected)
        }
        XCTAssertEqual(sample().display.uptime.accessibilityLabel, "开机后累计唤醒时长，1 天 1 小时 1 分钟")
    }

    func testInvalidUptimeNeverReachesIntegerConversion() {
        for uptime: TimeInterval in [-1, .nan, .infinity, -.infinity, .greatestFiniteMagnitude, Double(Int.max)] {
            XCTAssertNil(sample(uptime: uptime).uptime)
            XCTAssertEqual(sample(uptime: uptime).display.uptime.value, "—")
        }
        XCTAssertNotEqual(sample(uptime: Double(Int.max).nextDown).display.uptime.value, "—")
    }

    func testThermalStateAndLowPowerModeAreIndependent() {
        let states: [(ProcessInfo.ThermalState, String)] = [
            (.nominal, "正常"), (.fair, "偏暖"), (.serious, "高温"), (.critical, "危急")
        ]
        for (state, label) in states {
            XCTAssertEqual(sample(thermal: state).display.thermal.value, label)
        }
        XCTAssertEqual(sample(thermal: .critical, lowPower: false).display.power.value, "已关闭")
        XCTAssertEqual(sample(thermal: nil, lowPower: true).display.power.value, "已开启")
        XCTAssertEqual(sample(thermal: .fair, lowPower: nil).display.power.value, "—")
    }

    func testReadSamplesPublicSystemValuesWithoutRequiringVolumeAccess() {
        let vitals = MachineVitals.read()
        XCTAssertEqual(vitals.logicalCoreCount, ProcessInfo.processInfo.processorCount)
        XCTAssertEqual(vitals.memoryBytes, ProcessInfo.processInfo.physicalMemory)
        XCTAssertNotNil(vitals.uptime)
        XCTAssertNotNil(vitals.isLowPowerModeEnabled)
        if let used = vitals.diskPercentUsed {
            XCTAssertTrue((0...100).contains(used))
        } else {
            XCTAssertEqual(vitals.display.disk.value, "—")
        }
    }
}
