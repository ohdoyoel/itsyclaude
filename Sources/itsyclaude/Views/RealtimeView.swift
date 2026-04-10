import SwiftUI

struct RealtimeView: View {
    let snapshot: UsageSnapshot
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        VStack(spacing: 12) {
            if let block = snapshot.activeBlock {
                activeSection(block)
                burnSection
                breakdownSection(block)
                historySection
            } else {
                empty
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 8) {
            Image(systemName: "moon.zzz").font(.largeTitle).foregroundStyle(.secondary)
            Text("No active session").font(.headline)
            Text("Send a message in Claude Code to start one.")
                .font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity).padding(20)
    }

    private func activeSection(_ block: SessionBlock) -> some View {
        let plan = snapshot.plan
        let warn = Double(settings.warnAtPercent) / 100.0
        let tokenProg = Double(block.totalTokens) / Double(plan.tokenLimit)
        let costProg = block.costUSD / plan.costLimit
        let msgProg = Double(block.messageCount) / Double(plan.messageLimit)
        let tokenProj = snapshot.projection.map { Double($0.projectedTotalTokens) / Double(plan.tokenLimit) }
        let costProj = snapshot.projection.map { $0.projectedTotalCost / plan.costLimit }

        return SectionCard(title: "Active session — \(plan.displayName)") {
            UsageBar(
                title: "Tokens",
                leading: Formatting.tokens(block.totalTokens),
                trailing: Formatting.tokens(plan.tokenLimit),
                progress: tokenProg,
                warnAt: warn,
                projectedProgress: tokenProj
            )
            UsageBar(
                title: "Cost",
                leading: Formatting.cost(block.costUSD),
                trailing: Formatting.cost(plan.costLimit),
                progress: costProg,
                warnAt: warn,
                projectedProgress: costProj
            )
            UsageBar(
                title: "Messages",
                leading: "\(block.messageCount)",
                trailing: "\(plan.messageLimit)",
                progress: msgProg,
                warnAt: warn,
                projectedProgress: nil
            )
        }
    }

    private var burnSection: some View {
        SectionCard(title: "Burn rate & projection") {
            if let r = snapshot.burnRate {
                StatRow(label: "Tokens / min", value: Formatting.burnRate(r.tokensPerMinute))
                StatRow(label: "Cost / hour", value: Formatting.cost(r.costPerHour))
            } else {
                Text("Not enough data").font(.caption).foregroundStyle(.secondary)
            }
            if let p = snapshot.projection {
                StatRow(label: "Resets at",
                        value: Formatting.time(p.resetAt, hour24: settings.timeFormat24h))
                StatRow(label: "Time until reset",
                        value: Formatting.duration(minutes: p.remainingMinutes))
                if let runout = p.runoutAt, runout < p.resetAt {
                    StatRow(label: "Runout at",
                            value: Formatting.time(runout, hour24: settings.timeFormat24h))
                }
                StatRow(label: "Projected tokens",
                        value: Formatting.tokens(p.projectedTotalTokens))
                StatRow(label: "Projected cost",
                        value: Formatting.cost(p.projectedTotalCost))
            }
        }
    }

    private func breakdownSection(_ block: SessionBlock) -> some View {
        let pairs = block.modelBreakdown.sorted { $0.value > $1.value }
        return SectionCard(title: "Models") {
            if pairs.isEmpty {
                Text("None").font(.caption).foregroundStyle(.secondary)
            } else {
                ForEach(pairs, id: \.key) { item in
                    StatRow(label: item.key, value: Formatting.tokens(item.value))
                }
            }
            Divider()
            StatRow(label: "Input", value: Formatting.tokens(block.inputTokens))
            StatRow(label: "Output", value: Formatting.tokens(block.outputTokens))
            StatRow(label: "Cache create", value: Formatting.tokens(block.cacheCreationTokens))
            StatRow(label: "Cache read", value: Formatting.tokens(block.cacheReadTokens))
        }
    }

    private var historySection: some View {
        SectionCard(title: "Recent sessions") {
            if snapshot.recentBlocks.isEmpty {
                Text("None yet").font(.caption).foregroundStyle(.secondary)
            } else {
                ForEach(snapshot.recentBlocks.prefix(5)) { block in
                    HStack {
                        Text(Formatting.dateShort(block.startTime)).font(.caption)
                        Text(Formatting.time(block.startTime, hour24: settings.timeFormat24h))
                            .font(.caption2).foregroundStyle(.secondary)
                        Spacer()
                        Text(Formatting.tokens(block.totalTokens)).font(.caption).monospacedDigit()
                        Text(Formatting.cost(block.costUSD)).font(.caption2)
                            .foregroundStyle(.secondary).monospacedDigit()
                    }
                }
            }
        }
    }
}
