import Foundation
import Combine
import SwiftUI

/// Owns the refresh loop, the JSONL reader, and the published `UsageSnapshot`
/// the SwiftUI views observe.
@MainActor
final class DataManager: ObservableObject {
    @Published private(set) var snapshot: UsageSnapshot = .empty
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var lastError: String?
    private var hasLoadedOnce = false

    private let reader = JSONLReader()
    private let watcher = FileWatcher()
    private let settings: AppSettings
    private var timerCancellable: AnyCancellable?
    private var settingsCancellable: AnyCancellable?
    private var refreshTask: Task<Void, Never>?

    init(settings: AppSettings = .shared) {
        self.settings = settings
        start()
    }

    func start() {
        watcher.start { [weak self] in
            self?.scheduleRefresh()
        }
        scheduleTimer()
        settingsCancellable = settings.objectWillChange.sink { [weak self] _ in
            // Plan choice etc. affects the snapshot computation, not the data — re-roll.
            DispatchQueue.main.async { self?.recomputeFromCache() }
            self?.scheduleTimer()
        }
        scheduleRefresh()
        NotificationManager.shared.requestAuthorization()
    }

    func stop() {
        watcher.stop()
        timerCancellable?.cancel()
        refreshTask?.cancel()
    }

    private func scheduleTimer() {
        timerCancellable?.cancel()
        let interval = max(1, settings.refreshSeconds)
        timerCancellable = Timer.publish(every: TimeInterval(interval), on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.scheduleRefresh() }
    }

    private var cachedEntries: [UsageEntry] = []

    func scheduleRefresh() {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in await self?.refresh() }
    }

    private func refresh() async {
        // Only show the spinner on the very first load — silent updates afterwards.
        if !hasLoadedOnce { isLoading = true }
        defer {
            isLoading = false
            hasLoadedOnce = true
        }
        let reader = self.reader
        reader.resetDedup()
        let entries: [UsageEntry] = await Task.detached(priority: .utility) {
            reader.readAll()
        }.value
        cachedEntries = entries
        recomputeFromCache()
    }

    private func recomputeFromCache() {
        let now = Date()
        let blocks = SessionAnalyzer.transform(cachedEntries, now: now)
        let active = blocks.last(where: { $0.isActive })
        let p90 = P90Calculator.customTokenLimit(blocks: blocks)
        let plan = Plans.resolve(id: settings.planId, customTokenLimit: p90)
        let burn = active.flatMap(BurnRateCalculator.burnRate(for:))
        let projection = active.flatMap { BurnRateCalculator.project(block: $0, plan: plan, now: now) }
        let recent = blocks.filter { !$0.isGap }.suffix(20).reversed()

        let snap = UsageSnapshot(
            generatedAt: now,
            activeBlock: active,
            recentBlocks: Array(recent),
            plan: plan,
            burnRate: burn,
            projection: projection,
            p90TokenLimit: p90,
            dailyTotals: SessionAnalyzer.dailyTotals(cachedEntries),
            monthlyTotals: SessionAnalyzer.monthlyTotals(cachedEntries)
        )
        self.snapshot = snap
        NotificationManager.shared.evaluate(snap, settings: settings)
    }
}
