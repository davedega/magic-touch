import Foundation

/// N fingers land together (no resting finger) and swipe quickly in one direction.
/// Fires as soon as every finger has travelled far enough, without waiting for a lift.
public struct SwipeDetector: GestureDetector {
    public var fingers: Int
    public var direction: SlideDirection
    /// Distance (mm) each finger must travel in `direction`.
    public var minDistance: Double
    /// Travel in `direction` must be this many times the sideways drift.
    public var directionRatio: Double = 2.0
    /// All fingers must touch down within this time of each other.
    public var maxLandingSpread: TimeInterval = 0.12
    /// The swipe must complete within this time of the first finger landing (rules out slow scrolls).
    public var maxDuration: TimeInterval = 0.5

    public init(fingers: Int, direction: SlideDirection, minDistance: Double) {
        self.fingers = fingers
        self.direction = direction
        self.minDistance = minDistance
    }

    public var gesture: GestureID { .swipe(fingers: fingers, direction) }
    public var gestures: [GestureID] { [gesture] }

    public func detect(_ u: TrackerUpdate, log: ((String) -> Void)?) -> Detection? {
        let contacts = Array(u.active.values)
        guard contacts.count == fingers, contacts.allSatisfy({ !$0.claimed }) else { return nil }
        guard contacts.allSatisfy(traveledEnough) else { return nil }

        let first = contacts.map(\.start).min()!, last = contacts.map(\.start).max()!
        if last - first > maxLandingSpread {
            log?(String(format: "swipe %@: fingers landed %.0f ms apart (max %.0f ms)",
                        gesture.rawValue, (last - first) * 1000, maxLandingSpread * 1000))
            return nil
        }
        if u.time - first > maxDuration {
            log?(String(format: "swipe %@: too slow (max %.0f ms)", gesture.rawValue, maxDuration * 1000))
            return nil
        }
        return Detection(gesture: gesture, claimed: Set(contacts.map(\.id)))
    }

    private func traveledEnough(_ c: Contact) -> Bool {
        let (along, across): (Double, Double) = switch direction {
        case .left: (-c.dx, c.dy)
        case .right: (c.dx, c.dy)
        case .up: (c.dy, c.dx)
        case .down: (-c.dy, c.dx)
        }
        return along >= minDistance && along >= directionRatio * abs(across)
    }
}
