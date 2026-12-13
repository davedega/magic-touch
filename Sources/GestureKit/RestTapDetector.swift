import Foundation

/// Rest one finger, quickly tap another finger to its left or right.
public struct RestTapDetector: GestureDetector {
    public var left: GestureID = .tapLeftOfRest
    public var right: GestureID = .tapRightOfRest
    /// The tap must lift within this time...
    public var maxDuration: TimeInterval = 0.25
    /// ...move less than this (mm)...
    public var maxMovement: Double = 3.0
    /// ...and land at least this far (mm) to the side of the resting finger.
    public var minSideOffset: Double = 5.0

    public init() {}

    public var gestures: [GestureID] { [left, right] }

    public func detect(_ u: TrackerUpdate, log: ((String) -> Void)?) -> Detection? {
        for c in u.lifted where !c.claimed {
            if let gesture = evaluate(c, u, log) {
                return Detection(gesture: gesture, claimed: [c.id])
            }
        }
        return nil
    }

    private func evaluate(_ c: Contact, _ u: TrackerUpdate, _ log: ((String) -> Void)?) -> GestureID? {
        let duration = u.time - c.start
        func reject(_ reason: String) -> GestureID? {
            log?(String(format: "tap: lifted after %.0f ms, moved %.1f mm → ignored: %@",
                        duration * 1000, c.maxMovement, reason))
            return nil
        }

        if duration > maxDuration { return reject(String(format: "held too long (max %.0f ms)", maxDuration * 1000)) }
        if c.maxMovement > maxMovement { return reject(String(format: "moved too much (max %.1f mm)", maxMovement)) }

        // The resting finger(s) must still be down when the tap lifts.
        let anchors = u.anchors(of: c)
        guard let minX = anchors.map(\.x).min(), let maxX = anchors.map(\.x).max() else {
            return reject(c.restingAtTouchDown.isEmpty ? "no resting finger" : "resting finger lifted too")
        }
        // Exactly one finger tapping: multi-finger taps are reserved for other gestures.
        if c.peakContacts > c.restingAtTouchDown.count + 1 { return reject("more than one finger tapped") }

        if c.startX <= minX - minSideOffset { return left }
        if c.startX >= maxX + minSideOffset { return right }
        return reject(String(format: "too close to resting finger (need %.1f mm)", minSideOffset))
    }
}
