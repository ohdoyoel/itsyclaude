import SwiftUI

@main
struct ItsyClaudeApp: App {
    @StateObject private var settings = AppSettings.shared
    @StateObject private var data = DataManager()

    var body: some Scene {
        MenuBarExtra {
            PopoverRoot()
                .environmentObject(data)
                .environmentObject(settings)
                .preferredColorScheme(colorScheme)
                .frame(width: 420, height: 580)
        } label: {
            MenuBarLabel(snapshot: data.snapshot, metric: settings.menuBarMetric)
        }
        .menuBarExtraStyle(.window)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("Refresh now") { data.scheduleRefresh() }
                    .keyboardShortcut("r")
            }
        }
    }

    private var colorScheme: ColorScheme? {
        switch settings.theme {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }
}

