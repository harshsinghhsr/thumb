import SwiftUI

/// The app's icon: a mouse with its front side button pressed. Drawn on a 16 x 16 grid with a
/// 10-unit tall mark in the middle, half-unit gaps, and three colours: ink, paper and one orange part.
enum Logo {
    static let ink = Color(white: 0.14), paper = Color(white: 0.95)

    /// Apple's icon shape: an 824 tile centred on a 1024 canvas.
    @MainActor static func image(_ size: CGFloat) -> CGImage? {
        let side = size * 824 / 1024, shape = RoundedRectangle(cornerRadius: side * 185 / 824, style: .continuous)
        return ImageRenderer(content: shape.fill(paper)
            .overlay { MouseMark(u: side / 16, ink: ink, hole: paper, accent: .signal) }
            .clipShape(shape)
            .frame(width: side, height: side)
            .frame(width: size, height: size)).cgImage
    }

    @MainActor static func writeIcon(to path: String) {
        guard let image = image(1024),
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]),
              (try? png.write(to: URL(fileURLWithPath: path))) != nil
        else { exit(1) }
    }

    /// The same mark for the menu bar, in whatever colour macOS picks.
    @MainActor static let menuBar: NSImage = {
        let renderer = ImageRenderer(content: MouseMark(u: 1.75, ink: .black, hole: nil, accent: .black)
            .frame(width: 18, height: 18))
        renderer.scale = 2
        let image = renderer.nsImage ?? NSImage(systemSymbolName: "computermouse", accessibilityDescription: nil)!
        image.isTemplate = true
        return image
    }()
}

private extension View {
    /// Places a view by its frame in grid units.
    func at(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ u: CGFloat) -> some View {
        frame(width: width * u, height: height * u).position(x: (x + width / 2) * u, y: (y + height / 2) * u)
    }
}

/// A mouse from above with its two side buttons, the front one pressed.
private struct MouseMark: View {
    let u: CGFloat, ink: Color, hole: Color?, accent: Color

    var body: some View {
        ZStack {
            Capsule().fill(ink).at(6.5, 3, 5.5, 10, u)
            Capsule().fill(hole ?? .black).at(8.75, 4.5, 1, 2.5, u).blendMode(hole == nil ? .destinationOut : .normal)
            Capsule().fill(accent).at(4, 4.75, 2, 3, u)
            Capsule().fill(ink).at(4, 8.25, 2, 3, u)
        }
        .compositingGroup()
        .frame(width: 16 * u, height: 16 * u)
    }
}
