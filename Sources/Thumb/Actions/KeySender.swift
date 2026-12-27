import AppKit

/// Sends key presses, media keys, window commands, clicks and scrolling to macOS.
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

    private static let mark: Int64 = 0x5468756D62 // "Thumb"

    /// Thumb's own clicks and scrolling pass through its event tap too, which has to leave them alone.
    static func sent(_ event: CGEvent) -> Bool { event.getIntegerValueField(.eventSourceUserData) == mark }

    static func click(_ button: Int) {
        guard let place = CGEvent(source: nil)?.location, let number = CGMouseButton(rawValue: UInt32(button)) else { return }
        for type in [CGEventType.otherMouseDown, .otherMouseUp] {
            let event = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: place, mouseButton: number)
            event?.setIntegerValueField(.eventSourceUserData, value: mark)
            event?.post(tap: .cgSessionEventTap)
        }
    }

    /// Scrolls by pixels and puts the pointer back, because macOS has already moved it.
    static func scroll(x: Int32, y: Int32, pointer: CGPoint) {
        CGWarpMouseCursorPosition(pointer)
        CGAssociateMouseAndMouseCursorPosition(1) // otherwise macOS ignores the mouse for a moment
        guard x != 0 || y != 0 else { return }
        let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: y, wheel2: x, wheel3: 0)
        event?.setIntegerValueField(.eventSourceUserData, value: mark)
        event?.post(tap: .cgSessionEventTap)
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
