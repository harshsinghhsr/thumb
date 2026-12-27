import Foundation

/// Pointer speed, scrolling and the double-click fix, per mouse.
extension Store {
    /// Pointer and scrolling settings of one mouse.
    func movement(_ id: String?) -> MouseSettings { id.flatMap { config.mice[$0] } ?? MouseSettings() }

    func setMovement(on id: String, _ change: (inout MouseSettings) -> Void) {
        edit { config in
            change(&config.mice[id, default: MouseSettings()])
            if let name = mice.first(where: { $0.id == id })?.name { config.mice[id]?.name = name }
        }
        updatePointer()
    }

    func resetMovement(on id: String) {
        pointerSteps[id] = nil
        setMovement(on: id) {
            let fresh = MouseSettings()
            ($0.pointerSpeed, $0.pointerAcceleration) = (nil, nil)
            ($0.scrollSpeed, $0.scrollAcceleration) = (fresh.scrollSpeed, fresh.scrollAcceleration)
            ($0.reverseScroll, $0.zoomWithCommand) = (fresh.reverseScroll, fresh.zoomWithCommand)
            $0.fixDoubleClicks = fresh.fixDoubleClicks
        }
    }

    /// What the "Pointer speed" action steps through, like the DPI button on some mice.
    static let pointerSteps = [1, 2, 0.5]

    func pointerStep(_ id: String?) -> Double { Self.pointerSteps[id.flatMap { pointerSteps[$0] } ?? 0] }

    func changePointerStep(on id: String) {
        pointerSteps[id] = ((pointerSteps[id] ?? 0) + 1) % Self.pointerSteps.count
        updatePointer()
    }

    private func pointerFactor(_ id: String) -> Double {
        guard enabled else { return 1 }
        return pointerStep(id) * (slowing?.mouse == id ? 0.35 : 1)
    }

    /// Applies pointer speeds again, since macOS forgets them when a mouse reconnects.
    func updatePointer() {
        for mouse in mice {
            let wanted = movement(mouse.id), factor = pointerFactor(mouse.id)
            let changes = wanted.changesPointer || factor != 1
            guard changes || steered.contains(mouse.id) else { continue }
            let system = Pointer.system
            setPointer(wanted.pointerSpeed ?? system.speed, wanted.pointerAcceleration ?? system.accelerates, factor, mouse.id)
            if changes { steered.insert(mouse.id) } else { steered.remove(mouse.id) }
        }
    }

    /// Puts pointer speeds back to System Settings, for when Thumb quits.
    func releasePointer() {
        let system = Pointer.system
        for id in steered { setPointer(system.speed, system.accelerates, 1, id) }
        steered = []
    }
}
