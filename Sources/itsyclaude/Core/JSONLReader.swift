import Foundation

/// Scans Claude Code's JSONL usage logs and yields `UsageEntry` records.
/// Matches ccum data/reader.py behavior: recursive scan of `~/.claude/projects`,
/// permissive key parsing, dedup on `messageId:requestId`.
final class JSONLReader {

    /// Default roots — all of these will be scanned if present.
    /// Claude Code historically used ~/.claude, newer versions may use ~/.config/claude.
    static var defaultRoots: [URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        var roots: [URL] = [
            home.appendingPathComponent(".claude/projects"),
            home.appendingPathComponent(".config/claude/projects")
        ]
        if let override = ProcessInfo.processInfo.environment["CLAUDE_CONFIG_DIR"] {
            roots.append(URL(fileURLWithPath: override).appendingPathComponent("projects"))
        }
        return roots.filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    private var seenDedupKeys = Set<String>()

    /// Read all entries from the default roots, deduplicated.
    /// Pass `hoursBack > 0` to apply a time cutoff; otherwise reads everything.
    func readAll(hoursBack: Int = 0) -> [UsageEntry] {
        let cutoff: Date? = hoursBack > 0
            ? Date().addingTimeInterval(-Double(hoursBack) * 3600)
            : nil
        var entries: [UsageEntry] = []
        for root in Self.defaultRoots {
            entries.append(contentsOf: readRoot(root, cutoff: cutoff))
        }
        entries.sort { $0.timestamp < $1.timestamp }
        return entries
    }

    private func readRoot(_ root: URL, cutoff: Date?) -> [UsageEntry] {
        var out: [UsageEntry] = []
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: root,
            includingPropertiesForKeys: [.isRegularFileKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return out }

        for case let url as URL in enumerator {
            guard url.pathExtension == "jsonl" else { continue }
            if let cutoff,
               let mtime = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate,
               mtime < cutoff {
                continue
            }
            out.append(contentsOf: readFile(url, cutoff: cutoff))
        }
        return out
    }

    private func readFile(_ url: URL, cutoff: Date?) -> [UsageEntry] {
        guard let data = try? Data(contentsOf: url),
              let text = String(data: data, encoding: .utf8) else { return [] }
        var out: [UsageEntry] = []
        text.enumerateLines { line, _ in
            guard !line.isEmpty,
                  let lineData = line.data(using: .utf8),
                  let raw = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any],
                  let entry = Self.parseEntry(raw) else { return }
            if let cutoff, entry.timestamp < cutoff { return }
            if let key = entry.dedupKey {
                if self.seenDedupKeys.contains(key) { return }
                self.seenDedupKeys.insert(key)
            }
            out.append(entry)
        }
        return out
    }

    /// Reset the dedup cache — call when doing a fresh full scan.
    func resetDedup() { seenDedupKeys.removeAll() }

    // MARK: - Parsing

    private static let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    private static let isoFormatterNoFrac: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static func parseEntry(_ raw: [String: Any]) -> UsageEntry? {
        let message = raw["message"] as? [String: Any]
        let usage = (message?["usage"] as? [String: Any])
            ?? (raw["usage"] as? [String: Any])
            ?? raw
        let input = intFrom(usage, keys: ["input_tokens", "inputTokens", "prompt_tokens"])
        let output = intFrom(usage, keys: ["output_tokens", "outputTokens", "completion_tokens"])
        let cacheCreate = intFrom(usage, keys: [
            "cache_creation_input_tokens", "cache_creation_tokens", "cacheCreationInputTokens"
        ])
        let cacheRead = intFrom(usage, keys: [
            "cache_read_input_tokens", "cache_read_tokens", "cacheReadInputTokens"
        ])
        // An entry with zero tokens is usually a user/tool message — skip it.
        let total = input + output + cacheCreate + cacheRead
        guard total > 0 else { return nil }

        let model = (message?["model"] as? String)
            ?? (raw["model"] as? String)
            ?? (usage["model"] as? String)
            ?? "unknown"

        let ts = (raw["timestamp"] as? String)
            ?? (raw["time"] as? String)
            ?? (message?["timestamp"] as? String)
            ?? ""
        let date = parseDate(ts) ?? Date()

        let msgId = (message?["id"] as? String)
            ?? (raw["message_id"] as? String)
            ?? (raw["messageId"] as? String)
        let reqId = (raw["requestId"] as? String)
            ?? (raw["request_id"] as? String)

        let cost = (raw["costUSD"] as? Double)
            ?? (raw["cost_usd"] as? Double)
            ?? (raw["cost"] as? Double)

        return UsageEntry(
            timestamp: date,
            inputTokens: input,
            outputTokens: output,
            cacheCreationTokens: cacheCreate,
            cacheReadTokens: cacheRead,
            model: model,
            messageId: msgId,
            requestId: reqId,
            costUSD: cost
        )
    }

    private static func intFrom(_ dict: [String: Any], keys: [String]) -> Int {
        for k in keys {
            if let n = dict[k] as? Int { return n }
            if let d = dict[k] as? Double { return Int(d) }
            if let s = dict[k] as? String, let n = Int(s) { return n }
        }
        return 0
    }

    private static func parseDate(_ s: String) -> Date? {
        if s.isEmpty { return nil }
        if let d = isoFormatter.date(from: s) { return d }
        if let d = isoFormatterNoFrac.date(from: s) { return d }
        if let n = Double(s) { return Date(timeIntervalSince1970: n) }
        return nil
    }
}
