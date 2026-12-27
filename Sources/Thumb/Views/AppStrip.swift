import SwiftUI

/// Which app the buttons below apply to.
struct AppStrip: View {
    let store: Store, mouseID: String

    var body: some View {
        HStack(spacing: 4) {
            chip("All apps", icon: nil, app: nil)
            ViewThatFits(in: .horizontal) {
                chips
                ScrollViewReader { reader in
                    ScrollView(.horizontal, showsIndicators: false) { chips }
                        .onAppear { reader.scrollTo(store.scope) }
                        .onChange(of: store.scope) { _, app in withAnimation { reader.scrollTo(app) } }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            addMenu
        }
    }

    private var chips: some View {
        HStack(spacing: 4) {
            ForEach(store.apps(on: mouseID), id: \.self) { app in
                let info = AppInfo(app)
                chip(info.name, icon: info.icon, app: app).id(Optional(app))
            }
        }
    }

    private func chip(_ name: String, icon: NSImage?, app: String?) -> some View {
        let selected = store.scope == app
        return HStack(spacing: 7) {
            Button { store.selectedApp = app } label: {
                HStack(spacing: 7) {
                    if let icon { Image(nsImage: icon) }
                    Text(name).lineLimit(1).fontWeight(selected ? .medium : .regular)
                        .foregroundStyle(selected ? .primary : .secondary)
                }
                .frame(height: 32)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
            if selected, let app {
                Button { store.removeApp(app, on: mouseID) } label: {
                    Image(systemName: "xmark").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        .frame(width: 16, height: 32).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .help("Remove the settings for \(name)")
                .accessibilityLabel("Remove the settings for \(name)")
            }
        }
        .padding(.horizontal, 11)
        .background { if selected { Tile() } }
    }

    private func openApps() -> [(id: String, info: AppInfo)] {
        let skip = Set(store.apps(on: mouseID) + [Bundle.main.bundleIdentifier ?? ""])
        let ids = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap(\.bundleIdentifier)
        return Set(ids).subtracting(skip)
            .map { (id: $0, info: AppInfo($0)) }
            .sorted { $0.info.name.localizedCompare($1.info.name) == .orderedAscending }
    }

    /// Installed apps that come with presets and are not added yet.
    private func readyApps() -> [(id: String, info: AppInfo)] {
        let added = store.apps(on: mouseID)
        return AppPack.all.flatMap(\.apps)
            .filter { !added.contains($0) && NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) != nil }
            .map { (id: $0, info: AppInfo($0)) }
            .sorted { $0.info.name.localizedCompare($1.info.name) == .orderedAscending }
    }

    private func addButton(_ app: (id: String, info: AppInfo)) -> some View {
        Button { store.addApp(app.id, on: mouseID) } label: {
            Label { Text(app.info.name) } icon: { Image(nsImage: app.info.icon) }
        }
    }

    private var addMenu: some View {
        Menu {
            let ready = readyApps(), others = openApps().filter { AppPack.pack(for: $0.id) == nil }
            if !ready.isEmpty {
                Section("With ready-made buttons") {
                    ForEach(ready, id: \.id, content: addButton)
                    if ready.count > 1 { Button("Add all \(ready.count)") { for app in ready { store.addApp(app.id, on: mouseID) } } }
                }
            }
            if !others.isEmpty {
                Section("Other open apps") { ForEach(others, id: \.id, content: addButton) }
            }
            Divider()
            Button("Choose another app…") {
                if let id = pickApp().flatMap({ Bundle(url: $0)?.bundleIdentifier }) { store.addApp(id, on: mouseID) }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "plus").font(.callout.weight(.medium))
                if store.apps(on: mouseID).isEmpty { Text("Customise an app") }
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 9)
            .frame(height: 32)
            .contentShape(.rect)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Give an app its own buttons")
        .accessibilityLabel("Customise an app")
    }
}
