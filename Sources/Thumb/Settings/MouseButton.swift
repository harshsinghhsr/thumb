/// CGEvent numbers buttons from 0: left, right, wheel, back, front. Left and right are never touched.
enum MouseButton {
    static let wheel = 2, back = 3, front = 4
    static let all = 2...31
    private static let names = [wheel: "wheel", back: "back", front: "front"]

    static func title(_ number: Int) -> String {
        switch number {
        case wheel: "Wheel click"
        case back: "Back side button"
        case front: "Front side button"
        default: "Button \(number + 1)"
        }
    }

    /// "front", or "shift+command+front" with keys held.
    static func key(_ number: Int, holding: Modifiers = []) -> String {
        (Modifiers.each.filter { holding.contains($0.flag) }.map(\.name) + [names[number] ?? "button\(number + 1)"])
            .joined(separator: "+")
    }

    /// Accepts the held keys in any order, so "command+shift+front" typed by hand still matches.
    static func standardKey(_ key: String) -> String? {
        var parts = key.split(separator: "+", omittingEmptySubsequences: false).map(String.init)
        let button = parts.removeLast()
        guard let number = all.first(where: { Self.key($0) == button }) else { return nil }
        var holding: Modifiers = []
        for part in parts {
            guard let flag = Modifiers.each.first(where: { $0.name == part })?.flag else { return nil }
            holding.insert(flag)
        }
        return Self.key(number, holding: holding)
    }
}
