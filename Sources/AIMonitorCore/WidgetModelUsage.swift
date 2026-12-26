import Foundation

public struct WidgetModelUsage: Sendable, Equatable {
    public let name: String
    public let value: Double?

    public init(name: String, value: Double?) {
        self.name = WidgetDisplayValidation.text(name, maximumLength: 80) ?? "未命名模型"
        self.value = WidgetDisplayValidation.nonnegative(value)
    }
}

extension CreditDisplayData {
    /// Keep the legend and ring in sync, even for long lists. Preserve provider order.
    public var chartModels: [WidgetModelUsage] {
        guard models.count > 3 else { return models }
        let other = UsageStatistics.total(models.dropFirst(2).map(\.value))
        return Array(models.prefix(2)) + [WidgetModelUsage(name: "其他模型", value: other)]
    }
}
