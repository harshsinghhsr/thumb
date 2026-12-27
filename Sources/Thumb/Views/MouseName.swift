import SwiftUI

/// The mouse's name, which becomes a text field while renaming.
struct MouseName: View {
    let store: Store, mouse: Mouse
    @State private var draft: String?
    @FocusState private var focused: Bool

    var body: some View {
        if draft != nil {
            TextField(mouse.name, text: Binding(get: { draft ?? "" }, set: { draft = $0 }))
                .textFieldStyle(.plain)
                .font(.system(size: 24, weight: .semibold))
                .focused($focused)
                .onAppear { focused = true }
                .onSubmit(save)
                .onExitCommand { draft = nil }
                .onChange(of: focused) { _, now in if !now { save() } }
                .accessibilityLabel("Mouse name")
        } else {
            HStack(spacing: 10) {
                if store.mice.count > 1 {
                    Menu {
                        ForEach(store.mice) { other in
                            Toggle(store.name(other), isOn: Binding(
                                get: { other == mouse }, set: { _ in store.selectedID = other.id }))
                        }
                    } label: {
                        HStack(spacing: 6) {
                            title
                            Image(systemName: "chevron.up.chevron.down").font(.callout).foregroundStyle(.secondary)
                        }
                        .contentShape(.rect)
                    }
                    .menuStyle(.button)
                    .buttonStyle(.plain)
                    .accessibilityLabel("Mouse: \(store.name(mouse))")
                } else {
                    title
                }
                Button { draft = store.name(mouse) } label: {
                    Image(systemName: "pencil").font(.callout).foregroundStyle(.secondary)
                        .frame(width: 24, height: 24).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .help("Rename this mouse")
                .accessibilityLabel("Rename this mouse")
            }
        }
    }

    private var title: some View { Text(store.name(mouse)).font(.system(size: 24, weight: .semibold)).lineLimit(1) }

    private func save() {
        if let draft { store.rename(mouse, to: draft) }
        draft = nil
    }
}
