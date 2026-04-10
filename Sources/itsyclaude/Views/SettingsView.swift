import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var data: DataManager

    var body: some View {
        VStack(spacing: 12) {
            SectionCard(title: "Plan") {
                Picker("Plan", selection: $settings.planId) {
                    Text("Pro").tag("pro")
                    Text("Max5").tag("max5")
                    Text("Max20").tag("max20")
                    Text("Custom (P90)").tag("custom")
                }
                .pickerStyle(.segmented)
                if settings.planId == "custom" {
                    StatRow(label: "P90 token limit",
                            value: Formatting.tokensExact(data.snapshot.p90TokenLimit))
                }
                StatRow(label: "Token limit",
                        value: Formatting.tokensExact(data.snapshot.plan.tokenLimit))
                StatRow(label: "Cost limit",
                        value: Formatting.cost(data.snapshot.plan.costLimit))
                StatRow(label: "Message limit",
                        value: "\(data.snapshot.plan.messageLimit)")
            }

            SectionCard(title: "Menu bar") {
                Picker("Show", selection: $settings.menuBarMetric) {
                    ForEach(MenuBarMetric.allCases) { m in
                        Text(m.label).tag(m)
                    }
                }
                .pickerStyle(.menu)
            }

            SectionCard(title: "Appearance") {
                Picker("Theme", selection: $settings.theme) {
                    Text("System").tag(AppTheme.system)
                    Text("Light").tag(AppTheme.light)
                    Text("Dark").tag(AppTheme.dark)
                }
                .pickerStyle(.segmented)
                Toggle("24-hour time", isOn: $settings.timeFormat24h)
            }

            SectionCard(title: "Refresh & alerts") {
                Stepper(value: $settings.refreshSeconds, in: 2...300, step: 1) {
                    StatRow(label: "Refresh interval",
                            value: "\(settings.refreshSeconds)s")
                }
                Toggle("Notifications", isOn: $settings.notificationsEnabled)
                Stepper(value: $settings.warnAtPercent, in: 50...95, step: 5) {
                    StatRow(label: "Warn at", value: "\(settings.warnAtPercent)%")
                }
            }

            SectionCard(title: "About") {
                StatRow(label: "Data source", value: "~/.claude/projects/**/*.jsonl")
                StatRow(label: "History window", value: "Full")
                StatRow(label: "Session window", value: "5 hours")
            }
        }
    }
}
