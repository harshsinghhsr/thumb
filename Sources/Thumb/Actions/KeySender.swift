import AppKit

/// Sends key presses, media keys and window commands to macOS.
enum KeySender {
    static func key(_ code: UInt16, _ flags: CGEventFlags) {
        let source = CGEventSource(stateID: .hidSystemState)
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: down)
            event?.flags = flags
            event?.post(tap: .cghidEventTap)
        }
    }

    static func media(_ key: Int) {
        for down in [true, false] {
            NSEvent.otherEvent(
                with: .systemDefined, location: .zero,
                modifierFlags: .init(rawValue: down ? 0xA00 : 0xB00),
                timestamp: 0, windowNumber: 0, context: nil, subtype: 8,
                data1: (key << 16) | ((down ? 0xA : 0xB) << 8), data2: -1
            )?.cgEvent?.post(tap: .cghidEventTap)
        }
    }

    /// Private but long-stable Dock call. Works even if the user turned off the F-key shortcuts.
    static func dock(_ name: String) {
        typealias Fn = @convention(c) (CFString, Int32) -> Int32
        guard let symbol = privateSymbol("CoreDockSendNotification") else { return NSSound.beep() }
        _ = unsafeBitCast(symbol, to: Fn.self)(name as CFString, 0)
    }

    /// Same preference the Control Centre switch writes. The window manager watches it live.
    static func toggleStageManager() {
        let app = "com.apple.WindowManager" as CFString, key = "GloballyEnabled" as CFString
        CFPreferencesAppSynchronize(app)
        let on = CFPreferencesGetAppBooleanValue(key, app, nil)
        CFPreferencesSetAppValue(key, !on as CFBoolean, app)
        CFPreferencesAppSynchronize(app)
    }
}
