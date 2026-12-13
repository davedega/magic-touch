import GestureKit
import Testing

private let anchor = TouchPoint(id: 1, x: 50, y: 40)
private func engine() -> GestureEngine { GestureEngine(profile: Profiles.trackpad()) }

@Test func tapLeftOfRestingFinger() {
    var s = Script()
    s.hold([anchor], for: 0.3)
    s.hold([anchor, TouchPoint(id: 2, x: 35, y: 42)], for: 0.08)
    s.hold([anchor], for: 0.1)
    #expect(s.run(engine()) == [.tapLeftOfRest])
}

@Test func tapRightOfRestingFinger() {
    var s = Script()
    s.hold([anchor], for: 0.3)
    s.hold([anchor, TouchPoint(id: 2, x: 65, y: 42)], for: 0.08)
    s.hold([anchor], for: 0.1)
    #expect(s.run(engine()) == [.tapRightOfRest])
}

@Test func noRestingFingerNoTap() {
    var s = Script() // two fingers landing together (two-finger tap / right click)
    s.hold([anchor, TouchPoint(id: 2, x: 65, y: 42)], for: 0.08)
    s.hold([anchor], for: 0.1)
    #expect(s.run(engine()).isEmpty)
}

@Test func slowPressIsNotATap() {
    var s = Script()
    s.hold([anchor], for: 0.3)
    s.hold([anchor, TouchPoint(id: 2, x: 65, y: 42)], for: 0.5)
    s.hold([anchor], for: 0.1)
    #expect(s.run(engine()).isEmpty)
}

@Test func movingFingerIsNotATap() {
    var s = Script()
    s.hold([anchor], for: 0.3)
    s.slide([TouchPoint(id: 2, x: 65, y: 42)], dx: 1, dy: 0, frames: 10, still: [anchor])
    s.hold([anchor], for: 0.1)
    #expect(s.run(engine()).isEmpty)
}

@Test func twoFingerScrollIsNotATap() {
    var s = Script() // both fingers move together: neither becomes a resting finger
    for i in 0..<30 {
        let y = 40 + Double(i)
        s.hold([TouchPoint(id: 1, x: 50, y: y), TouchPoint(id: 2, x: 65, y: y)], for: 0.01)
    }
    s.hold([], for: 0.1)
    #expect(s.run(engine()).isEmpty)
}

@Test func restingFingerLiftingWithTapCancels() {
    var s = Script()
    s.hold([anchor], for: 0.3)
    s.hold([anchor, TouchPoint(id: 2, x: 65, y: 42)], for: 0.08)
    s.hold([], for: 0.1)
    #expect(s.run(engine()).isEmpty)
}

@Test func tapTooCloseToRestingFingerIsIgnored() {
    var s = Script()
    s.hold([anchor], for: 0.3)
    s.hold([anchor, TouchPoint(id: 2, x: 52, y: 55)], for: 0.08)
    s.hold([anchor], for: 0.1)
    #expect(s.run(engine()).isEmpty)
}

@Test func multiFingerTapIsNotASingleTap() {
    var s = Script() // reserved for future gestures (e.g. open link in new tab)
    s.hold([anchor], for: 0.3)
    s.hold([anchor, TouchPoint(id: 2, x: 65, y: 42), TouchPoint(id: 3, x: 80, y: 42)], for: 0.08)
    s.hold([anchor], for: 0.1)
    #expect(s.run(engine()).isEmpty)
}

@Test func cooldownSuppressesJitterDoubleFire() {
    var s = Script()
    s.hold([anchor], for: 0.3)
    s.hold([anchor, TouchPoint(id: 2, x: 65, y: 42)], for: 0.05)
    s.hold([anchor], for: 0.03)
    s.hold([anchor, TouchPoint(id: 3, x: 65, y: 42)], for: 0.03) // lifts 60 ms after the first
    s.hold([anchor], for: 0.1)
    #expect(s.run(engine()) == [.tapRightOfRest])
}

@Test func rapidTappingFiresEveryTap() {
    var s = Script()
    s.hold([anchor], for: 0.3)
    for i in 0..<8 { // ~8 taps per second
        s.hold([anchor, TouchPoint(id: Int32(10 + i), x: 65, y: 42)], for: 0.06)
        s.hold([anchor], for: 0.06)
    }
    #expect(s.run(engine()) == Array(repeating: .tapRightOfRest, count: 8))
}

@Test func disabledGestureDoesNotFire() {
    var s = Script()
    s.hold([anchor], for: 0.3)
    s.hold([anchor, TouchPoint(id: 2, x: 35, y: 42)], for: 0.06)
    s.hold([anchor], for: 0.1)
    let e = engine()
    e.enabledGestures = [.tapRightOfRest]
    #expect(s.run(e).isEmpty)
}

@Test func magicMouseUsesSmallerOffsets() {
    var s = Script()
    let a = TouchPoint(id: 1, x: 25, y: 60)
    s.hold([a], for: 0.3)
    s.hold([a, TouchPoint(id: 2, x: 21, y: 60)], for: 0.06)
    s.hold([a], for: 0.1)
    #expect(s.run(GestureEngine(profile: Profiles.magicMouse())) == [.tapLeftOfRest])
    #expect(s.run(engine()).isEmpty) // 4 mm < trackpad's 5 mm
}
