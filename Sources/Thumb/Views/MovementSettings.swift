import SwiftUI

/// The Movement tab: pointer speed and scrolling for the selected mouse.
struct MovementSettings: View {
    let store: Store, mouse: Mouse?

    var body: some View {
        let now = store.movement(mouse?.id), system = Pointer.system, step = store.pointerStep(mouse?.id)
        let speed = now.pointerSpeed ?? system.speed, fastest = Pointer.range.upperBound
        let scrollSpeed = now.scrollSpeed.formatted(.number.precision(.fractionLength(0...2)))

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Pointer").fontWeight(.semibold)
                Spacer()
                if step != 1 { Text("\(step.formatted())× from a button").font(.caption).foregroundStyle(.secondary) }
            }
            // Squared, so most of the slider covers everyday speeds. Rounded, so dragging saves less often.
            slider("Speed", "\((speed * 10).rounded() / 10)", position: (max(speed, 0) / fastest).squareRoot()) { position in
                change { $0.pointerSpeed = (position * position * fastest * 10).rounded() / 10 }
            }
            SettingSwitch("Acceleration", isOn: bind(now.pointerAcceleration ?? system.accelerates) { $0.pointerAcceleration = $1 })
                .help("On: moving faster also moves the pointer further. Off: it always follows your hand exactly.")

            Text("Scrolling").fontWeight(.semibold).padding(.top, 10)
            // Doubles from a quarter to four times the normal speed.
            slider("Speed", "\(scrollSpeed)×", position: (log2(now.scrollSpeed) + 2) / 4) { position in
                change { $0.scrollSpeed = (pow(2, position * 4 - 2) * 20).rounded() / 20 }
            }
            SettingSwitch("Acceleration", isOn: bind(now.scrollAcceleration) { $0.scrollAcceleration = $1 })
                .help("On: spinning the wheel faster scrolls further. Off: every step scrolls the same distance.")
            SettingSwitch("Reverse direction", isOn: bind(now.reverseScroll) { $0.reverseScroll = $1 })
                .help("Only for this mouse. Your trackpad keeps its own direction.")
            SettingSwitch("Hold ⌘ to zoom", isOn: bind(now.zoomWithCommand) { $0.zoomWithCommand = $1 })
                .help("Hold Command and turn the wheel to zoom in or out.")

            Text("Clicks").fontWeight(.semibold).padding(.top, 10)
            SettingSwitch("Fix double clicks", isOn: bind(now.fixDoubleClicks) { $0.fixDoubleClicks = $1 })
                .help("For a worn mouse that clicks twice when you click once. Your own double clicks still work.")

            Button("Reset to Mac settings") { if let mouse { store.resetMovement(on: mouse.id) } }
                .controlSize(.small)
                .disabled(!now.changesPointer && !now.changesWheel && !now.fixDoubleClicks && step == 1)
                .padding(.top, 4)
        }
        .padding(.horizontal, 10)
        .disabled(mouse == nil)
    }

    private func change(_ edit: (inout MouseSettings) -> Void) {
        guard let mouse else { return }
        var wanted = store.movement(mouse.id)
        edit(&wanted)
        if wanted != store.movement(mouse.id) { store.setMovement(on: mouse.id, edit) }
    }

    private func bind(_ value: Bool, _ set: @escaping (inout MouseSettings, Bool) -> Void) -> Binding<Bool> {
        Binding(get: { value }, set: { on in change { set(&$0, on) } })
    }

    private func slider(_ title: String, _ value: String, position: Double, set: @escaping (Double) -> Void) -> some View {
        HStack(spacing: 10) {
            Text(title)
            Slider(value: Binding(get: { min(max(position, 0), 1) }, set: set)).controlSize(.small).tint(.signal)
                .accessibilityLabel(title).accessibilityValue(value)
            Text(value).monospacedDigit().foregroundStyle(.secondary).frame(width: 38, alignment: .trailing)
        }
    }
}
