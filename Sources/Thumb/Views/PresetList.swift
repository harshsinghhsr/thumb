import SwiftUI

/// The Presets tab. The selected app's own presets come first.
struct PresetList: View {
    let store: Store, mouse: Mouse?

    var body: some View {
        let own = AppPack.pack(for: store.scope)?.presets ?? []
        let usable = mouse.map(store.hasSideButtons) ?? false

        ScrollView {
            VStack(spacing: 2) {
                ForEach(own, content: row)
                if !own.isEmpty { Divider().padding(.horizontal, 10).padding(.vertical, 6) }
                ForEach(Preset.all.filter { general in !own.contains { $0.title == general.title } }, content: row)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .disabled(!usable)
        .opacity(usable ? 1 : 0.4)
    }

    private func row(_ preset: Preset) -> some View {
        let active = mouse.map { store.isActive(preset, holding: store.holding, on: $0.id, app: store.scope) } ?? false
        return PresetRow(preset: preset, active: active) {
            if let mouse { store.apply(preset, holding: store.holding, to: mouse.id, app: store.scope) }
        }
    }
}

private struct PresetRow: View {
    let preset: Preset, active: Bool
    let apply: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: apply) {
            HStack(spacing: 10) {
                // Front over back, the way the two buttons sit under your thumb.
                Group {
                    Image(systemName: Command.byID[preset.front]!.symbol)
                    Image(systemName: Command.byID[preset.back]!.symbol)
                }
                .font(.system(size: 13))
                .frame(width: 20)
                Text(preset.title).padding(.leading, 2)
                Spacer(minLength: 0)
                if active { Image(systemName: "checkmark").font(.callout.weight(.semibold)).foregroundStyle(Color.signal) }
            }
            .padding(.horizontal, 10)
            .frame(height: 38)
            .background(.primary.opacity(active ? 0.08 : hovering ? 0.04 : 0), in: .rect(cornerRadius: 10, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityAddTraits(active ? .isSelected : [])
        .help("Front: \(Command.byID[preset.front]!.title). Back: \(Command.byID[preset.back]!.title).")
    }
}
