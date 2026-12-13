import AppKit
import GestureKit
import MagicTouchCore
import ServiceManagement
import SwiftUI

@main
struct MagicTouchApp: App {
    @StateObject private var settings: AppSettings
    @StateObject private var engine: Engine

    init() {
        let settings = AppSettings()
        _settings = StateObject(wrappedValue: settings)
        _engine = StateObject(wrappedValue: Engine(settings: settings))
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(settings: settings, engine: engine)
        } label: {
            Image(systemName: menuBarSymbol)
        }

        Window("Magic Touch Settings", id: "settings") {
            SettingsView(settings: settings, engine: engine)
        }
        .windowResizability(.contentSize)
    }

    private var menuBarSymbol: String {
        if let flash = engine.flash { return flash.symbolName }
        if !engine.hasAccessibility { return "exclamationmark.triangle" }
        return settings.enabled ? "hand.tap" : "hand.raised.slash"
    }
}

private struct MenuContent: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var engine: Engine
    @Environment(\.openWindow) private var openWindow
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Toggle("Enabled", isOn: $settings.enabled)
            .keyboardShortcut("e")

        if !engine.hasAccessibility {
            Divider()
            Button("⚠️ Grant Accessibility Permission…") { engine.requestAccessibility() }
        }

        Divider()
        if engine.devices.isEmpty {
            Text(engine.startError ?? "No trackpad or Magic Mouse found")
        }
        ForEach(engine.devices, id: \.handle) { device in
            Text("\(settings.isEnabled(device.family) ? "✓" : "—")  \(device.kind.displayName)")
        }
        Button("Rescan Devices") { engine.restart() }

        Divider()
        Button("Settings…") {
            openWindow(id: "settings")
            NSApp.activate(ignoringOtherApps: true)
        }
        .keyboardShortcut(",")
        Toggle("Open at Login", isOn: $launchAtLogin)
            .onChange(of: launchAtLogin) { enable in
                do {
                    if enable { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                } catch {
                    NSLog("Magic Touch: launch at login failed: \(error)")
                    launchAtLogin = SMAppService.mainApp.status == .enabled
                }
            }

        Divider()
        Button("Quit Magic Touch") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}

extension MultitouchDevice.Kind {
    var displayName: String {
        switch self {
        case .builtInTrackpad: "Built-in Trackpad"
        case .magicMouse: "Magic Mouse"
        case .externalTrackpad: "Magic Trackpad"
        }
    }
}
