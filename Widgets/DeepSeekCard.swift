import SwiftUI

struct DeepSeekCard: View {
    let snapshot: WidgetPresentation
    private var unit: String {
        switch snapshot.deepSeek?.currencyCode {
        case "CNY": "元"
        case "USD": "美元"
        case let code?: code
        case nil: "费用"
        }
    }

    var body: some View {
        let data = snapshot.deepSeek
        let points = snapshot.points(.costs, days: 5)
        VStack(alignment: .leading, spacing: 11) {
            WidgetHeader(service: .deepSeek, snapshot: snapshot)
            HStack(alignment: .top, spacing: 13) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("可用余额").font(.system(size: 10, weight: .medium)).foregroundStyle(WidgetInk.secondary)
                    let amount = DisplayFormat.money(data?.balance, currency: data?.currencyCode)
                    Text(amount)
                        .accessibilityLabel(DisplayFormat.spoken(amount))
                        .font(.system(size: 24, weight: .semibold, design: .rounded)).monospacedDigit()
                        .foregroundStyle(WidgetInk.primary).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    DeepSeekCostRow(title: "V4.1 Flash", value: data?.flashMonthCost, currency: data?.currencyCode)
                    DeepSeekCostRow(title: "V4 Pro", value: data?.proMonthCost, currency: data?.currencyCode)
                }.frame(width: 118)
                Rectangle().fill(WidgetInk.line).frame(width: 0.5)
                VStack(alignment: .leading, spacing: 6) {
                    UsageChartHeading(title: "近 5 天 · " + unit, points: points, unit: .money)
                    UsageChart(points: points, accent: WidgetService.deepSeek.accent, unit: .money, compact: true)
                }
            }.frame(maxHeight: .infinity)
        }
        .padding(14).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WidgetSurface(service: .deepSeek) }
    }
}

struct DeepSeekCostRow: View {
    let title: String
    let value: Double?
    let currency: String?
    var body: some View {
        HStack(spacing: 3) {
            Text(title).foregroundStyle(WidgetInk.secondary)
            Spacer(minLength: 1)
            Text("本月").foregroundStyle(WidgetInk.muted)
            let amount = DisplayFormat.money(value, currency: currency)
            Text(amount).foregroundStyle(WidgetInk.primary).monospacedDigit()
                .accessibilityLabel(DisplayFormat.spoken(amount))
        }.font(.system(size: 8.5, weight: .medium)).lineLimit(1).accessibilityElement(children: .combine)
    }
}
