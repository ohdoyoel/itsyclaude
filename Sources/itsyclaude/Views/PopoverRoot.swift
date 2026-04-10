import SwiftUI

/// The window content shown when the menu bar item is opened.
struct PopoverRoot: View {
    @EnvironmentObject var data: DataManager
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                Group {
                    switch settings.lastTab {
                    case .realtime: RealtimeView(snapshot: data.snapshot)
                    case .daily:    DailyView(snapshot: data.snapshot)
                    case .monthly:  MonthlyView(snapshot: data.snapshot)
                    case .settings: SettingsView()
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .top)
            }
            .frame(maxHeight: .infinity)
            Divider()
            footer
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "diamond.fill").foregroundStyle(.tint)
            Text("itsyclaude").font(.headline)
            Spacer()
            Picker("", selection: $settings.lastTab) {
                ForEach(PopoverTab.allCases) { t in
                    Text(t.label).tag(t)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 260)
        }
        .padding(10)
    }

    private var footer: some View {
        HStack(spacing: 8) {
            if data.isLoading {
                ProgressView().controlSize(.small)
            }
            Text("Updated \(Formatting.time(data.snapshot.generatedAt, hour24: settings.timeFormat24h))")
                .font(.caption2).foregroundStyle(.secondary)
            Spacer()
            Button {
                data.scheduleRefresh()
            } label: { Image(systemName: "arrow.clockwise") }
            .buttonStyle(.borderless)
            .help("Refresh")
            Button {
                NSApp.terminate(nil)
            } label: { Image(systemName: "power") }
            .buttonStyle(.borderless)
            .help("Quit itsyclaude")
        }
        .padding(8)
    }
}
