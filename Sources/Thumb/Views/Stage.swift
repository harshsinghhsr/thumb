import SwiftUI

/// The left side of the window: the mouse, its buttons and what they do.
struct Stage: View {
    @Bindable var store: Store
    @State private var hovered: Int?

    private let mouseOrigin = CGPoint(x: 332, y: 160)
    private let calloutX: CGFloat = 28
    private let calloutSize = CGSize(width: 236, height: 52)

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let mouse = store.selected {
                content(mouse)
            } else {
                ContentUnavailableView(
                    "No mouse found", systemImage: "computermouse",
                    description: Text("Connect one by Bluetooth or USB and it will show up here."))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if !store.trusted || store.tapFailed {
                AccessBanner(store: store).offset(x: calloutX, y: 526)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder private func content(_ mouse: Mouse) -> some View {
        let buttons = store.visibleButtons(mouse)
        let pressed = store.pressed.filter { $0.mouse == mouse.id }.map(\.button)
        let lit = Set(pressed + [hovered].compactMap { $0 })

        header(mouse).offset(x: calloutX, y: 40)
        if !buttons.isEmpty {
            AppStrip(store: store, mouseID: mouse.id).frame(width: 544, alignment: .leading).offset(x: calloutX, y: 102)
            HeldKeys(store: store, mouseID: mouse.id).frame(width: calloutSize.width).offset(x: calloutX, y: 158)
        }

        MouseDrawing(buttons: Set(buttons), lit: lit, wheel: mouse.hasWheel)
            .offset(x: mouseOrigin.x, y: mouseOrigin.y)
            .accessibilityHidden(true)

        ForEach(buttons.filter { MouseDrawing.anchors[$0] != nil }, id: \.self) { button in
            let anchor = MouseDrawing.anchors[button]!
            let y = mouseOrigin.y + anchor.y
            Leader(from: calloutX + calloutSize.width, to: mouseOrigin.x + anchor.x, lit: lit.contains(button))
                .offset(y: y - 4)
            callout(button, mouse, lit).offset(x: calloutX, y: y - calloutSize.height / 2)
        }

        let extras = buttons.filter { MouseDrawing.anchors[$0] == nil }
        VStack(alignment: .leading, spacing: 8) {
            if !extras.isEmpty {
                ScrollView {
                    VStack(spacing: 8) { ForEach(extras, id: \.self) { callout($0, mouse, lit) } }
                }
                .frame(height: min(CGFloat(extras.count) * 60 - 8, store.trusted ? 142 : 112)) // half a row shows there is more
            } else if store.trusted {
                Text(buttons.isEmpty ? "This mouse only announces left and right buttons. If it has more, press one to add it here."
                     : "Press any other button on this mouse to add it here.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(width: calloutSize.width, alignment: .leading)
        .offset(x: calloutX, y: buttons.isEmpty ? 110 : 404)
    }

    private func header(_ mouse: Mouse) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            MouseName(store: store, mouse: mouse).id(mouse.id).frame(height: 30)
            Text(details(mouse)).foregroundStyle(.secondary)
        }
        .frame(width: 544, alignment: .leading)
    }

    private func details(_ mouse: Mouse) -> String {
        // Many makers announce 8 to 16 buttons on every model, so past 5 the number is only a ceiling.
        let buttons = mouse.buttons == 0 ? nil : mouse.buttons > 5 ? "up to \(mouse.buttons) buttons" : "\(mouse.buttons) buttons"
        let parts = [mouse.connection.isEmpty ? "Connected" : mouse.connection, buttons]
        return parts.compactMap { $0 }.joined(separator: ", ")
    }

    private func callout(_ button: Int, _ mouse: Mouse, _ lit: Set<Int>) -> some View {
        Callout(store: store, button: button, mouseID: mouse.id, lit: lit.contains(button))
            .frame(width: calloutSize.width, height: calloutSize.height)
            .onHover { inside in
                if inside { hovered = button } else if hovered == button { hovered = nil }
            }
    }
}

/// The line from a button's setting to the button on the mouse.
private struct Leader: View {
    let from: CGFloat, to: CGFloat, lit: Bool

    var body: some View {
        let color = lit ? Color.signal : Color(white: 0.6) // readable on both the stage and the mouse
        ZStack(alignment: .leading) {
            Rectangle().fill(color).frame(width: to - from, height: 1).offset(x: from)
            Circle().fill(lit ? .white : color).frame(width: 7, height: 7).offset(x: to - 3.5)
        }
        .frame(height: 8)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
