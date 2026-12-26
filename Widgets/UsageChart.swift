import SwiftUI

struct UsageChart: View {
    let points: [WidgetUsageDay]
    let accent: Color
    var unit = DisplayFormat.UsageUnit.tokens
    var compact = false
    var usesSolidFill = false

    private var barFill: AnyShapeStyle {
        if usesSolidFill { return AnyShapeStyle(accent) }
        return AnyShapeStyle(LinearGradient(colors: [accent, accent.opacity(0.38)], startPoint: .top, endPoint: .bottom))
    }

    private var spokenSeries: String {
        points.map { point in
            let date = point.date.formatted(date: .abbreviated, time: .omitted)
            return date + "，" + DisplayFormat.spoken(unit.text(point.value))
        }.joined(separator: "；")
    }

    var body: some View {
        let peak = points.compactMap(\.value).max()
        let maximum = unit == .percent ? 100 : max(peak ?? 0, 1)
        VStack(spacing: 5) {
            GeometryReader { geometry in
                if peak == nil {
                    Text("暂无用量数据").font(.system(size: compact ? 10 : 12, weight: .medium))
                        .foregroundStyle(WidgetInk.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    HStack(alignment: .bottom, spacing: compact ? 5 : 10) {
                        ForEach(points, id: \.date) { point in
                            VStack(spacing: 4) {
                                if let ratio = UsageStatistics.fraction(point.value, of: maximum) {
                                    Text(unit.text(point.value)).font(.system(size: compact ? 8 : 9, weight: .medium))
                                        .foregroundStyle(WidgetInk.secondary).lineLimit(1).minimumScaleFactor(0.75)
                                    RoundedRectangle(cornerRadius: compact ? 2 : 4)
                                        .fill(barFill)
                                        .frame(width: compact ? 13 : 17, height: ratio == 0 ? 1 : max(2, (geometry.size.height - 20) * ratio))
                                } else {
                                    Text("—").font(.system(size: 10)).foregroundStyle(WidgetInk.muted)
                                }
                            }.frame(maxWidth: .infinity)
                        }
                    }
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .background(alignment: .center) { Rectangle().fill(WidgetInk.line).frame(height: 0.5) }
                }
            }
            HStack(spacing: compact ? 5 : 10) {
                ForEach(points, id: \.date) { point in
                    Text(point.date.formatted(.dateTime.month(.twoDigits).day(.twoDigits)))
                        .font(.system(size: 8)).foregroundStyle(WidgetInk.muted)
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(peak == nil ? "暂无用量数据" : spokenSeries)
    }
}

struct UsageChartHeading: View {
    let title: String
    let points: [WidgetUsageDay]
    var unit = DisplayFormat.UsageUnit.tokens

    var body: some View {
        let average = unit.text(UsageStatistics.average(points.map(\.value)))
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(WidgetInk.secondary)
            Spacer(minLength: 2)
            Text("日均 " + average)
                .accessibilityLabel("日均 " + DisplayFormat.spoken(average))
                .font(.system(size: 9, weight: .medium)).foregroundStyle(WidgetInk.muted).monospacedDigit()
        }
        .lineLimit(1).minimumScaleFactor(0.75)
    }
}

struct UsageOverviewCard: View {
    let snapshot: WidgetPresentation
    let service: WidgetService

    var body: some View {
        let points = snapshot.points(.tokens, days: 7)
        VStack(alignment: .leading, spacing: 8) {
            WidgetHeader(service: service, snapshot: snapshot, showsResetCount: true)
            QuotaDisplayRow(title: "5 小时剩余", quota: snapshot.fiveHour, accent: service.accent)
            QuotaDisplayRow(title: "每周剩余", quota: snapshot.weekly, accent: service.accent)
            if service == .claude {
                let fable = snapshot.fable
                HStack(spacing: 5) {
                    Text("Fable 专属")
                    Text(fable.percentText + " · " + fable.level.label).foregroundStyle(fable.tint(service.accent))
                    Spacer(minLength: 2)
                    Text(fable.resetShort)
                }
                .font(.system(size: 10, weight: .medium)).foregroundStyle(WidgetInk.secondary)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Fable 专属")
                .accessibilityValue(fable.accessibilityValue)
            }
            Rectangle().fill(WidgetInk.line).frame(height: 0.5).padding(.top, 2)
            UsageChartHeading(title: "近 7 天用量 · Token", points: points).padding(.top, 2)
            UsageChart(points: points, accent: service.accent)
        }
        .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 17)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: service) }
    }
}
