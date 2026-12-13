import Foundation
import GestureKit
import MagicTouchCore

/// User preferences, persisted in UserDefaults.
final class AppSettings: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var enabled: Bool { didSet { defaults.set(enabled, forKey: Key.enabled) } }
    /// Device families switched off by the user.
    @Published var disabledFamilies: Set<String> { didSet { save(disabledFamilies, Key.disabledFamilies) } }
    /// Actions switched off by the user. Stored as "disabled" so new actions default to on.
    @Published var disabledActions: Set<String> { didSet { save(disabledActions, Key.disabledActions) } }

    /// How quickly the tapping finger must lift (ms).
    @Published var tapMaxMs: Double { didSet { defaults.set(tapMaxMs, forKey: Key.tapMaxMs) } }
    /// How long the resting finger must be still before gestures count (ms).
    @Published var restDelayMs: Double { didSet { defaults.set(restDelayMs, forKey: Key.restDelayMs) } }
    /// Multiplier on distance thresholds.
    @Published var distanceScale: Double { didSet { defaults.set(distanceScale, forKey: Key.distanceScale) } }

    /// Bundle IDs where browser actions run.
    @Published var enabledApps: Set<String> { didSet { save(enabledApps, Key.enabledApps) } }
    /// Extra apps the user added beyond the built-in browser list.
    @Published var customApps: [String] { didSet { defaults.set(customApps, forKey: Key.customApps) } }

    private enum Key {
        static let enabled = "enabled"
        static let disabledFamilies = "disabledFamilies"
        static let disabledActions = "disabledActions"
        static let tapMaxMs = "tapMaxMs"
        static let restDelayMs = "restDelayMs"
        static let distanceScale = "sideDistanceScale" // name kept for existing installs
        static let enabledApps = "enabledApps"
        static let customApps = "customApps"
    }

    private static let defaultTuning = GestureTuning()

    init() {
        defaults.register(defaults: [
            Key.enabled: true,
            Key.tapMaxMs: Self.defaultTuning.tapMaxDuration * 1000,
            Key.restDelayMs: Self.defaultTuning.restDuration * 1000,
            Key.distanceScale: Self.defaultTuning.distanceScale,
            Key.enabledApps: Array(BrowserFocus.defaultBundleIDs),
        ])
        enabled = defaults.bool(forKey: Key.enabled)
        disabledFamilies = Set(defaults.stringArray(forKey: Key.disabledFamilies) ?? [])
        disabledActions = Set(defaults.stringArray(forKey: Key.disabledActions) ?? [])
        tapMaxMs = defaults.double(forKey: Key.tapMaxMs)
        restDelayMs = defaults.double(forKey: Key.restDelayMs)
        distanceScale = defaults.double(forKey: Key.distanceScale)
        enabledApps = Set(defaults.stringArray(forKey: Key.enabledApps) ?? [])
        customApps = defaults.stringArray(forKey: Key.customApps) ?? []

        // Migrate the phase-4 per-device switches.
        if defaults.object(forKey: "trackpadEnabled") as? Bool == false { disabledFamilies.insert(DeviceFamily.trackpad.rawValue) }
        if defaults.object(forKey: "magicMouseEnabled") as? Bool == false { disabledFamilies.insert(DeviceFamily.magicMouse.rawValue) }
        defaults.removeObject(forKey: "trackpadEnabled")
        defaults.removeObject(forKey: "magicMouseEnabled")
    }

    var tuning: GestureTuning {
        var t = GestureTuning()
        t.tapMaxDuration = tapMaxMs / 1000
        t.restDuration = restDelayMs / 1000
        t.distanceScale = distanceScale
        return t
    }

    func resetTuning() {
        tapMaxMs = Self.defaultTuning.tapMaxDuration * 1000
        restDelayMs = Self.defaultTuning.restDuration * 1000
        distanceScale = Self.defaultTuning.distanceScale
    }

    func isEnabled(_ family: DeviceFamily) -> Bool { !disabledFamilies.contains(family.rawValue) }
    func isEnabled(_ action: Action) -> Bool { !disabledActions.contains(action.rawValue) }

    func setEnabled(_ family: DeviceFamily, _ on: Bool) {
        if on { disabledFamilies.remove(family.rawValue) } else { disabledFamilies.insert(family.rawValue) }
    }

    func setEnabled(_ action: Action, _ on: Bool) {
        if on { disabledActions.remove(action.rawValue) } else { disabledActions.insert(action.rawValue) }
    }

    /// Gestures that should fire on a device family given the enabled actions.
    func enabledGestures(for family: DeviceFamily) -> Set<GestureID> {
        Set(GestureCatalog.bindings(for: family).filter { isEnabled($0.action) }.map(\.gesture))
    }

    private func save(_ set: Set<String>, _ key: String) {
        defaults.set(set.sorted(), forKey: key)
    }
}
