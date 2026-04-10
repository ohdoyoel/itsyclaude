import Foundation

enum Formatting {
    static func tokens(_ n: Int) -> String {
        let v = Double(n)
        if v >= 1_000_000 { return String(format: "%.1fM", v / 1_000_000) }
        if v >= 1_000 { return String(format: "%.1fk", v / 1_000) }
        return "\(n)"
    }

    static func tokensExact(_ n: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: n)) ?? "\(n)"
    }

    static func cost(_ d: Double) -> String { String(format: "$%.2f", d) }

    static func costPrecise(_ d: Double) -> String { String(format: "$%.4f", d) }

    static func percent(_ d: Double) -> String { String(format: "%.0f%%", d) }

    static func duration(minutes: Double) -> String {
        if minutes <= 0 { return "0m" }
        let h = Int(minutes) / 60
        let m = Int(minutes) % 60
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }

    static func time(_ date: Date, hour24: Bool) -> String {
        let f = DateFormatter()
        f.dateFormat = hour24 ? "HH:mm" : "h:mm a"
        return f.string(from: date)
    }

    static func dateShort(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f.string(from: date)
    }

    static func monthShort(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM yyyy"
        return f.string(from: date)
    }

    static func burnRate(_ tpm: Double) -> String {
        if tpm >= 1000 { return String(format: "%.1fk/m", tpm / 1000) }
        return String(format: "%.0f/m", tpm)
    }
}
