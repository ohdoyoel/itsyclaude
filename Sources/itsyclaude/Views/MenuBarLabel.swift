import SwiftUI

/// The compact label rendered in the macOS menu bar slot.
/// Configurable via `AppSettings.menuBarMetric`.
struct MenuBarLabel: View {
    let snapshot: UsageSnapshot
    let metric: MenuBarMetric

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: UsageColor.symbol(for: progress))
                .foregroundStyle(UsageColor.color(for: progress))
            if let text = labelText {
                Text(text)
                    .monospacedDigit()
                    .foregroundStyle(UsageColor.color(for: progress))
            }
        }
    }

    private var progress: Double {
        guard let block = snapshot.activeBlock else { return 0 }
        return Double(block.totalTokens) / Double(snapshot.plan.tokenLimit)
    }

    private var labelText: String? {
        guard let block = snapshot.activeBlock else {
            return metric == .none ? nil : "—"
        }
        switch metric {
        case .none: return nil
        case .percent:
            return Formatting.percent(progress * 100)
        case .tokens:
            return Formatting.tokens(block.totalTokens)
        case .cost:
            return Formatting.cost(block.costUSD)
        case .burnRate:
            guard let r = snapshot.burnRate else { return "0/m" }
            return Formatting.burnRate(r.tokensPerMinute)
        case .timeLeft:
            guard let p = snapshot.projection else { return "—" }
            return Formatting.duration(minutes: p.remainingMinutes)
        }
    }
}
