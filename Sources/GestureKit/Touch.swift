import Foundation

/// One finger contact in physical units (millimetres, y grows upward) so thresholds
/// work the same on a large trackpad and the small Magic Mouse surface.
public struct TouchPoint: Sendable, Equatable {
    public var id: Int32
    public var x: Double
    public var y: Double

    public init(id: Int32, x: Double, y: Double) {
        self.id = id
        self.x = x
        self.y = y
    }
}

/// All fingers currently touching one device at one instant.
public struct TouchFrame: Sendable, Equatable {
    public var timestamp: TimeInterval
    public var touches: [TouchPoint]

    public init(timestamp: TimeInterval, touches: [TouchPoint]) {
        self.timestamp = timestamp
        self.touches = touches
    }
}

/// Identifies a physical gesture, independent of what it does. Actions are bound to
/// gestures elsewhere (see `GestureCatalog` in MagicTouchCore), so the same gesture can
/// later map to different actions per device or per app.
public struct GestureID: RawRepresentable, Hashable, Sendable, Codable, CustomStringConvertible {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public var description: String { rawValue }

    /// Rest a finger, tap another to its left / right.
    public static let tapLeftOfRest = GestureID(rawValue: "rest.tap.left")
    public static let tapRightOfRest = GestureID(rawValue: "rest.tap.right")
    /// Rest a finger, slide other finger(s) in a direction.
    public static func slide(fingers: Int, _ direction: SlideDirection) -> GestureID {
        GestureID(rawValue: "rest.slide\(fingers).\(direction.rawValue)")
    }
    /// N fingers land together and swipe in a direction (no resting finger).
    public static func swipe(fingers: Int, _ direction: SlideDirection) -> GestureID {
        GestureID(rawValue: "swipe\(fingers).\(direction.rawValue)")
    }
}

public enum SlideDirection: String, Sendable, CaseIterable {
    case left, right, up, down
}
