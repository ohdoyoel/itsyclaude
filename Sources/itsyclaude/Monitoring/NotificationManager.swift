import Foundation
import UserNotifications

/// Posts user notifications for token/cost limit thresholds with a per-key cooldown.
/// Mirrors ccum utils/notifications.py shape (24h cooldown stored on disk).
final class NotificationManager {
    static let shared = NotificationManager()

    private let stateURL: URL = {
        let base = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".itsyclaude")
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent("notification_states.json")
    }()
    private var states: [String: Date] = [:]
    private let cooldown: TimeInterval = 24 * 3600

    private init() { load() }

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func evaluate(_ snapshot: UsageSnapshot, settings: AppSettings) {
        guard settings.notificationsEnabled,
              let block = snapshot.activeBlock else { return }
        let plan = snapshot.plan

        let tokenPct = Double(block.totalTokens) / Double(plan.tokenLimit) * 100
        let costPct = block.costUSD / plan.costLimit * 100

        if tokenPct >= 100 {
            post(key: "tokens_exceeded", title: "Token limit exceeded",
                 body: "\(formatTokens(block.totalTokens)) / \(formatTokens(plan.tokenLimit)) (\(plan.displayName))")
        } else if tokenPct >= Double(settings.warnAtPercent) {
            post(key: "tokens_warning", title: "Token usage at \(Int(tokenPct))%",
                 body: "\(formatTokens(block.totalTokens)) of \(formatTokens(plan.tokenLimit))")
        }
        if costPct >= 100 {
            post(key: "cost_exceeded", title: "Cost limit exceeded",
                 body: String(format: "$%.2f / $%.2f", block.costUSD, plan.costLimit))
        }
        if let runout = snapshot.projection?.runoutAt,
           runout < snapshot.projection?.resetAt ?? .distantFuture {
            post(key: "tokens_will_run_out", title: "Tokens will run out before reset",
                 body: "Projected runout at \(formatTime(runout))")
        }
    }

    private func post(key: String, title: String, body: String) {
        let now = Date()
        if let last = states[key], now.timeIntervalSince(last) < cooldown { return }
        states[key] = now
        save()

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let req = UNNotificationRequest(identifier: key, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }

    private func load() {
        guard let data = try? Data(contentsOf: stateURL),
              let dict = try? JSONDecoder().decode([String: Date].self, from: data) else { return }
        states = dict
    }
    private func save() {
        guard let data = try? JSONEncoder().encode(states) else { return }
        try? data.write(to: stateURL)
    }

    private func formatTokens(_ n: Int) -> String { Formatting.tokens(n) }
    private func formatTime(_ d: Date) -> String { Formatting.time(d, hour24: true) }
}
