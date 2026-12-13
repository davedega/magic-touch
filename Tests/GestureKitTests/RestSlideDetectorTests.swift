import GestureKit
import Testing

// MARK: Trackpad — rest index, slide middle + ring down

private let index = TouchPoint(id: 1, x: 40, y: 50)
private let middle = TouchPoint(id: 2, x: 55, y: 52)
private let ring = TouchPoint(id: 3, x: 70, y: 50)
private func trackpad() -> GestureEngine { GestureEngine(profile: Profiles.trackpad()) }

@Test func twoFingerSlideDownClosesTab() {
    var s = Script()
    s.hold([index], for: 0.3)
    let end = s.slide([middle, ring], dx: 0, dy: -1, frames: 15, still: [index])
    s.hold([index] + end, for: 0.2) // keep holding: must fire only once
    s.hold([index], for: 0.1)       // lifting the slid fingers is not also a tap
    #expect(s.run(trackpad()) == [.slide(fingers: 2, .down)])
}

@Test func twoFingerSlideUpIsNotCloseTab() {
    var s = Script()
    s.hold([index], for: 0.3)
    s.slide([middle, ring], dx: 0, dy: 1, frames: 15, still: [index])
    s.hold([index], for: 0.1)
    #expect(s.run(trackpad()).isEmpty)
}

@Test func shortSlideDoesNothing() {
    var s = Script()
    s.hold([index], for: 0.3)
    s.slide([middle, ring], dx: 0, dy: -0.5, frames: 10, still: [index]) // 5 mm < 7 mm
    s.hold([index], for: 0.1)
    #expect(s.run(trackpad()).isEmpty)
}

@Test(arguments: [0.8, -0.8])
func diagonalSlideFromAngledHandClosesTab(dx: Double) {
    // Hand resting at an angle: the fingers come down ~39° off vertical.
    var s = Script()
    s.hold([index], for: 0.3)
    s.slide([middle, ring], dx: dx, dy: -1, frames: 10, still: [index])
    s.hold([index], for: 0.1)
    #expect(s.run(trackpad()) == [.slide(fingers: 2, .down)])
}

@Test func angledHandWithMiddleAboveIndexClosesTab() {
    // Middle lands straight above the resting index, ring to its right.
    var s = Script()
    s.hold([index], for: 0.3)
    s.slide([TouchPoint(id: 2, x: 39, y: 70), TouchPoint(id: 3, x: 58, y: 62)],
            dx: 0.8, dy: -1, frames: 10, still: [index])
    s.hold([index], for: 0.1)
    #expect(s.run(trackpad()) == [.slide(fingers: 2, .down)])
}

@Test func indexRestingLowWithFingersStretchedAboveClosesTab() {
    // Recorded on a real trackpad: ring finger lands ~50 mm above the resting index.
    let low = TouchPoint(id: 1, x: 88, y: 35)
    var s = Script()
    s.hold([low], for: 0.3)
    s.slide([TouchPoint(id: 2, x: 91, y: 74), TouchPoint(id: 3, x: 109, y: 87)],
            dx: 0.6, dy: -1.5, frames: 10, still: [low])
    s.hold([low], for: 0.1)
    #expect(s.run(trackpad()) == [.slide(fingers: 2, .down)])
}

@Test func indexLandingTogetherWithSlidingFingersClosesTab() {
    // Quick first try: all three fingers land at once, index stays put.
    var s = Script()
    s.slide([middle, ring], dx: 0, dy: -1.5, frames: 10, still: [index])
    s.hold([index], for: 0.1)
    #expect(s.run(trackpad()) == [.slide(fingers: 2, .down)])
}

@Test func indexStillSettlingWhenFingersLandClosesTab() {
    // Index lands 120 ms early and drifts 3 mm while settling.
    var s = Script()
    for i in 0..<12 { s.hold([TouchPoint(id: 1, x: 40 + Double(i) * 0.25, y: 50)], for: 0.01) }
    let settled = TouchPoint(id: 1, x: 43, y: 50)
    s.slide([middle, ring], dx: 0, dy: -1.5, frames: 10, still: [settled])
    s.hold([settled], for: 0.1)
    #expect(s.run(trackpad()) == [.slide(fingers: 2, .down)])
}

@Test func threeFingerSwipeDownIsNotCloseTab() {
    var s = Script()
    s.slide([index, middle, ring], dx: 0, dy: -1.5, frames: 15, still: [])
    s.hold([], for: 0.1)
    #expect(s.run(trackpad()).isEmpty)
}

@Test func plainTwoFingerScrollIsNotCloseTab() {
    var s = Script()
    s.slide([middle, ring], dx: 0, dy: -1.5, frames: 15, still: [])
    s.hold([], for: 0.1)
    #expect(s.run(trackpad()).isEmpty)
}

@Test func mostlySidewaysSlideIsRejected() {
    var s = Script()
    s.hold([index], for: 0.3)
    s.slide([middle, ring], dx: 1.5, dy: -1, frames: 15, still: [index]) // ~56° off vertical
    s.hold([index], for: 0.1)
    #expect(s.run(trackpad()).isEmpty)
}

@Test func scrollingWithThumbRestingLowIsIgnored() {
    // Thumb resting near the bottom edge while two fingers scroll.
    let thumb = TouchPoint(id: 1, x: 40, y: 5)
    var s = Script()
    s.hold([thumb], for: 0.3)
    s.slide([middle, ring], dx: 0, dy: -1, frames: 15, still: [thumb])
    s.hold([thumb], for: 0.1)
    #expect(s.run(trackpad()).isEmpty)
}

@Test func slideFingersLeftOfRestingFingerAreIgnoredOnTrackpad() {
    let rest = TouchPoint(id: 1, x: 80, y: 50)
    var s = Script()
    s.hold([rest], for: 0.3)
    s.slide([middle, ring], dx: 0, dy: -1, frames: 15, still: [rest])
    s.hold([rest], for: 0.1)
    #expect(s.run(trackpad()).isEmpty)
}

@Test func slowSlideIsTreatedAsScroll() {
    var s = Script()
    s.hold([index], for: 0.3)
    s.slide([middle, ring], dx: 0, dy: -0.1, frames: 120, still: [index]) // 12 mm over 1.2 s
    s.hold([index], for: 0.1)
    #expect(s.run(trackpad()).isEmpty)
}

// MARK: Magic Mouse — swipe index + middle down together

private let mouseMiddle = TouchPoint(id: 1, x: 30, y: 60)
private let mouseIndex = TouchPoint(id: 2, x: 20, y: 60)
private func mouse() -> GestureEngine { GestureEngine(profile: Profiles.magicMouse()) }

@Test func mouseTwoFingerSwipeDownClosesTab() {
    var s = Script()
    let end = s.slide([mouseIndex, mouseMiddle], dx: 0, dy: -1, frames: 12, still: [])
    s.hold(end, for: 0.2) // keep holding: must fire only once
    s.hold([], for: 0.1)
    #expect(s.run(mouse()) == [.swipe(fingers: 2, .down)])
}

@Test func mouseTwoFingerSwipeUpIsNotCloseTab() {
    var s = Script()
    s.slide([mouseIndex, mouseMiddle], dx: 0, dy: 1, frames: 12, still: [])
    s.hold([], for: 0.1)
    #expect(s.run(mouse()).isEmpty)
}

@Test func mouseOneFingerScrollIsNotCloseTab() {
    var s = Script()
    s.slide([mouseIndex], dx: 0, dy: -1, frames: 12, still: [])
    s.hold([], for: 0.1)
    #expect(s.run(mouse()).isEmpty)
}

@Test func mouseSlowTwoFingerScrollIsIgnored() {
    var s = Script()
    s.slide([mouseIndex, mouseMiddle], dx: 0, dy: -0.1, frames: 100, still: []) // 10 mm over 1 s
    s.hold([], for: 0.1)
    #expect(s.run(mouse()).isEmpty)
}

@Test func mouseSwipeWithStaggeredLandingIsIgnored() {
    var s = Script()
    s.hold([mouseMiddle], for: 0.3) // middle rests first
    s.slide([mouseIndex, mouseMiddle], dx: 0, dy: -1, frames: 12, still: [])
    s.hold([], for: 0.1)
    #expect(s.run(mouse()).isEmpty)
}

@Test func mouseTapStillWorksAlongsideSwipe() {
    var s = Script()
    s.hold([mouseMiddle], for: 0.3)
    s.hold([mouseMiddle, mouseIndex], for: 0.06)
    s.hold([mouseMiddle], for: 0.1)
    #expect(s.run(mouse()) == [.tapLeftOfRest])
}
