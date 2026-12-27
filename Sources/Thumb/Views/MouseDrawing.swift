import SwiftUI

/// A generic mouse seen from above. Only draws the buttons it is given.
struct MouseDrawing: View {
    let buttons: Set<Int>
    let lit: Set<Int>
    var wheel = true

    /// Where each callout line lands, in the drawing's own 220 x 350 space.
    static let anchors: [Int: CGPoint] = [
        MouseButton.wheel: .init(x: 110, y: 76),
        MouseButton.front: .init(x: 15, y: 144),
        MouseButton.back: .init(x: 14, y: 208),
    ]

    private static let body = Path { p in
        p.move(to: .init(x: 110, y: 0))
        p.addCurve(to: .init(x: 200, y: 78), control1: .init(x: 168, y: 0), control2: .init(x: 194, y: 26))
        p.addCurve(to: .init(x: 202, y: 178), control1: .init(x: 204, y: 112), control2: .init(x: 199, y: 146))
        p.addCurve(to: .init(x: 110, y: 350), control1: .init(x: 214, y: 288), control2: .init(x: 178, y: 350))
        p.addCurve(to: .init(x: 18, y: 178), control1: .init(x: 42, y: 350), control2: .init(x: 6, y: 288))
        p.addCurve(to: .init(x: 20, y: 78), control1: .init(x: 21, y: 146), control2: .init(x: 16, y: 112))
        p.addCurve(to: .init(x: 110, y: 0), control1: .init(x: 26, y: 26), control2: .init(x: 52, y: 0))
        p.closeSubpath()
    }

    private static let front = Path { p in
        p.move(to: .init(x: 17, y: 122))
        p.addQuadCurve(to: .init(x: 17, y: 168), control: .init(x: 17.5, y: 146))
    }

    private static let back = Path { p in
        p.move(to: .init(x: 16, y: 187))
        p.addQuadCurve(to: .init(x: 14, y: 232), control: .init(x: 12, y: 210))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Self.body.fill(Color(white: 0.27))
                .shadow(color: .black.opacity(0.28), radius: 22, y: 16)
            Self.body.fill(LinearGradient(
                colors: [.white.opacity(0.13), .clear, .black.opacity(0.16)], startPoint: .top, endPoint: .bottom))
            Self.body.stroke(.white.opacity(0.16), lineWidth: 1)

            // Seam between left and right click, running into the centre strip.
            Path { p in p.move(to: .init(x: 110, y: 1)); p.addLine(to: .init(x: 110, y: 40)) }
                .stroke(.black.opacity(0.55), lineWidth: 1.5)
            if wheel || buttons.contains(MouseButton.wheel) {
                Capsule().fill(Color(white: 0.13)).frame(width: 34, height: 118).offset(x: 93, y: 32)
                Capsule().fill(fill(MouseButton.wheel)).frame(width: 15, height: 46).offset(x: 102.5, y: 53)
            }

            if buttons.contains(MouseButton.front) { side(Self.front, MouseButton.front) }
            if buttons.contains(MouseButton.back) { side(Self.back, MouseButton.back) }
        }
        .frame(width: 220, height: 350, alignment: .topLeading)
        .animation(.easeOut(duration: 0.12), value: lit)
    }

    private func side(_ path: Path, _ button: Int) -> some View {
        ZStack {
            path.stroke(Color(white: 0.10), style: .init(lineWidth: 16, lineCap: .round))
            path.stroke(fill(button), style: .init(lineWidth: 12, lineCap: .round))
        }
    }

    private func fill(_ button: Int) -> Color { lit.contains(button) ? .signal : Color(white: 0.42) }
}
