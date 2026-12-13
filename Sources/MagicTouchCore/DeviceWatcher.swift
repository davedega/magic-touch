import Foundation
import IOKit

/// Calls `onChange` (debounced, on the main queue) whenever a multitouch device
/// such as a Magic Mouse or trackpad is connected or disconnected.
public final class DeviceWatcher {
    private var port: IONotificationPortRef?
    private var iterators: [io_iterator_t] = []
    private var pending: DispatchWorkItem?
    private let debounce: TimeInterval
    private let onChange: () -> Void

    public init(debounce: TimeInterval = 1.5, onChange: @escaping () -> Void) {
        self.debounce = debounce
        self.onChange = onChange
    }

    deinit { stop() }

    public func start() {
        guard port == nil, let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        self.port = port
        CFRunLoopAddSource(CFRunLoopGetMain(),
                           IONotificationPortGetRunLoopSource(port).takeUnretainedValue(),
                           .defaultMode)

        let context = Unmanaged.passUnretained(self).toOpaque()
        for type in [kIOFirstMatchNotification, kIOTerminatedNotification] {
            var iterator: io_iterator_t = 0
            let result = IOServiceAddMatchingNotification(
                port, type, IOServiceMatching("AppleMultitouchDevice"),
                { ctx, iterator in
                    DeviceWatcher.drain(iterator)
                    guard let ctx else { return }
                    Unmanaged<DeviceWatcher>.fromOpaque(ctx).takeUnretainedValue().scheduleChange()
                },
                context, &iterator
            )
            guard result == KERN_SUCCESS else { continue }
            DeviceWatcher.drain(iterator) // arms the notification; existing devices are ignored
            iterators.append(iterator)
        }
    }

    public func stop() {
        pending?.cancel()
        iterators.forEach { IOObjectRelease($0) }
        iterators.removeAll()
        if let port { IONotificationPortDestroy(port) }
        port = nil
    }

    private func scheduleChange() {
        pending?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.onChange() }
        pending = item
        DispatchQueue.main.asyncAfter(deadline: .now() + debounce, execute: item)
    }

    private static func drain(_ iterator: io_iterator_t) {
        while case let service = IOIteratorNext(iterator), service != 0 {
            IOObjectRelease(service)
        }
    }
}
