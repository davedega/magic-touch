import AppKit
import GestureKit
import MagicTouchCore

/// Pipeline: touch frames → per-device GestureEngine → GestureCatalog binding →
/// scope check (frontmost app) → ActionPerformer.
@MainActor
final class Engine: ObservableObject {
    @Published private(set) var devices: [MultitouchDevice] = []
    @Published private(set) var hasAccessibility = Accessibility.isTrusted(prompt: false)
    @Published private(set) var startError: String?
    /// Briefly set after an action runs, for menu-bar feedback.
    @Published private(set) var flash: Action?

    let settings: AppSettings
    private let performer: ActionPerformer
    private var listener: MultitouchListener!
    private var watcher: DeviceWatcher!
    private var engines: [UInt: (engine: GestureEngine, tuning: GestureTuning)] = [:]
    private var permissionTimer: Timer?
    private var flashReset: DispatchWorkItem?

    init(settings: AppSettings, performer: ActionPerformer = SystemActionPerformer()) {
        self.settings = settings
        self.performer = performer
        listener = MultitouchListener { [weak self] device, frame in
            MainActor.assumeIsolated { self?.handle(device: device, frame: frame) }
        }
        watcher = DeviceWatcher { [weak self] in
            MainActor.assumeIsolated { self?.restart() }
        }
        restart()
        watcher.start()

        // Multitouch devices can stop streaming after sleep.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                MainActor.assumeIsolated { self?.restart() }
            }
        }

        // Accessibility can be granted while we run: poll until it is.
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshPermission() }
        }
    }

    func restart() {
        engines.removeAll()
        do {
            try listener.start()
            devices = listener.devices
            startError = nil
        } catch {
            devices = []
            startError = "\(error)"
        }
    }

    func requestAccessibility() {
        Accessibility.isTrusted(prompt: true)
        NSWorkspace.shared.open(Accessibility.settingsURL)
    }

    private func refreshPermission() {
        let granted = Accessibility.isTrusted(prompt: false)
        if granted != hasAccessibility { hasAccessibility = granted }
    }

    private func handle(device: MultitouchDevice, frame: TouchFrame) {
        let family = device.family
        guard settings.enabled, settings.isEnabled(family) else {
            engines[device.handle]?.engine.reset()
            return
        }

        let engine = engine(for: device)
        engine.enabledGestures = settings.enabledGestures(for: family)

        guard let gesture = engine.process(frame),
              let action = GestureCatalog.action(for: gesture, on: family),
              action.scope.allows(frontmostBundleID: BrowserFocus.frontmostBundleID, browsers: settings.enabledApps),
              hasAccessibility
        else { return } // out of scope: the touch stays a normal touch

        performer.perform(action)
        showFlash(action)
    }

    /// One engine per device, rebuilt when the user changes sensitivity.
    private func engine(for device: MultitouchDevice) -> GestureEngine {
        let tuning = settings.tuning
        if let cached = engines[device.handle], cached.tuning == tuning { return cached.engine }
        let engine = GestureEngine(profile: GestureCatalog.profile(for: device.family, tuning: tuning))
        engines[device.handle] = (engine, tuning)
        return engine
    }

    private func showFlash(_ action: Action) {
        flash = action
        flashReset?.cancel()
        let item = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.flash = nil }
        }
        flashReset = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: item)
    }
}
