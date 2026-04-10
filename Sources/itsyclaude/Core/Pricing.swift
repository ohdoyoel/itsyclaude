import Foundation

/// Per-model pricing table in USD per 1,000,000 tokens.
/// Sourced from ccum src/claude_monitor/core/pricing.py.
enum Pricing {
    struct Rates {
        let input: Double
        let output: Double
        let cacheCreation: Double
        let cacheRead: Double
    }

    static let opus = Rates(input: 15.00, output: 75.00, cacheCreation: 18.75, cacheRead: 1.50)
    static let sonnet = Rates(input: 3.00, output: 15.00, cacheCreation: 3.75, cacheRead: 0.30)
    static let haiku = Rates(input: 0.25, output: 1.25, cacheCreation: 0.30, cacheRead: 0.03)

    static let table: [String: Rates] = [
        "claude-3-opus": opus,
        "claude-3-sonnet": sonnet,
        "claude-3-haiku": haiku,
        "claude-3-5-sonnet": sonnet,
        "claude-3-5-haiku": haiku,
        "claude-3-7-sonnet": sonnet,
        "claude-sonnet-4": sonnet,
        "claude-sonnet-4-5": sonnet,
        "claude-opus-4": opus,
        "claude-opus-4-5": opus,
        "claude-opus-4-6": opus,
        "claude-haiku-4-5": haiku
    ]

    /// Resolve pricing by exact key or name pattern.
    static func rates(for model: String) -> Rates {
        let key = model.lowercased()
        if let exact = table[key] { return exact }
        for (k, v) in table where key.hasPrefix(k) { return v }
        if key.contains("opus") { return opus }
        if key.contains("haiku") { return haiku }
        return sonnet
    }

    static func cost(for entry: UsageEntry) -> Double {
        if let c = entry.costUSD { return c }
        let r = rates(for: entry.model)
        let c = Double(entry.inputTokens) / 1_000_000 * r.input
              + Double(entry.outputTokens) / 1_000_000 * r.output
              + Double(entry.cacheCreationTokens) / 1_000_000 * r.cacheCreation
              + Double(entry.cacheReadTokens) / 1_000_000 * r.cacheRead
        return (c * 1_000_000).rounded() / 1_000_000
    }
}
