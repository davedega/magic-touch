import CMultitouch
import Foundation
import GestureKit

public struct MultitouchDevice: Sendable, Equatable {
    public var handle: UInt
    public var deviceID: UInt64
    public var isBuiltIn: Bool
    public var widthMM: Double
    public var heightMM: Double

    /// Built-in trackpad, otherwise assume Magic Mouse when the surface is small.
    public var kind: Kind {
        if isBuiltIn { return .builtInTrackpad }
        if widthMM > 0 && widthMM < 80 { return .magicMouse }
        return .externalTrackpad
    }

    public enum Kind: String, Sendable { case builtInTrackpad, magicMouse, externalTrackpad }
}

public enum MultitouchError: Error, CustomStringConvertible {
    case frameworkUnavailable
    public var description: String { "MultitouchSupport.framework could not be loaded." }
}

/// Streams finger contacts from every trackpad / Magic Mouse, converted to millimetres.
/// Frames are delivered on the main queue.
public final class MultitouchListener {
    public typealias FrameHandler = (MultitouchDevice, TouchFrame) -> Void

    public private(set) var devices: [MultitouchDevice] = []
    private var devicesByHandle: [UInt: MultitouchDevice] = [:]
    private let onFrame: FrameHandler

    public init(onFrame: @escaping FrameHandler) {
        self.onFrame = onFrame
    }

    /// Starts (or restarts, picking up newly connected devices) all multitouch devices.
    /// The listener must stay alive while running; call `stop()` before releasing it.
    public func start() throws {
        var infos = [MTDeviceInfo](repeating: MTDeviceInfo(), count: 16)
        let context = Unmanaged.passUnretained(self).toOpaque()
        let count = mt_start({ ctx, device, touches, count, timestamp in
            guard let ctx else { return }
            let listener = Unmanaged<MultitouchListener>.fromOpaque(ctx).takeUnretainedValue()
            listener.handle(device: UInt(device), touches: touches, count: Int(count), timestamp: timestamp)
        }, context, &infos, Int32(infos.count))

        guard count >= 0 else { throw MultitouchError.frameworkUnavailable }

        devices = infos.prefix(Int(min(count, Int32(infos.count)))).map {
            MultitouchDevice(
                handle: UInt($0.device), deviceID: $0.deviceID, isBuiltIn: $0.builtIn != 0,
                widthMM: Double($0.widthMM), heightMM: Double($0.heightMM)
            )
        }
        devicesByHandle = Dictionary(devices.map { ($0.handle, $0) }, uniquingKeysWith: { a, _ in a })
    }

    public func stop() {
        mt_stop()
        devices = []
        devicesByHandle = [:]
    }

    /// Called on the framework's private thread: copy the data, then hop to main.
    private func handle(device: UInt, touches: UnsafePointer<MTTouch>?, count: Int, timestamp: Double) {
        let raw: [MTTouch] = touches.map { Array(UnsafeBufferPointer(start: $0, count: count)) } ?? []
        DispatchQueue.main.async { [self] in
            guard let dev = devicesByHandle[device] else { return }
            // Unknown sizes fall back to typical dimensions.
            let w = dev.widthMM > 0 ? dev.widthMM : (dev.isBuiltIn ? 160 : 100)
            let h = dev.heightMM > 0 ? dev.heightMM : (dev.isBuiltIn ? 100 : 60)
            let points = raw
                .filter { $0.state == 3 || $0.state == 4 } // making / in contact
                .map { TouchPoint(id: $0.identifier,
                                  x: Double($0.normalized.position.x) * w,
                                  y: Double($0.normalized.position.y) * h) }
            onFrame(dev, TouchFrame(timestamp: timestamp, touches: points))
        }
    }
}
