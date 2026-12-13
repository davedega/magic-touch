import GestureKit
import MagicTouchCore
import Testing

/// Guards the catalog as it grows: every binding must be detectable, unambiguous,
/// and every action must be reachable on at least one device.
@Suite struct GestureCatalogTests {
    @Test(arguments: DeviceFamily.allCases)
    func everyBoundGestureHasADetector(_ family: DeviceFamily) {
        let detectable = Set(GestureCatalog.profile(for: family).gestures)
        for binding in GestureCatalog.bindings(for: family) {
            #expect(detectable.contains(binding.gesture), "\(binding.gesture) on \(family) has no detector")
        }
    }

    @Test(arguments: DeviceFamily.allCases)
    func noGestureIsBoundTwice(_ family: DeviceFamily) {
        let gestures = GestureCatalog.bindings(for: family).map(\.gesture)
        #expect(gestures.count == Set(gestures).count)
    }

    @Test func everyActionIsBound() {
        let bound = Set(GestureCatalog.bindings.map(\.action))
        for action in Action.allCases {
            #expect(bound.contains(action), "\(action) has no gesture")
        }
    }

    @Test func browserActionsOnlyRunInBrowsers() {
        let browsers: Set = ["com.apple.Safari"]
        #expect(ActionScope.browsers.allows(frontmostBundleID: "com.apple.Safari", browsers: browsers))
        #expect(!ActionScope.browsers.allows(frontmostBundleID: "com.apple.finder", browsers: browsers))
        #expect(!ActionScope.browsers.allows(frontmostBundleID: nil, browsers: browsers))
    }

    @Test func closeTabIsCommandW() {
        let shortcut = SystemActionPerformer().shortcut(for: .closeTab)
        #expect(shortcut.modifiers == .maskCommand)
        guard case .character("w") = shortcut.key else {
            Issue.record("close tab should be ⌘W resolved through the keyboard layout")
            return
        }
    }

    @Test(arguments: [(67.0, true), (75.0, false)])
    func trackpadCloseTabWithVerticalGap(slideY: Double, shouldClose: Bool) {
        let engine = GestureEngine(profile: GestureCatalog.profile(for: .trackpad))
        let rest = TouchPoint(id: 1, x: 89, y: 29)
        var detected: [GestureID] = []
        for frame in 0..<50 {
            if let gesture = engine.process(TouchFrame(timestamp: Double(frame) * 0.01, touches: [rest])) {
                detected.append(gesture)
            }
        }
        for frame in 0..<16 {
            let y = slideY - Double(frame)
            let touches = [rest, TouchPoint(id: 2, x: 105, y: y), TouchPoint(id: 3, x: 125, y: y)]
            if let gesture = engine.process(TouchFrame(timestamp: 0.5 + Double(frame) * 0.01, touches: touches)) {
                detected.append(gesture)
            }
        }
        #expect(detected == (shouldClose ? [.slide(fingers: 2, .down)] : []))
    }
}
