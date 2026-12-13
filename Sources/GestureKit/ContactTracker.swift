import Foundation

/// The life of one finger on the surface, from touch-down to lift.
public struct Contact: Sendable, Equatable {
    public let id: Int32
    public let start: TimeInterval
    public let startX: Double
    public let startY: Double
    public internal(set) var x: Double
    public internal(set) var y: Double
    /// Last time the finger moved more than the still radius.
    public internal(set) var stillSince: TimeInterval
    /// Largest distance from the touch-down point (mm).
    public internal(set) var maxMovement: Double = 0
    /// Fingers that were resting when this one touched down.
    public let restingAtTouchDown: Set<Int32>
    /// Most fingers on the surface at once while this one was down.
    public internal(set) var peakContacts: Int
    /// True once a gesture has used this finger, so no other gesture fires from it.
    public internal(set) var claimed = false

    var stillRefX: Double
    var stillRefY: Double

    public var dx: Double { x - startX }
    public var dy: Double { y - startY }
}

public struct TrackerConfig: Sendable, Equatable {
    /// A finger must stay within `stillRadius` (mm) for `restDuration` to count as resting.
    public var restDuration: TimeInterval = 0.15
    public var stillRadius: Double = 2.0
    public init() {}
}

/// What changed in one frame. Detectors read this; they never mutate tracker state.
public struct TrackerUpdate: Sendable {
    public let time: TimeInterval
    /// Fingers currently down.
    public let active: [Int32: Contact]
    /// Fingers that lifted in this frame (final state).
    public let lifted: [Contact]

    /// Resting fingers from `contact`'s touch-down that are still down now.
    public func anchors(of contact: Contact) -> [Contact] {
        contact.restingAtTouchDown.compactMap { active[$0] }
    }
}

/// Turns raw frames into per-finger contacts with timing and movement history.
public final class ContactTracker {
    public var config: TrackerConfig
    private var contacts: [Int32: Contact] = [:]

    public init(config: TrackerConfig = TrackerConfig()) {
        self.config = config
    }

    public func reset() {
        contacts.removeAll()
    }

    public func claim(_ ids: Set<Int32>) {
        for id in ids { contacts[id]?.claimed = true }
    }

    public func update(_ frame: TouchFrame) -> TrackerUpdate {
        let t = frame.timestamp
        let resting = Set(contacts.values.filter { !$0.claimed && t - $0.stillSince >= config.restDuration }.map(\.id))
        let ids = Set(frame.touches.map(\.id))

        for touch in frame.touches {
            if var c = contacts[touch.id] {
                c.x = touch.x
                c.y = touch.y
                if hypot(touch.x - c.stillRefX, touch.y - c.stillRefY) > config.stillRadius {
                    c.stillRefX = touch.x
                    c.stillRefY = touch.y
                    c.stillSince = t
                }
                c.maxMovement = max(c.maxMovement, hypot(c.dx, c.dy))
                c.peakContacts = max(c.peakContacts, ids.count)
                contacts[touch.id] = c
            } else {
                contacts[touch.id] = Contact(
                    id: touch.id, start: t, startX: touch.x, startY: touch.y,
                    x: touch.x, y: touch.y, stillSince: t,
                    restingAtTouchDown: resting, peakContacts: ids.count,
                    stillRefX: touch.x, stillRefY: touch.y
                )
            }
        }

        var lifted: [Contact] = []
        for (id, c) in contacts where !ids.contains(id) {
            lifted.append(c)
            contacts[id] = nil
        }
        return TrackerUpdate(time: t, active: contacts, lifted: lifted.sorted { $0.start < $1.start })
    }
}
