import Foundation

/// Auto-detects a personalized token limit by taking the 90th percentile of
/// totalTokens across completed (non-gap, non-active) sessions.
/// Mirrors ccum core/p90_calculator.py + core/plans.py LIMIT_DETECTION_THRESHOLD.
enum P90Calculator {
    static let defaultLimit = 19_000
    static let limitDetectionThreshold = 0.95
    static let commonLimits = [19_000, 88_000, 220_000, 880_000]

    static func customTokenLimit(blocks: [SessionBlock]) -> Int {
        let completed = blocks.filter { !$0.isGap && !$0.isActive && $0.totalTokens > 0 }
        if completed.isEmpty { return defaultLimit }

        // Prefer sessions that obviously hit a known plan ceiling.
        let ceilingHits = completed.filter { block in
            commonLimits.contains { Double(block.totalTokens) >= Double($0) * limitDetectionThreshold }
        }
        let pool = ceilingHits.isEmpty ? completed : ceilingHits
        let totals = pool.map { $0.totalTokens }.sorted()
        let p90 = percentile(sorted: totals, p: 0.90)
        return max(defaultLimit, Int(p90))
    }

    /// Linear-interpolation percentile.
    static func percentile(sorted xs: [Int], p: Double) -> Double {
        guard !xs.isEmpty else { return 0 }
        if xs.count == 1 { return Double(xs[0]) }
        let rank = p * Double(xs.count - 1)
        let lo = Int(rank.rounded(.down))
        let hi = Int(rank.rounded(.up))
        if lo == hi { return Double(xs[lo]) }
        let frac = rank - Double(lo)
        return Double(xs[lo]) * (1 - frac) + Double(xs[hi]) * frac
    }
}
