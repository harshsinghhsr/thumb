import Foundation

/// Pointer speed and scrolling, per mouse.
extension Store {
    /// Pointer and scrolling settings of one mouse.
    func movement(_ id: String?) -> MouseSettings { id.flatMap { config.mice[$0] } ?? MouseSettings() }

    func setMovement(on id: String, _ change: (inout MouseSettings) -> Void) {
        edit { config in
            change(&config.mice[id, default: MouseSettings()])
            if let name = mice.first(where: { $0.id == id })?.name { config.mice[id]?.name = name }
        }
        updateTap()
        updatePointer()
    }

    func resetMovement(on id: String) {
        setMovement(on: id) {
            let fresh = MouseSettings()
            ($0.pointerSpeed, $0.pointerAcceleration) = (nil, nil)
            ($0.scrollSpeed, $0.scrollAcceleration) = (fresh.scrollSpeed, fresh.scrollAcceleration)
            ($0.reverseScroll, $0.zoomWithCommand) = (fresh.reverseScroll, fresh.zoomWithCommand)
        }
    }

    /// Applies pointer speeds again, since macOS forgets them when a mouse reconnects.
    func updatePointer() {
        for mouse in mice {
            let wanted = movement(mouse.id)
            guard wanted.changesPointer || steered.contains(mouse.id) else { continue }
            let system = Pointer.system
            setPointer(wanted.pointerSpeed ?? system.speed, wanted.pointerAcceleration ?? system.accelerates, mouse.id)
            if wanted.changesPointer { steered.insert(mouse.id) } else { steered.remove(mouse.id) }
        }
    }

    /// Puts pointer speeds back to System Settings, for when Thumb quits.
    func releasePointer() {
        let system = Pointer.system
        for id in steered { setPointer(system.speed, system.accelerates, id) }
        steered = []
    }
}
