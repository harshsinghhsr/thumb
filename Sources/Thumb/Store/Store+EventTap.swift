import AppKit

/// The connection to macOS that delivers clicks and scrolling before other apps see them.
extension Store {
    /// Listens only for what is needed: scrolling, dragging and the two main buttons are left alone unless a setting uses them.
    func updateTap() {
        var wanted: CGEventMask = 1 << CGEventType.otherMouseDown.rawValue | 1 << CGEventType.otherMouseUp.rawValue
        if mice.contains(where: { movement($0.id).changesWheel }) { wanted |= 1 << CGEventType.scrollWheel.rawValue }
        if mice.contains(where: { movement($0.id).fixDoubleClicks }) {
            for type in [CGEventType.leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp] { wanted |= 1 << type.rawValue }
        }
        if mice.contains(where: { usesDragging($0.id) }) { wanted |= 1 << CGEventType.otherMouseDragged.rawValue }
        // A live tap that loses its permission can stall every click, so drop it straight away.
        guard trusted else {
            if tap != nil { forgetPresses { _ in true } } // their releases will go unseen
            return stopTap()
        }
        if tap != nil, tapMask == wanted { return }
        stopTap()
        startTap(wanted)
    }

    private func usesDragging(_ id: String) -> Bool {
        guard let mouse = config.mice[id] else { return false }
        return ([mouse.buttons] + mouse.apps.values)
            .contains { $0.values.contains(.command("swipe")) || $0.values.contains(.command("scroll")) }
    }

    private func startTap(_ mask: CGEventMask) {
        tapMask = mask
        tap = createTap(self, mask)
        tapFailed = tap == nil
        if let tap {
            CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        }
    }

    static func eventTap(for store: Store, mask: CGEventMask) -> CFMachPort? {
        CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
            callback: { _, type, event, info in
                let store = Unmanaged<Store>.fromOpaque(info!).takeUnretainedValue()
                return store.receive(type, event) ? nil : Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(store).toOpaque())
    }

    /// Returns true when the event should not reach other apps.
    private func receive(_ type: CGEventType, _ event: CGEvent) -> Bool {
        if KeySender.sent(event) { return false }
        let button = Int(event.getIntegerValueField(.mouseEventButtonNumber))
        func bounces(down: Bool) -> Bool {
            isBounce(button, down: down, at: Double(event.timestamp) / 1e9, from: Mouse.sender(of: event)) // nanoseconds
        }
        switch type {
        case .leftMouseDown, .rightMouseDown: return bounces(down: true)
        case .leftMouseUp, .rightMouseUp: return bounces(down: false)
        case .otherMouseDown, .otherMouseUp:
            if bounces(down: type == .otherMouseDown) { return true }
            // The app in front, because that is where a sent shortcut lands.
            let app = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
            return handle(button, down: type == .otherMouseDown, from: Mouse.sender(of: event), app: app,
                          holding: Modifiers(rawValue: UInt(event.flags.rawValue)).clickable)
        case .otherMouseDragged:
            let x = event.getDoubleValueField(.mouseEventDeltaX), y = event.getDoubleValueField(.mouseEventDeltaY)
            if dragScroll(button, x: x, y: y, from: Mouse.sender(of: event)) { return true }
            // Apps never saw the press, so to them this is just movement.
            if drag(button, x: x, y: y, from: Mouse.sender(of: event)) { event.type = .mouseMoved }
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
    }
}
