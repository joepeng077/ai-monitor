import SwiftUI

enum WidgetService {
    case codex, claude, claudeSmall, deepSeek, workBuddy, gemini, grok, doubao, mac
    var title: String {
        switch self {
        case .codex: "Codex"
        case .claude, .claudeSmall: "Claude"
        case .deepSeek: "DeepSeek"
        case .workBuddy: "WorkBuddy"
        case .gemini: "Gemini"
        case .grok: "Grok Bot"
        case .doubao: "豆包工作"
        case .mac: "Mac 状态"
        }
    }
    var symbol: String {
        switch self {
        case .codex: "terminal.fill"
        case .claude, .claudeSmall: "sparkle"
        case .deepSeek: "waveform.path"
        case .workBuddy: "square.stack.3d.up.fill"
        case .gemini: "sparkle"
        case .grok: "bolt.fill"
        case .doubao: "bubble.left.and.bubble.right.fill"
        case .mac: "chart.bar.fill"
        }
    }
    var accent: Color {
        switch self {
        case .codex: Color(red: 0.64, green: 0.46, blue: 0.94)
        case .claude, .claudeSmall: Color(red: 0.92, green: 0.43, blue: 0.28)
        case .deepSeek: Color(red: 0.34, green: 0.52, blue: 0.97)
        case .workBuddy: Color(red: 0.22, green: 0.75, blue: 0.64)
        case .gemini: Color(red: 54.0 / 255, green: 136.0 / 255, blue: 254.0 / 255)
        case .grok: Color.white.opacity(0.88)
        case .doubao: Color(red: 123.0 / 255, green: 186.0 / 255, blue: 255.0 / 255)
        case .mac: Color(red: 0.27, green: 0.77, blue: 0.66)
        }
    }
}

enum WidgetInk {
    static let primary = Color.white.opacity(0.94)
    static let secondary = Color.white.opacity(0.76)
    static let muted = Color.white.opacity(0.62)
    static let line = Color.white.opacity(0.10)
}

struct WidgetSurface: View {
    let service: WidgetService
    var body: some View {
        switch service {
        case .grok:
            Color(red: 0.102, green: 0.110, blue: 0.122)
        case .doubao:
            Color(red: 0.090, green: 0.095, blue: 0.105)
        default:
            LinearGradient(colors: [Color(red: 0.16, green: 0.16, blue: 0.18), Color(red: 0.085, green: 0.09, blue: 0.10)], startPoint: .topLeading, endPoint: .bottomTrailing)
                .overlay { LinearGradient(colors: [service.accent.opacity(0.10), .clear], startPoint: .topLeading, endPoint: .bottomTrailing) }
        }
    }
}

struct WidgetHeader: View {
    let service: WidgetService
    let snapshot: WidgetPresentation
    var showsResetCount = false
    var compact = false

    private var plan: String? {
        switch service {
        case .gemini: snapshot.geminiAccountPlan
        case .doubao: snapshot.doubaoAccountPlan
        case .grok, .mac: nil
        default: snapshot.accountPlan
        }
    }

    private var compactLabel: String {
        if snapshot.freshness.state == .fresh, let plan { return plan }
        return snapshot.compactUpdate
    }

    var body: some View {
        HStack(spacing: compact ? 4 : 6) {
            Image(systemName: service.symbol).font(.system(size: compact ? 13 : 16, weight: .semibold))
                .foregroundStyle(service.accent).accessibilityHidden(true)
            Text(service.title).font(.system(size: compact ? 13 : 15, weight: .semibold)).fixedSize()
            if !compact, let plan {
                Text(plan).font(.system(size: 10, weight: .semibold))
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(.white.opacity(0.07), in: Capsule()).foregroundStyle(WidgetInk.secondary)
                    .accessibilityLabel("套餐 \(plan)")
            }
            if showsResetCount {
                Text(snapshot.resetCountText).font(.system(size: 9, weight: .medium))
                    .monospacedDigit().padding(.horizontal, 5).padding(.vertical, 2)
                    .background(service.accent.opacity(0.13), in: Capsule()).foregroundStyle(WidgetInk.secondary)
                    .accessibilityLabel(snapshot.availableResetCount == nil ? "可重置次数未知" : snapshot.resetCountText)
            }
            Spacer(minLength: 1)
            Text(compact ? compactLabel : snapshot.updateText)
                .font(.system(size: compact ? 9 : 10, weight: .medium))
                .foregroundStyle(WidgetInk.secondary).monospacedDigit()
                .layoutPriority(1)
                .accessibilityLabel(compact ? plan.map { "套餐 \($0)，\(snapshot.updateText)" } ?? snapshot.updateText : snapshot.updateText)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .foregroundStyle(WidgetInk.primary).frame(height: compact ? 18 : 22)
    }
}
