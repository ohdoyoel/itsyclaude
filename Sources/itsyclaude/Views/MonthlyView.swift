import SwiftUI

struct MonthlyView: View {
    let snapshot: UsageSnapshot

    var body: some View {
        VStack(spacing: 12) {
            SectionCard(title: "Monthly totals") {
                if snapshot.monthlyTotals.isEmpty {
                    Text("No usage data")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    ForEach(snapshot.monthlyTotals) { m in
                        HStack {
                            Text(Formatting.monthShort(m.month)).font(.caption)
                            Spacer()
                            Text("\(m.messages) msg").font(.caption2).foregroundStyle(.secondary)
                            Text(Formatting.tokens(m.tokens)).font(.caption).monospacedDigit()
                            Text(Formatting.cost(m.cost)).font(.caption2)
                                .foregroundStyle(.secondary).monospacedDigit()
                        }
                        Divider()
                    }
                }
            }
        }
    }
}
