import SwiftUI

/// Reads as a sentence: "When I [just click]" or "When I [hold ⌘ Command]".
struct HeldKeys: View {
    let store: Store, mouseID: String

    var body: some View {
        HStack(spacing: 8) {
            Text("When I").font(.callout).foregroundStyle(.secondary)
            Menu {
                Toggle("just click", isOn: Binding(get: { store.holding.isEmpty }, set: { _ in store.holding = [] }))
                Section("Hold a key for a second action") {
                    ForEach(Modifiers.each, id: \.name) { key in
                        let used = store.uses(key.flag, on: mouseID, app: store.scope)
                        Toggle("hold \(key.symbol) \(key.name.capitalized)" + (used ? " (in use)" : ""), isOn: Binding(
                            get: { store.holding.contains(key.flag) },
                            set: { _ in store.holding.formSymmetricDifference(key.flag) }))
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(title).font(.callout.weight(.medium)).lineLimit(1)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .background(Tile(lit: !store.holding.isEmpty))
                .contentShape(.rect)
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .help("Each button can do one thing on its own and something else while you hold a key like Command.")
            .accessibilityLabel("When I \(title)")
        }
    }

    private var title: String {
        let keys = Modifiers.each.filter { store.holding.contains($0.flag) }
        return switch keys.count {
        case 0: "just click"
        case 1: "hold \(keys[0].symbol) \(keys[0].name.capitalized)"
        default: "hold \(store.holding.symbols)"
        }
    }
}
