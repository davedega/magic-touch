import ApplicationServices
import Carbon

/// A key combination posted as a synthetic keystroke.
public struct KeyboardShortcut: Sendable {
    public enum Key: Sendable {
        /// A character key, resolved through the current keyboard layout so ⌘W hits
        /// the key labelled W on AZERTY, QWERTZ, etc.
        case character(Character)
        /// A layout-independent key (Tab, arrows...).
        case code(CGKeyCode)
    }

    public var key: Key
    public var modifiers: CGEventFlags

    public init(_ key: Key, _ modifiers: CGEventFlags) {
        self.key = key
        self.modifiers = modifiers
    }

    public static let tab = Key.code(48) // kVK_Tab

    /// Must be called on the main thread (keyboard layout APIs).
    public func post() {
        guard let code = resolvedKeyCode() else { return }
        let source = CGEventSource(stateID: .hidSystemState)
        for keyDown in [true, false] {
            guard let event = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: keyDown) else { continue }
            event.flags = modifiers
            event.post(tap: .cghidEventTap)
        }
    }

    private func resolvedKeyCode() -> CGKeyCode? {
        switch key {
        case .code(let code): code
        case .character(let c): KeyLayout.keyCode(for: c) ?? KeyLayout.ansiFallback[c]
        }
    }
}

enum KeyLayout {
    /// US-layout key codes, used if the current layout cannot be read.
    static let ansiFallback: [Character: CGKeyCode] = [
        "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9,
        "b": 11, "q": 12, "w": 13, "e": 14, "r": 15, "y": 16, "t": 17, "o": 31, "u": 32,
        "i": 34, "p": 35, "l": 37, "j": 38, "k": 40, "n": 45, "m": 46,
    ]

    /// Finds the key that types `character` (unmodified) in the current keyboard layout.
    static func keyCode(for character: Character) -> CGKeyCode? {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let layoutPtr = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
        else { return nil }
        let layoutData = Unmanaged<CFData>.fromOpaque(layoutPtr).takeUnretainedValue() as Data
        let target = String(character).lowercased()

        return layoutData.withUnsafeBytes { raw -> CGKeyCode? in
            guard let base = raw.baseAddress else { return nil }
            let layout = base.assumingMemoryBound(to: UCKeyboardLayout.self)
            for code in 0..<128 {
                var deadKeys: UInt32 = 0
                var length = 0
                var chars = [UniChar](repeating: 0, count: 4)
                let status = UCKeyTranslate(layout, UInt16(code), UInt16(kUCKeyActionDisplay), 0,
                                            UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysBit),
                                            &deadKeys, chars.count, &length, &chars)
                if status == noErr, length == 1,
                   String(utf16CodeUnits: chars, count: 1).lowercased() == target {
                    return CGKeyCode(code)
                }
            }
            return nil
        }
    }
}
