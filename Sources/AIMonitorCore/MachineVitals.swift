import Foundation

/// A single observation. A missing measurement must never look like zero.
public struct MachineVitals: Sendable, Equatable {
    public let logicalCoreCount: Int?
    public let memoryBytes: UInt64?
    public let freeDiskBytes: Int64?
    public let totalDiskBytes: Int64?
    /// Time the system has been awake since boot, excluding sleep.
    public let uptime: TimeInterval?
    public let thermalState: ProcessInfo.ThermalState?
    public let isLowPowerModeEnabled: Bool?

    public static let unknown = MachineVitals(
        logicalCoreCount: nil, memoryBytes: nil, freeDiskBytes: nil, totalDiskBytes: nil
    )

    public init(
        logicalCoreCount: Int?,
        memoryBytes: UInt64?,
        freeDiskBytes: Int64?,
        totalDiskBytes: Int64?,
        uptime: TimeInterval? = nil,
        thermalState: ProcessInfo.ThermalState? = nil,
        isLowPowerModeEnabled: Bool? = nil
    ) {
        self.logicalCoreCount = logicalCoreCount.flatMap { $0 > 0 ? $0 : nil }
        self.memoryBytes = memoryBytes.flatMap { $0 > 0 && Int64(exactly: $0) != nil ? $0 : nil }
        self.totalDiskBytes = totalDiskBytes.flatMap { $0 > 0 ? $0 : nil }
        if let total = self.totalDiskBytes, let freeDiskBytes, (0...total).contains(freeDiskBytes) {
            self.freeDiskBytes = freeDiskBytes
        } else {
            self.freeDiskBytes = nil
        }
        self.uptime = uptime.flatMap { $0.isFinite && $0 >= 0 && $0 < Double(Int.max) ? $0 : nil }
        self.thermalState = thermalState
        self.isLowPowerModeEnabled = isLowPowerModeEnabled
    }

    public static func read() -> MachineVitals {
        let process = ProcessInfo.processInfo
        let volume = try? FileManager.default.attributesOfFileSystem(forPath: "/")
        func bytes(_ key: FileAttributeKey) -> Int64? {
            guard let number = volume?[key] as? NSNumber else { return nil }
            return Int64(exactly: number)
        }
        return MachineVitals(
            logicalCoreCount: process.processorCount,
            memoryBytes: process.physicalMemory,
            freeDiskBytes: bytes(.systemFreeSize),
            totalDiskBytes: bytes(.systemSize),
            uptime: process.systemUptime,
            thermalState: process.thermalState,
            isLowPowerModeEnabled: process.isLowPowerModeEnabled
        )
    }

    /// Rounded to the nearest integer. The display also distinguishes nearly full/empty volumes.
    public var diskPercentUsed: Int? {
        guard let totalDiskBytes, let freeDiskBytes else { return nil }
        // Keep exact half-percent ties (e.g. 29/200). Even Int64.max × 100 fits this product.
        let used = UInt64(totalDiskBytes - freeDiskBytes)
        let total = UInt64(totalDiskBytes)
        let (whole, remainder) = total.dividingFullWidth(used.multipliedFullWidth(by: 100))
        return Int(whole) + (remainder * 2 >= total ? 1 : 0)
    }

    public var memoryText: String {
        guard let bytes = memoryBytes.flatMap(Int64.init(exactly:)) else { return "—" }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .memory)
    }

    public var display: VitalsDisplay { VitalsDisplay(self) }
}

/// Menu and widget share the same compact values and unabridged spoken descriptions.
public struct VitalsMetric: Sendable, Equatable {
    public let title: String
    public let value: String
    public let accessibilityLabel: String

    fileprivate init(_ title: String, _ value: String?, spokenTitle: String? = nil, spokenValue: String? = nil) {
        self.title = title
        self.value = value ?? "—"
        accessibilityLabel = "\(spokenTitle ?? title)，\(spokenValue ?? value ?? "未知")"
    }
}

public struct VitalsDisplay: Sendable, Equatable {
    public let cpu: VitalsMetric
    public let memory: VitalsMetric
    public let disk: VitalsMetric
    public let diskDetail: String
    public let uptime: VitalsMetric
    public let thermal: VitalsMetric
    public let power: VitalsMetric

    fileprivate init(_ vitals: MachineVitals) {
        cpu = VitalsMetric("CPU 逻辑核", vitals.logicalCoreCount.map { "\($0) 核" }, spokenTitle: "CPU 逻辑核心数")
        memory = VitalsMetric("物理内存", vitals.memoryBytes == nil ? nil : vitals.memoryText, spokenTitle: "物理内存总量")
        let free = vitals.freeDiskBytes.map(Self.capacity)
        let total = vitals.totalDiskBytes.map(Self.capacity)
        let percent = Self.diskPercent(vitals)
        diskDetail = "已用 \(percent?.short ?? "—") · 共 \(total ?? "—")"
        disk = VitalsMetric(
            "系统盘可用", free, spokenTitle: "系统盘可用空间",
            spokenValue: "\(free ?? "未知")，已用比例\(percent?.spoken ?? "未知")，总容量\(total ?? "未知")"
        )
        uptime = Self.awakeTime(vitals.uptime)
        thermal = VitalsMetric("热状态", vitals.thermalState.flatMap(Self.thermalLabel))
        power = VitalsMetric("低电量模式", vitals.isLowPowerModeEnabled.map { $0 ? "已开启" : "已关闭" })
    }

    private static func capacity(_ bytes: Int64) -> String {
        bytes == 0 ? "0 B" : ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    private static func diskPercent(_ vitals: MachineVitals) -> (short: String, spoken: String)? {
        guard let used = vitals.diskPercentUsed, let free = vitals.freeDiskBytes else { return nil }
        if used == 0 && free != vitals.totalDiskBytes { return ("<1%", "不足 1%") }
        if used == 100 && free > 0 { return (">99%", "超过 99%") }
        return ("\(used)%", "\(used)%")
    }

    private static func awakeTime(_ uptime: TimeInterval?) -> VitalsMetric {
        let title = "唤醒时长"
        let spokenTitle = "开机后累计唤醒时长"
        guard let uptime else { return VitalsMetric(title, nil, spokenTitle: spokenTitle) }
        if uptime < 60 {
            let value = uptime == 0 ? "0 分钟" : "不足 1 分钟"
            return VitalsMetric(title, value, spokenTitle: spokenTitle)
        }
        let minutes = Int(uptime) / 60
        let days = minutes / 1440
        let hours = minutes / 60 % 24
        let rest = minutes % 60
        let short: String
        if days > 0 {
            short = "\(days)天\(hours)时"
        } else if hours > 0 {
            short = "\(hours)时\(rest)分"
        } else {
            short = "\(rest)分钟"
        }
        let spoken = (days > 0 ? "\(days) 天 " : "") + (hours > 0 ? "\(hours) 小时 " : "") + "\(rest) 分钟"
        return VitalsMetric(title, short, spokenTitle: spokenTitle, spokenValue: spoken)
    }

    private static func thermalLabel(_ state: ProcessInfo.ThermalState) -> String? {
        switch state {
        case .nominal: "正常"
        case .fair: "偏暖"
        case .serious: "高温"
        case .critical: "危急"
        @unknown default: nil
        }
    }
}
