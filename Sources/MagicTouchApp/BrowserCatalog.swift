import AppKit
import MagicTouchCore

struct AppEntry: Identifiable, Hashable {
    let bundleID: String
    let name: String
    let icon: NSImage?
    let isCustom: Bool
    var id: String { bundleID }
}

enum BrowserCatalog {
    /// Known browsers that are installed, followed by apps the user added.
    static func entries(custom: [String]) -> [AppEntry] {
        let builtIn = BrowserFocus.defaultBundleIDs.compactMap { entry(for: $0, isCustom: false) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        let added = custom.filter { !BrowserFocus.defaultBundleIDs.contains($0) }
            .map { entry(for: $0, isCustom: true) ?? AppEntry(bundleID: $0, name: $0, icon: nil, isCustom: true) }
        return builtIn + added
    }

    private static func entry(for bundleID: String, isCustom: Bool) -> AppEntry? {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        let name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icon.size = NSSize(width: 16, height: 16)
        return AppEntry(bundleID: bundleID, name: name, icon: icon, isCustom: isCustom)
    }

    /// Lets the user pick any .app and returns its bundle ID.
    @MainActor
    static func pickApp() -> String? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = "Add"
        panel.message = "Choose an app where Magic Touch should switch tabs"
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        return Bundle(url: url)?.bundleIdentifier
    }
}
