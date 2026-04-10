import SwiftUI

struct DailyView: View {
    let snapshot: UsageSnapshot

    var body: some View {
        VStack(spacing: 12) {
            SectionCard(title: "Daily totals") {
                if snapshot.dailyTotals.isEmpty {
                    Text("No usage in the last 192 hours")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    ForEach(snapshot.dailyTotals) { d in
                        HStack {
                            Text(Formatting.dateShort(d.day)).font(.caption)
                            Spacer()
                            Text("\(d.messages) msg").font(.caption2).foregroundStyle(.secondary)
                            Text(Formatting.tokens(d.tokens)).font(.caption).monospacedDigit()
                            Text(Formatting.cost(d.cost)).font(.caption2)
                                .foregroundStyle(.secondary).monospacedDigit()
                        }
                        Divider()
                    }
                }
            }
        }
    }
}
