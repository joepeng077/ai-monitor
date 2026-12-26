import AppKit
import SwiftUI

// Only this command-line target constructs fixtures. No app entry point or timeline is linked.
private struct Fixtures {
    let populated: Bool
    static let zone = TimeZone(identifier: "Asia/Shanghai")!
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }()
    static let now = calendar.date(from: DateComponents(year: 2026, month: 6, day: 18, hour: 13, minute: 32))!
    private var observed: Date { Self.now.addingTimeInterval(-120) }

    func sample(age: Double) -> VitalsSample {
        let metrics = MachineVitals(
            logicalCoreCount: 12, memoryBytes: 24 * 1_073_741_824,
            freeDiskBytes: 187_500_000_000, totalDiskBytes: 512_000_000_000,
            uptime: 193_740, thermalState: .fair, isLowPowerModeEnabled: false
        )
        return VitalsSample(vitals: populated ? metrics : .unknown, refreshedAt: Self.now.addingTimeInterval(-age))
    }

    func items(_ values: [Double?], today: Bool = false) -> [WidgetUsageDay] {
        values.enumerated().map { i, value in
            let offset = i - values.count + (today ? 1 : 0)
            return WidgetUsageDay(date: Self.calendar.date(byAdding: .day, value: offset, to: observed)!, value: value)
        }
    }

    func quota(_ percentage: Double, minutes: Double) -> WidgetQuota {
        WidgetQuota(remainingPercent: percentage, resetsAt: Self.now.addingTimeInterval(minutes * 60))
    }

    var snapshot: WidgetPresentation {
        guard populated else { return PublicWidgetSnapshot.empty.presentation(at: Self.now, calendar: Self.calendar) }
        let credits = CreditDisplayData(
            remaining: 350, used: 650, total: 1_000, nextCycle: Self.now.addingTimeInterval(4 * 86_400),
            dailyCosts: items([12, 8, 16, 2, 0, 25, 14]),
            models: [
                WidgetModelUsage(name: "Atlas", value: 42),
                WidgetModelUsage(name: "River", value: 23),
                WidgetModelUsage(name: "Pine", value: 12)
            ]
        )
        let expenses = DeepSeekDisplayData(
            balance: 147.8, flashMonthCost: 16.51, proMonthCost: 34.79,
            dailyCosts: items([0.005, 7.52, 2.64, 6.19, 3.42])
        )
        return PublicWidgetSnapshot(
            accountPlan: "Demo", refreshedAt: observed,
            fiveHour: quota(16.4, minutes: 93), weekly: quota(73, minutes: 3_750),
            fable: quota(28, minutes: 1_189), availableResetCount: 2,
            dailyUsage: items([65_000, 0, 9_900, 35_000, 71_000, 20_000, 42_000]),
            deepSeek: expenses, credits: credits,
            geminiFiveHour: quota(84.5, minutes: 235), geminiWeekly: quota(23, minutes: 5_290),
            geminiAccountPlan: "Demo", geminiUsageDays: items([23_800, 71_000, nil, 56_000, 24_000], today: true),
            grokWeekly: quota(11.7, minutes: 1_560), grokQuotaScope: "shared",
            doubaoMonthly: quota(35, minutes: 18_000), doubaoAccountPlan: "示例",
            doubaoUsedDays: items([34, 45, 54, 61, 65], today: true)
        ).presentation(at: Self.now, calendar: Self.calendar)
    }

    var single: WidgetPresentation {
        let snapshot: PublicWidgetSnapshot = populated
            ? .init(accountPlan: "Demo", refreshedAt: observed, fiveHour: quota(0.2, minutes: 0.5)) : .empty
        return snapshot.presentation(at: Self.now, calendar: Self.calendar)
    }
}

private extension View {
    func tile(small: Bool = false, large: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return frame(width: small ? 155 : 329, height: large ? 345 : 155)
            .background(Color(white: 0.11))
            .clipShape(shape)
            .overlay(shape.strokeBorder(.white.opacity(0.10), lineWidth: 0.75))
    }
}

private struct CardSheet: View {
    let fixtures: Fixtures
    let snapshot: WidgetPresentation
    init(populated: Bool) {
        let data = Fixtures(populated: populated)
        fixtures = data
        snapshot = data.snapshot
    }

    var body: some View {
        VStack(spacing: 19) {
            HStack(alignment: .firstTextBaseline) {
                Text("AI Monitor").font(.system(size: 25, weight: .bold, design: .rounded))
                Spacer()
                Text(fixtures.populated ? "虚构数据 · 仅供离屏检查" : "账户未启用 · 本机指标缺失")
                    .font(.headline)
            }
            HStack(spacing: 19) {
                MacVitalsCard(sample: fixtures.sample(age: 120), now: Fixtures.now).tile()
                MacVitalsCard(sample: fixtures.sample(age: 300), now: Fixtures.now).tile()
                MacVitalsCard(sample: fixtures.sample(age: 900), now: Fixtures.now).tile()
            }
            HStack(spacing: 19) {
                CodexFiveDayCard(snapshot: snapshot).tile()
                ClaudeDualCard(snapshot: snapshot).tile()
                WorkBuddyCard(snapshot: snapshot, compact: true).tile()
            }
            HStack(spacing: 19) {
                CodexOverviewCard(snapshot: snapshot).tile(large: true)
                ClaudeOverviewCard(snapshot: snapshot).tile(large: true)
                WorkBuddyCard(snapshot: snapshot, compact: false).tile(large: true)
            }
            HStack(spacing: 19) {
                GeminiCard(snapshot: snapshot).tile()
                DeepSeekCard(snapshot: snapshot).tile()
                DoubaoBarCard(snapshot: snapshot).tile()
            }
            HStack(spacing: 19) {
                CodexSquareCard(snapshot: snapshot).tile(small: true)
                CodexSquareCard(snapshot: fixtures.single).tile(small: true)
                ClaudeSmallCard(snapshot: snapshot).tile(small: true)
                ClaudeSquareCard(snapshot: snapshot).background { ClaudeSquareBackground() }.tile(small: true)
                GrokCard(snapshot: snapshot).tile(small: true)
                DoubaoSquareCard(snapshot: snapshot).tile(small: true)
            }
            HStack {
                Text("SwiftUI  /  ImageRenderer").fontWeight(.semibold)
                Spacer()
                Text("155 × 155 pt    ·    329 × 155 pt    ·    329 × 345 pt")
            }.font(.caption.monospaced()).foregroundStyle(.secondary)
        }
        .frame(width: 1025)
        .padding(28)
        .background(LinearGradient(colors: [Color(red: 0.10, green: 0.15, blue: 0.20), Color(white: 0.048)], startPoint: .topLeading, endPoint: .bottomTrailing))
        .environment(\.colorScheme, .dark)
    }
}

private struct MenuSheet: View {
    let fixtures = Fixtures(populated: true)
    var body: some View {
        VStack(spacing: 16) {
            Text("菜单静态部件 · 虚构数据 · 无按钮动作").font(.headline)
            HStack(spacing: 18) {
                panel(age: 120, scheme: .light)
                panel(age: 300, scheme: .dark)
                panel(age: 900, scheme: .dark)
            }
        }.padding(24).background(Color(white: 0.14)).environment(\.colorScheme, .dark)
    }

    private func panel(age: Double, scheme: ColorScheme) -> some View {
        MonitorPanel(sample: fixtures.sample(age: age), now: Fixtures.now,
                     phase: age == 300 ? .refreshing : age == 120 ? .refreshed : .idle,
                     refresh: {}, quit: {})
            .background(Color(white: scheme == .light ? 0.96 : 0.19), in: RoundedRectangle(cornerRadius: 14))
            .environment(\.colorScheme, scheme)
    }
}

@main
@MainActor
private enum RenderCheck {
    static func save(_ view: some View, to file: String) throws {
        let renderer = ImageRenderer(content: view.environment(\.locale, Locale(identifier: "zh_CN"))
            .environment(\.calendar, Fixtures.calendar).environment(\.timeZone, Fixtures.zone))
        renderer.scale = CommandLine.arguments.contains("--1x") ? 1 : 2
        guard let image = renderer.cgImage,
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
        else { throw CocoaError(.fileWriteUnknown) }
        try png.write(to: URL(fileURLWithPath: "build/" + file), options: .atomic)
        print("build/\(file)   \(image.width) × \(image.height) px")
    }

    static func main() throws {
        try save(CardSheet(populated: false), to: "cards-empty.png")
        try save(CardSheet(populated: true), to: "cards-synthetic.png")
        try save(MenuSheet(), to: "menu-synthetic.png")
    }
}
