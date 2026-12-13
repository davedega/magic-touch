import Foundation

/// User-adjustable sensitivity, applied on top of each device's profile.
public struct GestureTuning: Sendable, Equatable {
    public var tapMaxDuration: TimeInterval = 0.25
    public var restDuration: TimeInterval = 0.15
    /// Multiplier on distance thresholds (tap side offset, slide length).
    public var distanceScale: Double = 1.0
    public init() {}
}

/// Everything needed to recognise gestures on one kind of device.
public struct GestureProfile: Sendable {
    public var tracker: TrackerConfig
    /// Ignore new gestures for this long after one fires (contact jitter guard).
    public var cooldown: TimeInterval
    /// Checked in order; the first match wins.
    public var detectors: [any GestureDetector]

    public init(tracker: TrackerConfig, cooldown: TimeInterval = 0.08, detectors: [any GestureDetector]) {
        self.tracker = tracker
        self.cooldown = cooldown
        self.detectors = detectors
    }

    public var gestures: [GestureID] { detectors.flatMap(\.gestures) }
}

/// Feeds frames from one device through its tracker and detectors.
public final class GestureEngine {
    public let profile: GestureProfile
    /// Only these gestures fire (nil = all).
    public var enabledGestures: Set<GestureID>?
    public var debugLog: ((String) -> Void)?

    private let tracker: ContactTracker
    private var lastFire: TimeInterval = -.infinity

    public init(profile: GestureProfile) {
        self.profile = profile
        self.tracker = ContactTracker(config: profile.tracker)
    }

    public func reset() {
        tracker.reset()
    }

    public func process(_ frame: TouchFrame) -> GestureID? {
        let update = tracker.update(frame)
        if update.time - lastFire < profile.cooldown {
            if !update.lifted.isEmpty { debugLog?("ignored: cooldown after previous gesture") }
            return nil
        }
        for detector in profile.detectors {
            guard let detection = detector.detect(update, log: debugLog) else { continue }
            if let enabled = enabledGestures, !enabled.contains(detection.gesture) {
                debugLog?("\(detection.gesture) detected but disabled")
                continue
            }
            tracker.claim(detection.claimed)
            lastFire = update.time
            return detection.gesture
        }
        return nil
    }
}
