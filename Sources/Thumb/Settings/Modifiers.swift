import AppKit

typealias Modifiers = NSEvent.ModifierFlags

extension Modifiers {
    static let each: [(flag: Modifiers, name: String, symbol: String)] = [
        (.control, "control", "⌃"), (.option, "option", "⌥"), (.shift, "shift", "⇧"), (.command, "command", "⌘"),
    ]

    var symbols: String { Self.each.filter { contains($0.flag) }.map(\.symbol).joined() }
    /// Drops Caps Lock, fn and the left/right bits, which should not affect a click.
    var clickable: Modifiers { intersection([.control, .option, .shift, .command]) }
}
