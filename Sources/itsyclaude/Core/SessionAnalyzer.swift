import Foundation

/// Buckets `UsageEntry` records into 5-hour session blocks.
/// Mirrors ccum data/analyzer.py: start times round down to the hour, blocks are
/// 5 hours long, gaps >= 5h create empty `isGap` blocks.
enum SessionAnalyzer {
    static let sessionDuration: TimeInterval = 5 * 3600

    static func transform(_ entries: [UsageEntry], now: Date = Date()) -> [SessionBlock] {
        guard !entries.isEmpty else { return [] }
        let sorted = entries.sorted { $0.timestamp < $1.timestamp }
        var blocks: [SessionBlock] = []
        var current: SessionBlock? = nil

        for entry in sorted {
            if var block = current {
                let exceedsWindow = entry.timestamp >= block.endTime
                let gapFromLast = entry.timestamp.timeIntervalSince(block.entries.last?.timestamp ?? block.startTime)
                if exceedsWindow || gapFromLast >= sessionDuration {
                    block.actualEndTime = block.entries.last?.timestamp
                    block.isActive = false
                    blocks.append(block)
                    if let last = block.entries.last,
                       entry.timestamp.timeIntervalSince(last.timestamp) >= sessionDuration {
                        blocks.append(makeGapBlock(from: last.timestamp, to: entry.timestamp))
                    }
                    current = makeBlock(starting: entry)
                } else {
                    block.entries.append(entry)
                    current = block
                }
            } else {
                current = makeBlock(starting: entry)
            }
        }

        if var block = current {
            block.actualEndTime = block.entries.last?.timestamp
            block.isActive = (now < block.endTime)
            blocks.append(block)
        }
        return blocks
    }

    private static func makeBlock(starting entry: UsageEntry) -> SessionBlock {
        let start = roundDownToHour(entry.timestamp)
        let end = start.addingTimeInterval(sessionDuration)
        return SessionBlock(
            id: ISO8601DateFormatter().string(from: start),
            startTime: start,
            endTime: end,
            actualEndTime: nil,
            isGap: false,
            isActive: false,
            entries: [entry]
        )
    }

    private static func makeGapBlock(from: Date, to: Date) -> SessionBlock {
        SessionBlock(
            id: "gap-\(from.timeIntervalSince1970)",
            startTime: from,
            endTime: to,
            actualEndTime: to,
            isGap: true,
            isActive: false,
            entries: []
        )
    }

    private static func roundDownToHour(_ date: Date) -> Date {
        let cal = Calendar(identifier: .gregorian)
        let comps = cal.dateComponents([.year, .month, .day, .hour], from: date)
        return cal.date(from: comps) ?? date
    }

    /// Aggregate entries into UTC daily totals.
    static func dailyTotals(_ entries: [UsageEntry]) -> [DayTotal] {
        let cal = Calendar(identifier: .gregorian)
        var groups: [Date: (tokens: Int, cost: Double, msgs: Int)] = [:]
        for e in entries {
            let day = cal.startOfDay(for: e.timestamp)
            var g = groups[day] ?? (0, 0, 0)
            g.tokens += e.totalTokens
            g.cost += Pricing.cost(for: e)
            g.msgs += 1
            groups[day] = g
        }
        return groups.map { DayTotal(day: $0.key, tokens: $0.value.tokens, cost: $0.value.cost, messages: $0.value.msgs) }
            .sorted { $0.day > $1.day }
    }

    /// Aggregate entries into UTC monthly totals (keyed by first-of-month).
    static func monthlyTotals(_ entries: [UsageEntry]) -> [MonthTotal] {
        let cal = Calendar(identifier: .gregorian)
        var groups: [Date: (tokens: Int, cost: Double, msgs: Int)] = [:]
        for e in entries {
            let comps = cal.dateComponents([.year, .month], from: e.timestamp)
            guard let month = cal.date(from: comps) else { continue }
            var g = groups[month] ?? (0, 0, 0)
            g.tokens += e.totalTokens
            g.cost += Pricing.cost(for: e)
            g.msgs += 1
            groups[month] = g
        }
        return groups.map { MonthTotal(month: $0.key, tokens: $0.value.tokens, cost: $0.value.cost, messages: $0.value.msgs) }
            .sorted { $0.month > $1.month }
    }
}
