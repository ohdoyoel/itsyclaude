import Foundation
import SwiftUI
import Combine

/// User-facing preferences, persisted to UserDefaults.
final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    private let defaults = UserDefaults.standard
    private enum Key {
        static let planId = "planId"
        static let menuBarMetric = "menuBarMetric"
        static let theme = "theme"
        static let refreshSeconds = "refreshSeconds"
        static let notificationsEnabled = "notificationsEnabled"
        static let warnAtPercent = "warnAtPercent"
        static let timeFormat24h = "timeFormat24h"
        static let lastTab = "lastTab"
    }

    @Published var planId: String { didSet { defaults.set(planId, forKey: Key.planId) } }
    @Published var menuBarMetric: MenuBarMetric { didSet { defaults.set(menuBarMetric.rawValue, forKey: Key.menuBarMetric) } }
    @Published var theme: AppTheme { didSet { defaults.set(theme.rawValue, forKey: Key.theme) } }
    @Published var refreshSeconds: Int { didSet { defaults.set(refreshSeconds, forKey: Key.refreshSeconds) } }
    @Published var notificationsEnabled: Bool { didSet { defaults.set(notificationsEnabled, forKey: Key.notificationsEnabled) } }
    @Published var warnAtPercent: Int { didSet { defaults.set(warnAtPercent, forKey: Key.warnAtPercent) } }
    @Published var timeFormat24h: Bool { didSet { defaults.set(timeFormat24h, forKey: Key.timeFormat24h) } }
    @Published var lastTab: PopoverTab { didSet { defaults.set(lastTab.rawValue, forKey: Key.lastTab) } }

    private init() {
        self.planId = defaults.string(forKey: Key.planId) ?? "custom"
        self.menuBarMetric = MenuBarMetric(rawValue: defaults.string(forKey: Key.menuBarMetric) ?? "") ?? .percent
        self.theme = AppTheme(rawValue: defaults.string(forKey: Key.theme) ?? "") ?? .system
        let r = defaults.integer(forKey: Key.refreshSeconds)
        self.refreshSeconds = r > 0 ? r : 10
        self.notificationsEnabled = defaults.object(forKey: Key.notificationsEnabled) as? Bool ?? true
        let w = defaults.integer(forKey: Key.warnAtPercent)
        self.warnAtPercent = w > 0 ? w : 80
        self.timeFormat24h = defaults.object(forKey: Key.timeFormat24h) as? Bool ?? true
        self.lastTab = PopoverTab(rawValue: defaults.string(forKey: Key.lastTab) ?? "") ?? .realtime
    }
}
