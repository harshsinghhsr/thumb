import SwiftUI

/// One button's setting. The whole tile is a native menu.
struct Callout: View {
    @Bindable var store: Store
    let button: Int, mouseID: String, lit: Bool

    var body: some View {
        if store.recording == button {
            Recorder { combo in
                if let combo { choose(.shortcut(combo)) }
                store.recording = nil
            }
        } else {
            let scope = store.scope, holding = store.holding
            let (current, source) = store.resolve(button, holding: holding, on: mouseID, app: scope)
            let inherited = source != .own
            // What clearing this choice would fall back to.
            let fromAllApps = holding.isEmpty || (scope != nil && store.choice(button, holding: holding, on: mouseID, app: nil) != nil)
            Menu {
                if scope != nil || !holding.isEmpty {
                    Toggle(fromAllApps ? "Same as all apps" : "Same as just clicking", isOn: Binding(
                        get: { inherited }, set: { _ in choose(nil) }))
                }
                item(.normal, inherited ? nil : current)
                Divider()
                if let scope, let pack = AppPack.pack(for: scope), !pack.commands.isEmpty {
                    Menu(AppInfo(scope).name) { ForEach(pack.commands) { item(.command($0.id), inherited ? nil : current) } }
                }
                ForEach(Command.groups, id: \.name) { group in
                    Menu(group.name) { ForEach(group.commands) { item(.command($0.id), inherited ? nil : current) } }
                }
                Divider()
                Button("Record a shortcut…") { store.recording = button }
                Button("Open an app…", action: chooseApp)
            } label: {
                HStack(spacing: 11) {
                    Image(systemName: current.symbol).font(.system(size: 16)).frame(width: 24)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(caption(source))
                            .font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.85)
                        Text(current.title).font(.system(size: 14, weight: .medium)).lineLimit(1)
                            .foregroundStyle(inherited ? .secondary : .primary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Tile(lit: lit))
                .contentShape(.rect)
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .accessibilityLabel("\(holding.symbols)\(MouseButton.title(button)): \(current.title)")
            .help(current == .command("swipe") ? Self.swipeHelp : current == .command("scroll") ? Self.scrollHelp : "")
        }
    }

    private func item(_ action: Action, _ current: Action?) -> some View {
        Toggle(isOn: Binding(get: { action == current }, set: { _ in choose(action) })) {
            Label(action.title, systemImage: action.symbol)
        }
    }

    private func chooseApp() {
        if let url = pickApp() { choose(.app(url.path)) }
    }

    /// nil clears the choice, so the button falls back to what it inherits.
    private func choose(_ action: Action?) {
        store.set(action, for: button, holding: store.holding, on: mouseID, app: store.scope)
    }

    private func caption(_ source: Store.Source) -> String {
        let title = MouseButton.title(button)
        let click = store.holding.isEmpty ? title : "\(store.holding.symbols) + \(title.lowercased())"
        return switch source {
        case .own: click
        case .allApps: "\(click) (all apps)"
        case .plainClick: "\(click) (not set)"
        }
    }

    private static let scrollHelp = "Hold the button and move the mouse to scroll. Just a click still does what it always did."

    private static let swipeHelp = """
        Hold the button and move the mouse. Left or right: switch space. \
        Up, or just a click: Mission Control. Down: app windows.
        """
}
