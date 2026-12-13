import GestureKit

/// Device families that get their own gesture set and thresholds.
public enum DeviceFamily: String, CaseIterable, Sendable {
    case trackpad
    case magicMouse

    public var displayName: String {
        switch self {
        case .trackpad: "Trackpad"
        case .magicMouse: "Magic Mouse"
        }
    }
}

extension MultitouchDevice {
    public var family: DeviceFamily { kind == .magicMouse ? .magicMouse : .trackpad }
}

/// One gesture on one device family, bound to an action.
public struct GestureBinding: Sendable {
    public var family: DeviceFamily
    public var gesture: GestureID
    public var action: Action
    /// How to perform it, shown in Settings.
    public var instructions: String
}

/// The single source of truth for which gestures exist and what they do.
/// To add a gesture: add (or reuse) a detector in `profile(for:)`, then add a binding.
public enum GestureCatalog {
    public static let bindings: [GestureBinding] = [
        // Trackpad
        GestureBinding(family: .trackpad, gesture: .tapLeftOfRest, action: .previousTab,
                       instructions: "Rest one finger, tap another finger to its left"),
        GestureBinding(family: .trackpad, gesture: .tapRightOfRest, action: .nextTab,
                       instructions: "Rest one finger, tap another finger to its right"),
        GestureBinding(family: .trackpad, gesture: .slide(fingers: 2, .down), action: .closeTab,
                       instructions: "Rest index finger, slide middle + ring fingers down"),

        // Magic Mouse
        GestureBinding(family: .magicMouse, gesture: .tapLeftOfRest, action: .previousTab,
                       instructions: "Rest middle finger, tap index finger to its left"),
        GestureBinding(family: .magicMouse, gesture: .tapRightOfRest, action: .nextTab,
                       instructions: "Rest index finger, tap middle finger to its right"),
        GestureBinding(family: .magicMouse, gesture: .swipe(fingers: 2, .down), action: .closeTab,
                       instructions: "Swipe index + middle fingers down together"),
    ]

    public static func bindings(for family: DeviceFamily) -> [GestureBinding] {
        bindings.filter { $0.family == family }
    }

    public static func action(for gesture: GestureID, on family: DeviceFamily) -> Action? {
        bindings.first { $0.family == family && $0.gesture == gesture }?.action
    }

    /// Detectors and thresholds per device family. Distances are in millimetres.
    public static func profile(for family: DeviceFamily, tuning: GestureTuning = GestureTuning()) -> GestureProfile {
        var tracker = TrackerConfig()
        tracker.restDuration = tuning.restDuration
        let scale = tuning.distanceScale

        var tap = RestTapDetector()
        tap.maxDuration = tuning.tapMaxDuration

        switch family {
        case .trackpad:
            tap.minSideOffset = 5.0 * scale
            var closeTab = RestSlideDetector(fingers: 2, direction: .down, side: .rightOfRest,
                                             minDistance: 7 * scale, maxDistanceFromRest: 45)
            // A hand resting at an angle pulls the fingers down diagonally: accept up to ~50°.
            closeTab.directionRatio = 0.85
            return GestureProfile(tracker: tracker, detectors: [closeTab, tap])

        case .magicMouse:
            // Small surface: tighter stillness and distances.
            tracker.stillRadius = 1.5
            tap.maxMovement = 2.5
            tap.minSideOffset = 3.0 * scale
            let closeTab = SwipeDetector(fingers: 2, direction: .down, minDistance: 8 * scale)
            return GestureProfile(tracker: tracker, detectors: [closeTab, tap])
        }
    }
}
