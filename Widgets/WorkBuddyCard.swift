import SwiftUI
import WidgetKit

struct WorkBuddyFamilyCard: View {
    @Environment(\.widgetFamily) private var family
    let snapshot: WidgetPresentation
    var body: some View {
        WorkBuddyCard(snapshot: snapshot, compact: family == .systemMedium)
    }
}

struct WorkBuddyCard: View {
    let snapshot: WidgetPresentation
    var compact = false

    private var data: CreditDisplayData { snapshot.credits ?? CreditDisplayData() }
    private var spokenBalance: String {
        let quota = snapshot.creditQuota
        let balance = DisplayFormat.spoken(DisplayFormat.compact(data.remaining))
        let used = DisplayFormat.spoken(DisplayFormat.compact(data.used))
        let ratio = quota.level == .unknown ? "剩余比例未知" : quota.accessibilityValue
        return "剩余积分\(balance)，已用积分\(used)，" + (quota.level == .unknown ? ratio + "，" + quota.resetText : ratio)
    }

    var body: some View {
        let quota = snapshot.creditQuota
        VStack(alignment: .leading, spacing: 12) {
            WidgetHeader(service: .workBuddy, snapshot: snapshot)
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(quota.level == .unknown ? "积分余额" : "积分余额 · " + quota.level.label)
                        .font(.system(size: 11, weight: .semibold)).foregroundStyle(WidgetInk.secondary)
                    Text(quota.resetShort)
                        .font(.system(size: 10)).foregroundStyle(WidgetInk.muted).lineLimit(1)
                }
                Spacer(minLength: 3)
                VStack(alignment: .trailing, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(DisplayFormat.compact(data.remaining)).lineLimit(1).minimumScaleFactor(0.7).font(.system(size: 23, weight: .semibold, design: .rounded)).monospacedDigit()
                        Text("积分").font(.system(size: 9)).foregroundStyle(WidgetInk.muted)
                    }.foregroundStyle(WidgetInk.primary)
                    Text("已用 " + DisplayFormat.compact(data.used) + " 积分")
                        .font(.system(size: 8.5)).foregroundStyle(WidgetInk.muted).monospacedDigit()
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("积分余额")
            .accessibilityValue(spokenBalance)
            QuotaSegments(quota: quota, accent: WidgetService.workBuddy.accent)
            if !compact {
                Rectangle().fill(WidgetInk.line).frame(height: 0.5).padding(.vertical, 3)
                HStack(alignment: .top, spacing: 16) {
                    CreditDailyList(points: snapshot.points(.credits, days: 7)).frame(maxWidth: .infinity)
                    CreditModelChart(models: data.chartModels).frame(maxWidth: .infinity)
                }.frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 15)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background { WidgetSurface(service: .workBuddy) }
    }
}

struct CreditDailyList: View {
    let points: [WidgetUsageDay]
    private var maximum: Double { max(points.compactMap(\.value).max() ?? 0, 1) }
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("积分消耗 · 近 7 天").font(.system(size: 10.5, weight: .semibold)).foregroundStyle(WidgetInk.secondary)
                .padding(.bottom, 3)
            ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                HStack(spacing: 5) {
                    Text(point.date.formatted(.dateTime.month(.twoDigits).day(.twoDigits)))
                        .font(.system(size: 8)).foregroundStyle(WidgetInk.muted).frame(width: 30, alignment: .leading)
                    GeometryReader { geometry in
                        Capsule().fill(.white.opacity(0.035))
                            .overlay(alignment: .leading) {
                                if let ratio = UsageStatistics.fraction(point.value, of: maximum) {
                                    Capsule().fill(WidgetService.workBuddy.accent.opacity(0.65))
                                        .frame(width: geometry.size.width * ratio)
                                }
                            }
                    }.frame(height: 5)
                    Text(DisplayFormat.compact(point.value)).font(.system(size: 8)).foregroundStyle(WidgetInk.secondary)
                        .monospacedDigit().lineLimit(1).frame(minWidth: 10, alignment: .trailing)
                }.frame(height: 11)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(point.date.formatted(date: .abbreviated, time: .omitted))
                .accessibilityValue(DisplayFormat.spoken(DisplayFormat.compact(point.value)))
            }
        }
    }
}

struct CreditModelChart: View {
    let models: [WidgetModelUsage]
    private var total: Double? {
        UsageStatistics.total(models.map(\.value))
    }
    private var segments: [CreditModelArc] {
        guard let total, total > 0 else { return [] }
        var cursor = 0.0
        return models.enumerated().map { index, model in
            let start = cursor
            cursor = min(1, cursor + (UsageStatistics.fraction(model.value, of: total) ?? 0))
            return CreditModelArc(index: index, start: start, end: cursor)
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("模型用量").font(.system(size: 10.5, weight: .semibold)).foregroundStyle(WidgetInk.secondary)
            ZStack {
                Circle().stroke(.white.opacity(0.07), lineWidth: 10)
                ForEach(segments, id: \.index) { segment in
                    Circle().trim(from: segment.start, to: segment.end)
                        .stroke(WidgetService.workBuddy.accent.opacity(max(0.30, 1 - Double(segment.index) * 0.18)), style: StrokeStyle(lineWidth: 10, lineCap: .butt))
                        .rotationEffect(.degrees(-90))
                }
                VStack(spacing: 2) {
                    Text(DisplayFormat.compact(total)).lineLimit(1).minimumScaleFactor(0.65).font(.system(size: 18, weight: .semibold, design: .rounded)).foregroundStyle(WidgetInk.primary)
                    Text("近 7 天").font(.system(size: 8)).foregroundStyle(WidgetInk.muted)
                }
            }.frame(width: 86, height: 86).frame(maxWidth: .infinity)
                .padding(.vertical, 3)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(total == nil ? "模型用量尚未提供" : "模型用量合计 \(DisplayFormat.compact(total))")
            if models.isEmpty {
                Text("暂无模型数据").font(.system(size: 8.5)).foregroundStyle(WidgetInk.muted)
                    .frame(maxWidth: .infinity)
            } else {
                ForEach(Array(models.enumerated()), id: \.offset) { index, model in
                    HStack(spacing: 4) {
                        Circle().fill(WidgetService.workBuddy.accent.opacity(max(0.30, 1 - Double(index) * 0.18)))
                            .frame(width: 4, height: 4).accessibilityHidden(true)
                        Text(model.name).lineLimit(1)
                        Spacer(minLength: 1)
                        Text(DisplayFormat.compact(model.value)).monospacedDigit()
                            .accessibilityLabel(DisplayFormat.spoken(DisplayFormat.compact(model.value)))
                    }.font(.system(size: 7.5)).foregroundStyle(WidgetInk.secondary).accessibilityElement(children: .combine)
                }
            }
        }
    }
}

struct CreditModelArc {
    let index: Int
    let start: Double
    let end: Double
}
