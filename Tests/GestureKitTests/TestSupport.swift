import GestureKit

/// Builds frame sequences at 100 Hz.
struct Script {
    var t: Double = 0
    var frames: [TouchFrame] = []

    mutating func hold(_ touches: [TouchPoint], for seconds: Double) {
        let steps = Int((seconds / 0.01).rounded())
        for _ in 0..<steps {
            frames.append(TouchFrame(timestamp: t, touches: touches))
            t += 0.01
        }
    }

    /// Moves the given fingers by (dx, dy) mm per frame for `frames` frames while
    /// `still` fingers stay put. Returns the fingers' final positions.
    @discardableResult
    mutating func slide(_ moving: [TouchPoint], dx: Double, dy: Double, frames count: Int,
                        still: [TouchPoint]) -> [TouchPoint] {
        var current = moving
        for _ in 0..<count {
            current = current.map { TouchPoint(id: $0.id, x: $0.x + dx, y: $0.y + dy) }
            hold(still + current, for: 0.01)
        }
        return current
    }

    func run(_ engine: GestureEngine) -> [GestureID] {
        frames.compactMap { engine.process($0) }
    }
}

enum Profiles {
    static func trackpad(tapOffset: Double = 5) -> GestureProfile {
        var tap = RestTapDetector()
        tap.minSideOffset = tapOffset
        var close = RestSlideDetector(fingers: 2, direction: .down, side: .rightOfRest,
                                      minDistance: 7, maxDistanceFromRest: 45)
        close.directionRatio = 0.85
        return GestureProfile(tracker: TrackerConfig(), detectors: [close, tap])
    }

    static func magicMouse() -> GestureProfile {
        var tracker = TrackerConfig()
        tracker.stillRadius = 1.5
        var tap = RestTapDetector()
        tap.maxMovement = 2.5
        tap.minSideOffset = 3
        let close = SwipeDetector(fingers: 2, direction: .down, minDistance: 8)
        return GestureProfile(tracker: tracker, detectors: [close, tap])
    }
}
