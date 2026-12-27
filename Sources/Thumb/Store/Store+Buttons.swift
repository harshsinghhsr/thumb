import Foundation

/// What each button does, for every app or for one, and with keys held.
extension Store {
    /// Buttons worth showing. Many mice announce 16 but have 5, so anything past the
    /// side pair stays hidden until it is actually pressed.
    func visibleButtons(_ mouse: Mouse) -> [Int] {
        let count = mouse.buttons == 0 ? 5 : mouse.buttons
        let usual = [MouseButton.wheel, MouseButton.back, MouseButton.front].filter { $0 < count }
        return Set(usual + (config.mice[mouse.id]?.extraButtons ?? [])).sorted()
    }

    func hasSideButtons(_ mouse: Mouse) -> Bool {
        Set(visibleButtons(mouse)).isSuperset(of: [MouseButton.back, MouseButton.front])
    }

    enum Source { case own, allApps, plainClick }

    /// What was chosen for exactly this app and these held keys, or nil if it is inherited.
    func choice(_ button: Int, holding: Modifiers = [], on id: String?, app: String?) -> Action? {
        guard let id, let mouse = config.mice[id] else { return nil }
        let key = MouseButton.key(button, holding: holding)
        if let app { return mouse.apps[app]?[key] }
        return mouse.buttons[key]
    }

    /// What the button does and where that comes from. Held keys win over the app: a ⌘ click set
    /// for all apps beats an app's plain click. With nothing set for the keys, it acts as a plain click.
    func resolve(_ button: Int, holding: Modifiers = [], on id: String?, app: String?) -> (action: Action, source: Source) {
        if let own = choice(button, holding: holding, on: id, app: app) { return (own, .own) }
        if app != nil, let shared = choice(button, holding: holding, on: id, app: nil) { return (shared, .allApps) }
        if !holding.isEmpty { return (resolve(button, on: id, app: app).action, .plainClick) }
        return (.normal, app == nil ? .own : .allApps)
    }

    func set(_ action: Action?, for button: Int, holding: Modifiers = [], on id: String, app: String?) {
        set([button: action], holding: holding, on: id, app: app)
    }

    private func set(_ actions: [Int: Action?], holding: Modifiers, on id: String, app: String?) {
        edit { config in
            var mouse = config.mice[id] ?? MouseSettings()
            mouse.name = mice.first { $0.id == id }?.name ?? mouse.name
            for (button, action) in actions {
                let key = MouseButton.key(button, holding: holding)
                if let app { mouse.apps[app, default: [:]][key] = action }
                // Normal is already the default for a plain click, but with keys held it is a real choice.
                else { mouse.buttons[key] = action == .normal && holding.isEmpty ? nil : action }
            }
            config.mice[id] = mouse
        }
    }

    func apply(_ preset: Preset, holding: Modifiers = [], to id: String, app: String?) {
        set([MouseButton.front: .command(preset.front), MouseButton.back: .command(preset.back)], holding: holding, on: id, app: app)
    }

    func isActive(_ preset: Preset, holding: Modifiers = [], on id: String, app: String?) -> Bool {
        choice(MouseButton.front, holding: holding, on: id, app: app) == .command(preset.front)
            && choice(MouseButton.back, holding: holding, on: id, app: app) == .command(preset.back)
    }

    /// Whether any button has a second action using this key, in the app being edited.
    func uses(_ flag: Modifiers, on id: String, app: String?) -> Bool {
        let buttons = app.map { config.mice[id]?.apps[$0] ?? [:] } ?? config.mice[id]?.buttons ?? [:]
        let name = Modifiers.each.first { $0.flag == flag }!.name
        return buttons.keys.contains { $0.split(separator: "+").dropLast().contains(Substring(name)) }
    }

    // MARK: Apps

    func apps(on id: String) -> [String] { config.mice[id]?.apps.keys.sorted() ?? [] }

    /// Popular apps start with their first ready-made preset.
    func addApp(_ app: String, on id: String) {
        let isNew = config.mice[id]?.apps[app] == nil
        edit { $0.mice[id, default: MouseSettings()].apps[app, default: [:]].merge([:]) { old, _ in old } }
        selectedApp = app
        if isNew, let preset = AppPack.pack(for: app)?.presets.first,
           let mouse = mice.first(where: { $0.id == id }), hasSideButtons(mouse) {
            holding = [] // the preset is for plain clicks, so show those
            apply(preset, to: id, app: app)
        }
    }

    func removeApp(_ app: String, on id: String) {
        edit { $0.mice[id]?.apps[app] = nil }
        if selectedApp == app { selectedApp = nil }
    }

    // MARK: Names

    func name(_ mouse: Mouse) -> String { config.mice[mouse.id]?.nickname ?? mouse.name }

    /// An empty name goes back to the one the mouse gives itself.
    func rename(_ mouse: Mouse, to name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        edit {
            $0.mice[mouse.id, default: MouseSettings()].name = mouse.name
            $0.mice[mouse.id]?.nickname = name.isEmpty || name == mouse.name ? nil : name
        }
    }
}
