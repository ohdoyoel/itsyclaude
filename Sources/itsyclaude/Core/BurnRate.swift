import Foundation

/// Computes burn rate and projects token/cost depletion for an active session.
/// Mirrors ccum core/calculations.py.
enum BurnRateCalculator {

    static func burnRate(for block: SessionBlock) -> BurnRate? {
        guard !block.entries.isEmpty else { return nil }
        let minutes = block.durationMinutes
        guard minutes > 0 else { return nil }
        let tpm = Double(block.totalTokens) / minutes
        let cph = block.costUSD / minutes * 60.0
        return BurnRate(tokensPerMinute: tpm, costPerHour: cph)
    }

    static func project(block: SessionBlock, plan: PlanLimits, now: Date = Date()) -> Projection? {
        guard let rate = burnRate(for: block) else { return nil }
        let remainingMinutes = max(0, block.endTime.timeIntervalSince(now) / 60.0)
        let projectedAdditional = rate.tokensPerMinute * remainingMinutes
        let projectedTokens = Double(block.totalTokens) + projectedAdditional
        let projectedCost = block.costUSD + (rate.costPerHour / 60.0) * remainingMinutes

        let runoutAt: Date?
        let tokensRemaining = Double(plan.tokenLimit) - Double(block.totalTokens)
        if tokensRemaining > 0, rate.tokensPerMinute > 0 {
            let minutesUntilRunout = tokensRemaining / rate.tokensPerMinute
            runoutAt = now.addingTimeInterval(minutesUntilRunout * 60.0)
        } else if tokensRemaining <= 0 {
            runoutAt = now
        } else {
            runoutAt = nil
        }

        return Projection(
            projectedTotalTokens: Int(projectedTokens),
            projectedTotalCost: projectedCost,
            remainingMinutes: remainingMinutes,
            runoutAt: runoutAt,
            resetAt: block.endTime
        )
    }
}
