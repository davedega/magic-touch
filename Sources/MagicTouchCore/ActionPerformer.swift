import ApplicationServices

/// Executes actions. A protocol so the app can be tested with a recording fake.
public protocol ActionPerformer {
    func perform(_ action: Action)
}

/// Performs actions by sending the standard macOS / browser keyboard shortcuts.
public struct SystemActionPerformer: ActionPerformer {
    public init() {}

    public func perform(_ action: Action) {
        shortcut(for: action).post()
    }

    /// Ctrl+Tab variants work in Safari, Firefox, Chrome, Edge, Arc and Brave on every
    /// keyboard layout.
    public func shortcut(for action: Action) -> KeyboardShortcut {
        switch action {
        case .previousTab: KeyboardShortcut(KeyboardShortcut.tab, [.maskControl, .maskShift])
        case .nextTab: KeyboardShortcut(KeyboardShortcut.tab, .maskControl)
        case .closeTab: KeyboardShortcut(.character("w"), .maskCommand)
        }
    }
}

public enum Accessibility {
    /// True if the process may post keystrokes. With `prompt`, macOS shows the
    /// permission dialog when it isn't granted yet.
    @discardableResult
    public static func isTrusted(prompt: Bool) -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: prompt] as CFDictionary)
    }

    public static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
}
