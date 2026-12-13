import MagicTouchCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var engine: Engine
    @State private var apps: [AppEntry] = []

    var body: some View {
        Form {
            if !engine.hasAccessibility {
                Section {
                    HStack {
                        Label("Accessibility permission is needed to run gestures.", systemImage: "exclamationmark.triangle")
                        Spacer()
                        Button("Grant…") { engine.requestAccessibility() }
                    }
                }
            }

            Section("Devices") {
                ForEach(DeviceFamily.allCases, id: \.self) { family in
                    Toggle(family.displayName, isOn: Binding(
                        get: { settings.isEnabled(family) },
                        set: { settings.setEnabled(family, $0) }
                    ))
                }
            }

            // Generated from GestureCatalog: new gestures appear here automatically.
            Section("Gestures") {
                ForEach(Action.allCases) { action in
                    Toggle(isOn: Binding(get: { settings.isEnabled(action) },
                                         set: { settings.setEnabled(action, $0) })) {
                        VStack(alignment: .leading, spacing: 2) {
                            Label(action.title, systemImage: action.symbolName)
                            ForEach(DeviceFamily.allCases, id: \.self) { family in
                                if let binding = GestureCatalog.bindings(for: family).first(where: { $0.action == action }) {
                                    Text("\(family.displayName): \(binding.instructions)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }

            Section("Sensitivity") {
                LabeledSlider(title: "Tap speed", value: $settings.tapMaxMs, range: 120...450,
                              display: "\(Int(settings.tapMaxMs)) ms",
                              help: "Longest a tap may last. Raise it if slow taps are missed.")
                LabeledSlider(title: "Resting finger", value: $settings.restDelayMs, range: 60...400,
                              display: "\(Int(settings.restDelayMs)) ms",
                              help: "How long the resting finger must be still first. Raise it if gestures fire by accident.")
                LabeledSlider(title: "Distance", value: $settings.distanceScale, range: 0.5...2.0,
                              display: String(format: "%.1f×", settings.distanceScale),
                              help: "How far taps land to the side and how far slides travel. Raise it to avoid accidental gestures.")
                HStack {
                    Spacer()
                    Button("Reset to Defaults") { settings.resetTuning() }
                }
            }

            Section {
                ForEach(apps) { app in
                    HStack {
                        if let icon = app.icon { Image(nsImage: icon) }
                        Toggle(app.name, isOn: Binding(
                            get: { settings.enabledApps.contains(app.bundleID) },
                            set: { on in
                                if on { settings.enabledApps.insert(app.bundleID) } else { settings.enabledApps.remove(app.bundleID) }
                            }
                        ))
                        if app.isCustom {
                            Button {
                                settings.customApps.removeAll { $0 == app.bundleID }
                                settings.enabledApps.remove(app.bundleID)
                                reloadApps()
                            } label: { Image(systemName: "minus.circle") }
                            .buttonStyle(.borderless)
                            .help("Remove")
                        }
                    }
                }
                HStack {
                    Spacer()
                    Button("Add App…") {
                        guard let id = BrowserCatalog.pickApp() else { return }
                        if !settings.customApps.contains(id) { settings.customApps.append(id) }
                        settings.enabledApps.insert(id)
                        reloadApps()
                    }
                }
            } header: {
                Text("Browser gestures work in")
            } footer: {
                Text("In any other app, touches behave normally.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear(perform: reloadApps)
    }

    private func reloadApps() {
        apps = BrowserCatalog.entries(custom: settings.customApps)
    }
}

private struct LabeledSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let display: String
    let help: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(display).monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: $value, in: range)
            Text(help).font(.caption).foregroundStyle(.secondary)
        }
    }
}
