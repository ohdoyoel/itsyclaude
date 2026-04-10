import Foundation

/// Hard-coded subscription plan limits, matching ccum core/plans.py.
enum Plans {
    static let pro = PlanLimits(
        id: "pro", displayName: "Pro",
        tokenLimit: 19_000, costLimit: 18.00, messageLimit: 250
    )
    static let max5 = PlanLimits(
        id: "max5", displayName: "Max5",
        tokenLimit: 88_000, costLimit: 35.00, messageLimit: 1_000
    )
    static let max20 = PlanLimits(
        id: "max20", displayName: "Max20",
        tokenLimit: 220_000, costLimit: 140.00, messageLimit: 2_000
    )

    static let all: [PlanLimits] = [pro, max5, max20]

    /// Custom plan uses a P90-derived token limit; cost fixed at $50.
    static func custom(tokenLimit: Int) -> PlanLimits {
        PlanLimits(
            id: "custom", displayName: "Custom",
            tokenLimit: max(tokenLimit, 19_000),
            costLimit: 50.00,
            messageLimit: 250
        )
    }

    /// Resolves a plan by id; custom requires the P90-derived token limit.
    static func resolve(id: String, customTokenLimit: Int) -> PlanLimits {
        switch id {
        case "pro": return pro
        case "max5": return max5
        case "max20": return max20
        default: return custom(tokenLimit: customTokenLimit)
        }
    }
}
