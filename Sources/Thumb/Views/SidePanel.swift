import SwiftUI

/// The right side of the window: presets, movement, or Thumb's own settings.
struct SidePanel: View {
    let store: Store
    @State private var tab = Tab.presets

    enum Tab: String, CaseIterable { case presets = "Presets", movement = "Movement", general = "General" }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Picker("Settings", selection: $tab) {
                ForEach(Tab.allCases, id: \.self) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 8)
            .padding(.bottom, 12)

            Text(subtitle)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.top, 2)
                .padding(.bottom, 12)

            Group {
                switch tab {
                case .presets: PresetList(store: store, mouse: store.selected)
                case .movement: MovementSettings(store: store, mouse: store.selected)
                case .general: AppSettings(store: store).padding(.horizontal, 10)
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)

            if let message = store.configError ?? store.configNotice {
                HStack(alignment: .firstTextBaseline) {
                    Text(message).font(.caption).lineLimit(4).help(message)
                    Spacer(minLength: 0)
                    if store.configError == nil { Button("OK") { store.configNotice = nil }.controlSize(.small) }
                }
                .padding(.horizontal, 10)
                .padding(.top, 14)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 48)
        .padding(.bottom, 24)
        .frame(maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var subtitle: String {
        if tab == .general { return "For Thumb itself." }
        if tab == .movement { return "For this mouse, in every app." }
        if let mouse = store.selected, !store.hasSideButtons(mouse) { return "These need two side buttons." }
        let app = store.scope.map { AppInfo($0).name }, keys = store.holding.symbols
        return switch (app, keys.isEmpty) {
        case (nil, true): "Set both side buttons at once."
        case (nil, false): "For \(keys) + click."
        case (let app?, true): "For \(app) only."
        case (let app?, false): "For \(app), \(keys) + click."
        }
    }
}
