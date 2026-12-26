import SwiftUI

extension QuotaPresentation {
    func tint(_ accent: Color) -> Color {
        switch level {
        case .unknown: WidgetInk.muted
        case .critical: Color(red: 1, green: 0.46, blue: 0.44)
        case .low: Color(red: 1, green: 0.74, blue: 0.36)
        case .normal: accent
        }
    }
}

struct QuotaSegments: View {
    let quota: QuotaPresentation
    let accent: Color
    var count = 20
    var usesSolidFill = false

    var body: some View {
        let tint = quota.tint(accent)
        let fill = usesSolidFill ? AnyShapeStyle(tint) : AnyShapeStyle(tint.gradient)
        HStack(spacing: 2) {
            ForEach(0..<max(0, count), id: \.self) { index in
                GeometryReader { geometry in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(tint.opacity(quota.level == .unknown ? 0.08 : 0.16))
                        .overlay(alignment: .leading) {
                            if let fraction = quota.segmentFill(index: index, count: count) {
                                RoundedRectangle(cornerRadius: 2).fill(fill)
                                    .frame(width: geometry.size.width * fraction)
                            }
                        }
                }
            }
        }
        .padding(2).background(.black.opacity(0.14), in: RoundedRectangle(cornerRadius: 4))
        .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(.white.opacity(0.18), lineWidth: 0.7) }
        .frame(height: 12)
        .accessibilityHidden(true) // Every owner speaks the window, level and reset exactly once.
    }
}

struct QuotaDisplayRow: View {
    let title: String
    let quota: QuotaPresentation
    let accent: Color

    var body: some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(WidgetInk.secondary)
                    Text(quota.resetText).font(.system(size: 9, weight: .medium)).foregroundStyle(WidgetInk.muted)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                Spacer(minLength: 1)
                Text(quota.level.label).font(.system(size: 10, weight: .medium)).foregroundStyle(quota.tint(accent))
                Text(quota.percentText)
                    .font(.system(size: 21, weight: .semibold, design: .rounded))
                    .monospacedDigit().foregroundStyle(WidgetInk.primary).fixedSize()
            }
            QuotaSegments(quota: quota, accent: accent)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(quota.accessibilityValue)
    }
}

/// The same window fits a two-column overview, a square, or a featured single quota.
struct CompactQuotaBlock: View {
    let title: String
    let quota: QuotaPresentation
    var accent = WidgetService.codex.accent
    var usesSolidFill = false
    var featured = false

    var body: some View {
        VStack(alignment: .leading, spacing: featured ? 5 : 2) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(title).font(.system(size: featured ? 11 : 10, weight: .medium)).foregroundStyle(WidgetInk.secondary)
                Spacer(minLength: 0)
                if featured {
                    Text(quota.level.label).font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(quota.tint(accent))
                } else {
                    percent
                }
            }
            if featured { percent }
            QuotaSegments(quota: quota, accent: accent, count: 12, usesSolidFill: usesSolidFill)
            Text(resetLabel)
                .font(.system(size: featured ? 10 : 9, weight: .medium))
                .foregroundStyle(WidgetInk.secondary).monospacedDigit()
        }
        .lineLimit(1).minimumScaleFactor(0.78)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(quota.accessibilityValue)
    }

    private var resetLabel: String {
        if featured || quota.level == .unknown { return quota.resetShort }
        return "\(quota.level.label) · \(quota.resetShort)"
    }

    private var percent: some View {
        Text(quota.percentText)
            .font(.system(size: featured ? 36 : 16, weight: .semibold, design: .rounded))
            .monospacedDigit().foregroundStyle(WidgetInk.primary)
    }
}

struct DualWindowSquare: View {
    let snapshot: WidgetPresentation
    let service: WidgetService

    private var windows: [(title: String, quota: QuotaPresentation)] {
        [("5 小时剩余", snapshot.fiveHour), ("每周剩余", snapshot.weekly)].filter { $0.1.hasWindow }
    }

    var body: some View {
        let windows = windows
        VStack(alignment: .leading, spacing: 5) {
            WidgetHeader(service: service, snapshot: snapshot, compact: true)
            if windows.isEmpty {
                Spacer(minLength: 2)
                Text(snapshot.isDisabled ? "额度未启用" : "额度未知")
                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(WidgetInk.primary)
                Spacer(minLength: 2)
            } else {
                ForEach(windows, id: \.title) { window in
                    CompactQuotaBlock(title: window.title, quota: window.quota, accent: service.accent,
                                      featured: windows.count == 1)
                }
            }
        }
        .padding(.horizontal, 13).padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
