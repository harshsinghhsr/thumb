import SwiftUI

extension Color {
    static let signal = Color(red: 0.95, green: 0.36, blue: 0.13)
    static let stage = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(white: 0.10, alpha: 1) : NSColor(white: 0.925, alpha: 1)
    })
}

/// The rounded background behind every control. Lit while its button is pressed or hovered.
struct Tile: View {
    var lit = false

    var body: some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(Color(nsColor: .controlBackgroundColor))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(lit ? Color.signal : Color(nsColor: .separatorColor), lineWidth: lit ? 1.5 : 1)
            }
    }
}
