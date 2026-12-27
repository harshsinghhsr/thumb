import AppKit

/// The connection to macOS that delivers clicks and scrolling before other apps see them.
extension Store {
    /// Listens only for what is needed: scrolling and dragging are left alone unless a setting uses them.
    func updateTap() {
        var wanted: CGEventMask = 1 << CGEventType.otherMouseDown.rawValue | 1 << CGEventType.otherMouseUp.rawValue
        if mice.contains(where: { movement($0.id).changesWheel }) { wanted |= 1 << CGEventType.scrollWheel.rawValue }
        if mice.contains(where: { usesSwipe($0.id) }) { wanted |= 1 << CGEventType.otherMouseDragged.rawValue }
        // A live tap that loses its permission can stall every click, so drop it straight away.
        guard trusted else { return stopTap() }
        if tap != nil, tapMask == wanted { return }
        stopTap()
        startTap(wanted)
    }

    private func usesSwipe(_ id: String) -> Bool {
        guard let mouse = config.mice[id] else { return false }
        return ([mouse.buttons] + mouse.apps.values).contains { $0.values.contains(.command("swipe")) }
    }

    private func startTap(_ mask: CGEventMask) {
        tapMask = mask
        tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
            callback: { _, type, event, info in
                let store = Unmanaged<Store>.fromOpaque(info!).takeUnretainedValue()
                return store.receive(type, event) ? nil : Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque())
        tapFailed = tap == nil
        if let tap {
            CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        }
    }

    /// Returns true when the event should not reach other apps.
    private func receive(_ type: CGEventType, _ event: CGEvent) -> Bool {
        let button = Int(event.getIntegerValueField(.mouseEventButtonNumber))
        switch type {
        case .otherMouseDown, .otherMouseUp:
            // The app in front, because that is where a sent shortcut lands.
            let app = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
            return handle(button, down: type == .otherMouseDown, from: Mouse.sender(of: event), app: app,
                          holding: Modifiers(rawValue: UInt(event.flags.rawValue)).clickable)
        case .otherMouseDragged:
            let x = event.getDoubleValueField(.mouseEventDeltaX), y = event.getDoubleValueField(.mouseEventDeltaY)
            // Apps never saw the press, so to them this is just movement.
            if drag(button, x: x, y: y) { event.type = .mouseMoved }
            return false
        case .scrollWheel:
            return scroll(event, from: Mouse.sender(of: event))
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return false
        default:
            return false
        }
    }

    private func stopTap() {
        guard let tap else { return }
        CFMachPortInvalidate(tap)
        self.tap = nil
        pressed = []
        swallowed = []
        swipe = nil
        repeater?.invalidate()
    }
}
