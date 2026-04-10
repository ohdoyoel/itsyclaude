import Foundation

/// A single usage record parsed from a Claude Code JSONL line.
struct UsageEntry: Hashable, Codable {
    let timestamp: Date
    let inputTokens: Int
    let outputTokens: Int
    let cacheCreationTokens: Int
    let cacheReadTokens: Int
    let model: String
    let messageId: String?
    let requestId: String?
    let costUSD: Double?

    var totalTokens: Int {
        inputTokens + outputTokens + cacheCreationTokens + cacheReadTokens
    }

    /// Dedup key used to skip already-seen entries across file re-reads.
    var dedupKey: String? {
        guard let messageId, let requestId else { return nil }
        return "\(messageId):\(requestId)"
    }
}

/// A 5-hour rolling session block aggregating many entries.
struct SessionBlock: Identifiable, Hashable {
    let id: String
    let startTime: Date
    let endTime: Date
    var actualEndTime: Date?
    var isGap: Bool
    var isActive: Bool
    var entries: [UsageEntry]

    var inputTokens: Int { entries.reduce(0) { $0 + $1.inputTokens } }
    var outputTokens: Int { entries.reduce(0) { $0 + $1.outputTokens } }
    var cacheCreationTokens: Int { entries.reduce(0) { $0 + $1.cacheCreationTokens } }
    var cacheReadTokens: Int { entries.reduce(0) { $0 + $1.cacheReadTokens } }
    var totalTokens: Int { entries.reduce(0) { $0 + $1.totalTokens } }
    var messageCount: Int { entries.count }

    var costUSD: Double {
        entries.reduce(0) { $0 + Pricing.cost(for: $1) }
    }

    /// Per-model token totals for the model breakdown view.
    var modelBreakdown: [String: Int] {
        var out: [String: Int] = [:]
        for e in entries { out[e.model, default: 0] += e.totalTokens }
        return out
    }

    /// Duration in minutes from block start to its last entry (min 1).
    var durationMinutes: Double {
        guard let last = entries.last?.timestamp else { return 1 }
        let minutes = last.timeIntervalSince(startTime) / 60.0
        return max(1, minutes)
    }
}

/// A subscription plan's hard limits.
struct PlanLimits: Equatable {
    let id: String
    let displayName: String
    let tokenLimit: Int
    let costLimit: Double
    let messageLimit: Int
}

/// What the menu bar label shows next to the icon.
enum MenuBarMetric: String, CaseIterable, Identifiable, Codable {
    case none, percent, tokens, cost, burnRate, timeLeft
    var id: String { rawValue }
    var label: String {
        switch self {
        case .none: return "Icon only"
        case .percent: return "Percent (45%)"
        case .tokens: return "Tokens (45k)"
        case .cost: return "Cost ($12.40)"
        case .burnRate: return "Burn rate (1.2k/m)"
        case .timeLeft: return "Time left (2h 15m)"
        }
    }
}

enum PopoverTab: String, CaseIterable, Identifiable, Codable {
    case realtime, daily, monthly, settings
    var id: String { rawValue }
    var label: String {
        switch self {
        case .realtime: return "Realtime"
        case .daily: return "Daily"
        case .monthly: return "Monthly"
        case .settings: return "Settings"
        }
    }
}

enum AppTheme: String, CaseIterable, Identifiable, Codable {
    case system, light, dark
    var id: String { rawValue }
}

/// A rolled-up snapshot the UI layer renders.
struct UsageSnapshot {
    let generatedAt: Date
    let activeBlock: SessionBlock?
    let recentBlocks: [SessionBlock]
    let plan: PlanLimits
    let burnRate: BurnRate?
    let projection: Projection?
    let p90TokenLimit: Int
    let dailyTotals: [DayTotal]
    let monthlyTotals: [MonthTotal]

    static let empty = UsageSnapshot(
        generatedAt: Date(),
        activeBlock: nil,
        recentBlocks: [],
        plan: Plans.custom(tokenLimit: 19_000),
        burnRate: nil,
        projection: nil,
        p90TokenLimit: 19_000,
        dailyTotals: [],
        monthlyTotals: []
    )
}

struct BurnRate: Hashable {
    let tokensPerMinute: Double
    let costPerHour: Double
}

struct Projection: Hashable {
    /// Total tokens projected at session end, if current burn rate holds.
    let projectedTotalTokens: Int
    let projectedTotalCost: Double
    let remainingMinutes: Double
    /// When tokens would run out given current burn rate and plan limit.
    let runoutAt: Date?
    /// Session reset time (active block end_time).
    let resetAt: Date
}

struct DayTotal: Identifiable, Hashable {
    var id: Date { day }
    let day: Date
    let tokens: Int
    let cost: Double
    let messages: Int
}

struct MonthTotal: Identifiable, Hashable {
    var id: Date { month }
    let month: Date
    let tokens: Int
    let cost: Double
    let messages: Int
}
