import Foundation

/// Something a gesture can do. Add a case here, give it a shortcut in
/// `SystemActionPerformer`, and bind it to gestures in `GestureCatalog`.
public enum Action: String, CaseIterable, Sendable, Codable, Identifiable {
    case previousTab
    case nextTab
    case closeTab

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .previousTab: "Previous tab"
        case .nextTab: "Next tab"
        case .closeTab: "Close tab"
        }
    }

    /// SF Symbol shown briefly in the menu bar when the action runs.
    public var symbolName: String {
        switch self {
        case .previousTab: "arrow.left"
        case .nextTab: "arrow.right"
        case .closeTab: "xmark"
        }
    }

    /// Where the action is allowed to run. Outside its scope the touch stays a normal touch.
    public var scope: ActionScope {
        switch self {
        case .previousTab, .nextTab, .closeTab: .browsers
        }
    }
}

public enum ActionScope: Sendable {
    /// Only in apps from the user's browser list.
    case browsers
    /// In any app.
    case anyApp

    public func allows(frontmostBundleID: String?, browsers: Set<String>) -> Bool {
        switch self {
        case .anyApp: true
        case .browsers: frontmostBundleID.map(browsers.contains) ?? false
        }
    }
}
