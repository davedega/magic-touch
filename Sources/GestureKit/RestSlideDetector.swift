import Foundation

/// Keep one finger still, slide N other fingers in one direction. Fires as soon as the
/// fingers have travelled far enough, without waiting for them to lift.
public struct RestSlideDetector: GestureDetector {
    /// Where the sliding fingers must start relative to the resting finger.
    public enum Side: Sendable { case leftOfRest, rightOfRest, any }

    public var fingers: Int
    public var direction: SlideDirection
    public var side: Side
    /// Distance (mm) each finger must travel in `direction`.
    public var minDistance: Double
    /// Travel in `direction` must be this many times the sideways drift.
    public var directionRatio: Double = 2.0
    /// The slide must complete within this time of the fingers landing (rules out scrolls).
    public var maxDuration: TimeInterval = 0.6
    /// The resting finger may drift this much (mm) from where it landed.
    public var maxRestMovement: Double = 5.0
    /// The resting finger may land at most this long after the sliding fingers.
    public var landingTolerance: TimeInterval = 0.05
    /// If set, the nearest sliding finger must start within this distance (mm) of a
    /// resting finger. Rejects a thumb resting low on the trackpad during a scroll,
    /// while allowing an index that rests low with the other fingers stretched above it.
    public var maxDistanceFromRest: Double?

    public init(fingers: Int, direction: SlideDirection, side: Side, minDistance: Double,
                maxDistanceFromRest: Double? = nil) {
        self.fingers = fingers
        self.direction = direction
        self.side = side
        self.minDistance = minDistance
        self.maxDistanceFromRest = maxDistanceFromRest
    }

    public var gesture: GestureID { .slide(fingers: fingers, direction) }
    public var gestures: [GestureID] { [gesture] }

    public func detect(_ u: TrackerUpdate, log: ((String) -> Void)?) -> Detection? {
        if let log { explainMisses(u, log) }
        // The resting finger is whichever one stays put while the others slide. It need
        // not have been still beforehand: on a quick first try the index is often still
        // settling when the other fingers land.
        let free = u.active.values.filter { !$0.claimed }
        guard free.count == u.active.count else { return nil } // a finger already used by a gesture
        let movers = free.filter { $0.maxMovement > maxRestMovement }
        guard movers.count == fingers,
              movers.allSatisfy({ u.time - $0.start <= maxDuration }),
              movers.allSatisfy(traveledEnough) else { return nil }
        let lastLanding = movers.map(\.start).max()!
        let anchors = free.filter { $0.maxMovement <= maxRestMovement && $0.start <= lastLanding + landingTolerance }
        guard !anchors.isEmpty, free.count == fingers + anchors.count else { return nil } // stray fingers

        // Judge the side by the sliding fingers' centre: with an angled hand, the
        // middle finger can land almost straight above the resting index.
        let anchorMinX = anchors.map(\.x).min()!, anchorMaxX = anchors.map(\.x).max()!
        let moversX = movers.map(\.startX).reduce(0, +) / Double(movers.count)
        func where_() -> String {
            let rest = anchors.map { String(format: "(%.0f, %.0f)", $0.x, $0.y) }.joined(separator: " ")
            let slid = movers.map { String(format: "(%.0f, %.0f)", $0.startX, $0.startY) }.joined(separator: " ")
            return "resting \(rest), sliding from \(slid)"
        }
        switch side {
        case .leftOfRest where moversX >= anchorMinX:
            log?("slide \(gesture): fingers must start left of the resting finger — \(where_())"); return nil
        case .rightOfRest where moversX <= anchorMaxX:
            log?("slide \(gesture): fingers must start right of the resting finger — \(where_())"); return nil
        default: break
        }
        if let limit = maxDistanceFromRest {
            let nearest = movers.flatMap { m in anchors.map { hypot($0.x - m.startX, $0.y - m.startY) } }.min()!
            if nearest > limit {
                log?(String(format: "slide %@: nearest sliding finger is %.0f mm from the resting finger (max %.0f mm) — %@",
                            gesture.rawValue, nearest, limit, where_()))
                return nil
            }
        }
        return Detection(gesture: gesture, claimed: Set(movers.map(\.id)))
    }

    private func travel(_ c: Contact) -> (along: Double, across: Double) {
        switch direction {
        case .left: (-c.dx, c.dy)
        case .right: (c.dx, c.dy)
        case .up: (c.dy, c.dx)
        case .down: (-c.dy, c.dx)
        }
    }

    private func traveledEnough(_ c: Contact) -> Bool {
        let (along, across) = travel(c)
        return along >= minDistance && along >= directionRatio * abs(across)
    }

    /// Debug only: when a finger slid in `direction` during a gesture-sized touch but
    /// nothing fired, say which threshold it missed.
    private func explainMisses(_ u: TrackerUpdate, _ log: (String) -> Void) {
        for c in u.lifted where !c.claimed && c.peakContacts > fingers {
            let (along, across) = travel(c)
            guard along >= 3 else { continue } // a tap or a slide the other way
            let reasons = [
                along < minDistance ? String(format: "too short (need %.0f mm)", minDistance) : nil,
                along < directionRatio * abs(across) ? String(format: "too slanted (need %.1f× straighter)", directionRatio) : nil,
                c.peakContacts > fingers + 1 ? "extra finger on the trackpad" : nil,
            ].compactMap { $0 }
            log(String(format: "slide %@ missed: finger slid %.1f mm %@ (%.1f mm sideways, %.0f°), down for %.0f ms, %d fingers on pad%@",
                       gesture.rawValue, along, "\(direction)", abs(across),
                       atan2(abs(across), along) * 180 / .pi, (u.time - c.start) * 1000, c.peakContacts,
                       reasons.isEmpty ? " — no finger stayed put, other fingers slid too, or slower than \(Int(maxDuration * 1000)) ms" : ": " + reasons.joined(separator: ", ")))
        }
    }
}
