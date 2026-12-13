// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MagicTouch",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "MagicTouch", targets: ["MagicTouchApp"]),
        .executable(name: "mtprobe", targets: ["mtprobe"]),
    ],
    targets: [
        // Thin C shim over Apple's private MultitouchSupport.framework (loaded with dlopen).
        .target(name: "CMultitouch"),
        // Pure gesture logic: no AppKit, fully unit-testable.
        .target(name: "GestureKit"),
        // System glue: touch listener, frontmost-browser check, keystroke sender.
        .target(name: "MagicTouchCore", dependencies: ["CMultitouch", "GestureKit"]),
        // Menu-bar app (bundled into "Magic Touch.app" by scripts/build-app.sh).
        .executableTarget(name: "MagicTouchApp", dependencies: ["MagicTouchCore", "GestureKit"]),
        .executableTarget(name: "mtprobe", dependencies: ["MagicTouchCore", "GestureKit"]),
        .testTarget(name: "GestureKitTests", dependencies: ["GestureKit"]),
        .testTarget(name: "MagicTouchCoreTests", dependencies: ["MagicTouchCore", "GestureKit"]),
    ],
    swiftLanguageModes: [.v5]
)
