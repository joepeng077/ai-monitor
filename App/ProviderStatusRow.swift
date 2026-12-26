import SwiftUI

struct ProviderStatusRow: View {
    let display: MonitorPresentation
    let systemImage: String

    var body: some View {
        HStack(spacing: 10) {
            Label(display.source.displayName, systemImage: systemImage)
                .font(.subheadline)
                .fixedSize()
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                Text(display.statusText).font(.subheadline)
                Text(display.detailText).font(.caption)
                if let freshness = display.freshnessText {
                    Text(freshness).font(.caption.monospacedDigit())
                }
            }
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(display.accessibilityLabel)
    }
}
