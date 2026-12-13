import AppKit
import GestureKit
import MagicTouchCore

let usage = """
usage: mtprobe [touches|gestures|live] [--debug]
  touches   print finger positions (mm) per device          (phase 1)
  gestures  print detected gestures, no keystrokes
  live      run actions when a browser is focused
  --debug   explain why touches were / weren't gestures
"""

enum Mode: String { case touches, gestures, live }

let args = CommandLine.arguments.dropFirst()
let debug = args.contains("--debug")
guard let mode = Mode(rawValue: args.first(where: { !$0.hasPrefix("--") }) ?? "touches") else {
    print(usage)
    exit(64)
}

setvbuf(stdout, nil, _IOLBF, 0)

if mode == .live && !Accessibility.isTrusted(prompt: true) {
    print("""
    ⚠️  Accessibility permission is needed to send tab-switch keystrokes.
        System Settings → Privacy & Security → Accessibility → enable your terminal app,
        then run this again.
    """)
    exit(1)
}

var engines: [UInt: GestureEngine] = [:]
let performer = SystemActionPerformer()
var lastPrinted: [UInt: (count: Int, time: Double)] = [:]

let listener = MultitouchListener { device, frame in
    switch mode {
    case .touches:
        // Print on finger-count change, otherwise at most 10×/s.
        let prev = lastPrinted[device.handle]
        guard prev == nil || prev!.count != frame.touches.count || frame.timestamp - prev!.time >= 0.1 else { return }
        lastPrinted[device.handle] = (frame.touches.count, frame.timestamp)
        let fingers = frame.touches
            .map { String(format: "#%d(%.1f, %.1f)", $0.id, $0.x, $0.y) }
            .joined(separator: "  ")
        print(String(format: "[%@] %.3f  %d finger(s)  %@", device.kind.rawValue, frame.timestamp, frame.touches.count, fingers))

    case .gestures, .live:
        let engine = engines[device.handle] ?? {
            let e = GestureEngine(profile: GestureCatalog.profile(for: device.family))
            if debug { e.debugLog = { print("  · [\(device.kind.rawValue)] \($0)") } }
            engines[device.handle] = e
            return e
        }()
        guard let gesture = engine.process(frame) else { return }
        guard let action = GestureCatalog.action(for: gesture, on: device.family) else {
            print("\(gesture) [\(device.kind.rawValue)] has no action bound")
            return
        }

        let app = BrowserFocus.frontmostBundleID
        let allowed = action.scope.allows(frontmostBundleID: app, browsers: BrowserFocus.defaultBundleIDs)
        let label = "\(action.title)  (\(gesture), \(device.kind.rawValue))"

        if mode == .live && allowed {
            performer.perform(action)
            print("✓ \(label) → \(app ?? "?")")
        } else {
            print("• \(label)\(allowed ? "" : " — \(app ?? "?") is out of scope, ignored")")
        }
    }
}

do {
    try listener.start()
} catch {
    print("error: \(error)")
    exit(1)
}

if listener.devices.isEmpty {
    print("No multitouch devices found. Is the Magic Mouse connected?")
}
for d in listener.devices {
    print(String(format: "device %llu  %@  %.0f×%.0f mm", d.deviceID, d.kind.rawValue, d.widthMM, d.heightMM))
}
print("mode: \(mode.rawValue) — Ctrl+C to quit\n")

signal(SIGINT) { _ in exit(0) }

// Show which app the tool thinks is in front, so a missed browser is obvious.
if mode == .live || debug {
    print("frontmost app: \(BrowserFocus.frontmostBundleID ?? "?")")
    NSWorkspace.shared.notificationCenter.addObserver(
        forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
    ) { _ in
        let id = BrowserFocus.frontmostBundleID ?? "?"
        print("frontmost app: \(id)\(BrowserFocus.isBrowserFrontmost() ? "  ✓ browser" : "")")
    }
}

// A full NSApplication (no Dock icon) keeps NSWorkspace.frontmostApplication up to date.
NSApplication.shared.setActivationPolicy(.prohibited)
NSApplication.shared.run()
