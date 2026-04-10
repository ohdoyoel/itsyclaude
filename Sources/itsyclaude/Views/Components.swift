import SwiftUI

/// A horizontal progress bar with label rows above it.
struct UsageBar: View {
    let title: String
    let leading: String
    let trailing: String
    let progress: Double
    let warnAt: Double
    let projectedProgress: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text(leading).font(.caption).monospacedDigit()
                Text("/").font(.caption).foregroundStyle(.tertiary)
                Text(trailing).font(.caption).monospacedDigit().foregroundStyle(.secondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.quaternary).frame(height: 8)
                    if let pp = projectedProgress {
                        Capsule()
                            .fill(UsageColor.color(for: pp).opacity(0.25))
                            .frame(width: geo.size.width * min(max(pp, 0), 1), height: 8)
                    }
                    Capsule()
                        .fill(barColor)
                        .frame(width: geo.size.width * min(max(progress, 0), 1), height: 8)
                }
            }.frame(height: 8)
        }
    }

    private var barColor: Color {
        UsageColor.color(for: progress)
    }
}

struct StatRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.caption).monospacedDigit()
        }
    }
}

struct SectionCard<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            content
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.08)))
    }
}
