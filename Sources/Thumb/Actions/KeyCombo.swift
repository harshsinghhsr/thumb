import AppKit

/// A recorded keyboard shortcut.
struct KeyCombo: Hashable {
    var code: UInt16
    var flags: UInt64
    var label: String
}

extension KeyCombo {
    /// nil for a bare Esc, which cancels recording.
    init?(_ event: NSEvent) {
        let flags = event.modifierFlags.clickable
        if event.keyCode == 53, flags.isEmpty { return nil }
        let special: [UInt16: String] = [
            36: "Return", 48: "Tab", 49: "Space", 51: "Delete", 53: "Esc", 117: "Forward Delete",
            115: "Home", 119: "End", 116: "Page Up", 121: "Page Down", 123: "←", 124: "→", 125: "↓", 126: "↑",
            122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8",
            101: "F9", 109: "F10", 103: "F11", 111: "F12",
        ]
        let key = special[event.keyCode] ?? event.charactersIgnoringModifiers?.uppercased() ?? "Key \(event.keyCode)"
        // Keep fn and numeric-pad bits: macOS needs them to recognise arrow and F-key shortcuts.
        let kept = event.modifierFlags.intersection([.control, .option, .shift, .command, .function, .numericPad])
        self.init(code: event.keyCode, flags: UInt64(kept.rawValue), label: flags.symbols + key)
    }
}
