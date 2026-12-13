import Foundation

/// A recognised gesture plus the fingers it used up.
public struct Detection: Sendable, Equatable {
    public var gesture: GestureID
    public var claimed: Set<Int32>

    public init(gesture: GestureID, claimed: Set<Int32>) {
        self.gesture = gesture
        self.claimed = claimed
    }
}

/// One kind of gesture. Detectors are stateless value types: all history lives in
/// `ContactTracker`, so adding a gesture means adding one detector, nothing else.
public protocol GestureDetector: Sendable {
    /// Every gesture this detector can emit.
    var gestures: [GestureID] { get }
    /// Inspect the latest update. `log` receives human-readable rejection reasons.
    func detect(_ update: TrackerUpdate, log: ((String) -> Void)?) -> Detection?
}
