import SwiftUI
import WidgetKit

struct PublicWidgetMoment: TimelineEntry {
    let date: Date
    var snapshot: WidgetPresentation { PublicWidgetSnapshot.empty.presentation(at: date) }
}

/// Disabled account charts need a new date axis only at the next local day boundary.
struct PublicWidgetTimeline: TimelineProvider {
    func placeholder(in context: Context) -> PublicWidgetMoment { .init(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (PublicWidgetMoment) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PublicWidgetMoment>) -> Void) {
        let now = Date.now
        let midnight = Calendar.current.dateInterval(of: .day, for: now)?.end
        completion(Timeline(entries: [.init(date: now)], policy: midnight.map(TimelineReloadPolicy.after) ?? .never))
    }
}

struct MacMoment: TimelineEntry {
    let date: Date
    let sample: VitalsSample
}

struct MacTimeline: TimelineProvider {
    func placeholder(in context: Context) -> MacMoment {
        let now = Date.now
        return MacMoment(date: now, sample: VitalsSample(vitals: .unknown, refreshedAt: now))
    }

    func getSnapshot(in context: Context, completion: @escaping (MacMoment) -> Void) {
        let sample = VitalsSample.read()
        completion(MacMoment(date: sample.refreshedAt, sample: sample))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MacMoment>) -> Void) {
        let sample = VitalsSample.read()
        let entries = sample.timelineDates.map { MacMoment(date: $0, sample: sample) }
        completion(Timeline(entries: entries, policy: .after(sample.nextRefresh)))
    }
}

struct CodexSummaryWidget: Widget {
    let kind = "io.github.joepeng077.aimonitor.codex"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PublicWidgetTimeline()) { entry in
            CodexFamilyCard(snapshot: entry.snapshot)
                .containerBackground(for: .widget) { WidgetSurface(service: .codex) }
        }
        .configurationDisplayName("Codex 总览")
        .description("5 小时与每周额度，以及最近完整自然日的 Token 用量。账户读取未启用。")
        .supportedFamilies([.systemMedium, .systemLarge]).contentMarginsDisabled()
    }
}

struct CodexFiveDayWidget: Widget {
    let kind = "io.github.joepeng077.aimonitor.codex.fiveDay"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PublicWidgetTimeline()) { entry in
            CodexFiveDayCard(snapshot: entry.snapshot)
                .containerBackground(for: .widget) { WidgetSurface(service: .codex) }
        }
        .configurationDisplayName("Codex 双限额与五日用量")
        .description("双额度、各自重置时间与近 5 天 Token 用量。账户读取未启用。")
        .supportedFamilies([.systemMedium]).contentMarginsDisabled()
    }
}

struct CodexSquareWidget: Widget {
    let kind = "io.github.joepeng077.aimonitor.codex.square"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PublicWidgetTimeline()) { entry in
            CodexSquareCard(snapshot: entry.snapshot)
                .containerBackground(for: .widget) { WidgetSurface(service: .codex) }
        }
        .configurationDisplayName("Codex 剩余额度")
        .description("在小方格显示 5 小时或每周剩余额度及重置时间。账户读取未启用。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

struct GeminiOverviewWidget: Widget {
    let kind = "io.github.joepeng077.aimonitor.gemini"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PublicWidgetTimeline()) { entry in
            GeminiCard(snapshot: entry.snapshot)
                .containerBackground(for: .widget) { WidgetSurface(service: .gemini) }
        }
        .configurationDisplayName("Gemini 额度总览")
        .description("5 小时及每周额度与近 5 天 Token 用量。账户读取未启用。")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

struct GrokWeeklyWidget: Widget {
    let kind = "io.github.joepeng077.aimonitor.grok.weekly"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PublicWidgetTimeline()) { entry in
            GrokCard(snapshot: entry.snapshot)
                .containerBackground(for: .widget) { WidgetSurface(service: .grok) }
        }
        .configurationDisplayName("Grok Bot 周额度")
        .description("剩余周额度和重置时间。账户读取未启用。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

struct DoubaoQuotaWidget: Widget {
    let kind = "io.github.joepeng077.aimonitor.doubao"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PublicWidgetTimeline()) { entry in
            DoubaoCard(snapshot: entry.snapshot)
                .containerBackground(for: .widget) { WidgetSurface(service: .doubao) }
        }
        .configurationDisplayName("豆包工作 额度总览")
        .description("每月额度剩余、重置时间与近 5 天月额度已用比例。账户读取未启用。")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

struct ClaudeStatusWidget: Widget {
    let kind = "io.github.joepeng077.aimonitor.claude"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PublicWidgetTimeline()) { entry in
            ClaudeDualCard(snapshot: entry.snapshot)
                .containerBackground(for: .widget) { WidgetSurface(service: .claude) }
        }
        .configurationDisplayName("Claude 双额度")
        .description("两行电池显示 5 小时与每周剩余额度。账户读取未启用。")
        .supportedFamilies([.systemMedium]).contentMarginsDisabled()
    }
}

struct ClaudeSmallWidget: Widget {
    let kind = "io.github.joepeng077.aimonitor.claude.small"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PublicWidgetTimeline()) { entry in
            ClaudeSmallCard(snapshot: entry.snapshot)
                .containerBackground(for: .widget) { WidgetSurface(service: .claudeSmall) }
        }
        .configurationDisplayName("Claude 用量")
        .description("紧凑显示两组额度及重置时间。账户读取未启用。")
        .supportedFamilies([.systemSmall]).contentMarginsDisabled()
    }
}

struct ClaudeOverviewWidget: Widget {
    let kind = "io.github.joepeng077.aimonitor.claude.overview"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PublicWidgetTimeline()) { entry in
            ClaudeOverviewCard(snapshot: entry.snapshot)
                .containerBackground(for: .widget) { WidgetSurface(service: .claude) }
        }
        .configurationDisplayName("Claude 总览")
        .description("双额度、Fable 专属额度、重置次数与 7 日 Token 用量。账户读取未启用。")
        .supportedFamilies([.systemLarge]).contentMarginsDisabled()
    }
}

struct ClaudeSquareWidget: Widget {
    let kind = "io.github.joepeng077.aimonitor.claude.square"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PublicWidgetTimeline()) { entry in
            ClaudeSquareCard(snapshot: entry.snapshot)
                .containerBackground(for: .widget) { ClaudeSquareBackground() }
        }
        .configurationDisplayName("Claude 剩余额度")
        .description("在小方格显示 5 小时和每周剩余额度及重置时间。账户读取未启用。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

struct DeepSeekBalanceWidget: Widget {
    let kind = "io.github.joepeng077.aimonitor.deepseek"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PublicWidgetTimeline()) { entry in
            DeepSeekCard(snapshot: entry.snapshot)
                .containerBackground(for: .widget) { WidgetSurface(service: .deepSeek) }
        }
        .configurationDisplayName("DeepSeek 余额与五日消耗")
        .description("余额、Flash 与 Pro 月费用、最近 5 天费用。账户读取未启用。")
        .supportedFamilies([.systemMedium]).contentMarginsDisabled()
    }
}

struct WorkBuddyCreditsWidget: Widget {
    let kind = "io.github.joepeng077.aimonitor.workbuddy"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PublicWidgetTimeline()) { entry in
            WorkBuddyFamilyCard(snapshot: entry.snapshot)
                .containerBackground(for: .widget) { WidgetSurface(service: .workBuddy) }
        }
        .configurationDisplayName("WorkBuddy 用量")
        .description("积分余额、近 7 天消耗与模型分布。账户读取未启用。")
        .supportedFamilies([.systemMedium, .systemLarge]).contentMarginsDisabled()
    }
}

struct MacVitalsWidget: Widget {
    let kind = VitalsSample.widgetKind
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MacTimeline()) { entry in
            MacVitalsCard(sample: entry.sample, now: entry.date)
                .containerBackground(for: .widget) { WidgetSurface(service: .mac) }
        }
        .configurationDisplayName("Mac 状态")
        .description("查看 CPU 逻辑核心、物理内存、系统盘、唤醒时长、热状态与低电量模式。")
        .supportedFamilies([.systemMedium]).contentMarginsDisabled()
    }
}

@main
struct MonitorWidgets: WidgetBundle {
    var body: some Widget {
        MacVitalsWidget()
        DeepSeekBalanceWidget()
        WorkBuddyCreditsWidget()
        ClaudeSmallWidget()
        ClaudeStatusWidget()
        ClaudeOverviewWidget()
        ClaudeSquareWidget()
        CodexSummaryWidget()
        CodexFiveDayWidget()
        CodexSquareWidget()
        GeminiOverviewWidget()
        GrokWeeklyWidget()
        DoubaoQuotaWidget()
    }
}
