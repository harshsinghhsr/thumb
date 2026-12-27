import AppKit

/// What happens to each click, drag and scroll. Nothing here needs a real event tap, so tests call it directly.
extension Store {
    /// Returns true when the click should not reach other apps.
    func handle(_ button: Int, down: Bool, from sender: String?, app: String? = nil, holding: Modifiers = []) -> Bool {
        guard MouseButton.all.contains(button) else { return false }
        if down {
            pressed.insert(button)
            if let sender, mice.contains(where: { $0.id == sender }), selectedID != sender { selectedID = sender }
            let id = sender ?? selectedID
            if let id, let mouse = mice.first(where: { $0.id == id }), !visibleButtons(mouse).contains(button) {
                edit { $0.mice[id, default: MouseSettings()].extraButtons.insert(button) }
            }
            let action = resolve(button, holding: holding, on: id, app: app).action
            guard enabled, action != .normal else { return false }
            swallowed.insert(button)
            if action == .command("swipe") {
                swipe = (button, 0, 0, false)
                return true
            }
            perform(action)
            if case .command(let id) = action, Command.byID[id]?.repeats == true { startRepeating(action, button: button) }
            return true
        }
        pressed.remove(button)
        repeater?.invalidate()
        if let move = swipe, move.button == button {
            swipe = nil
            if !move.done { perform(.command("missionControl")) } // a click without moving
        }
        // Swallow a release only if its press was, even when settings changed in between.
        return swallowed.remove(button) != nil
    }

    private func startRepeating(_ action: Action, button: Int) {
        var left = 150 // stops by itself if macOS ever loses the release
        let again = Timer(fire: Date(timeIntervalSinceNow: 0.4), interval: 0.08, repeats: true) { [weak self] timer in
            left -= 1
            guard let self, left > 0, self.pressed.contains(button) else { return timer.invalidate() }
            self.perform(action)
        }
        RunLoop.main.add(again, forMode: .common)
        repeater?.invalidate()
        repeater = again
    }

    /// Follows the mouse while a "Hold and swipe" button is down. Returns true if that button owns the movement.
    func drag(_ button: Int, x: Double, y: Double) -> Bool {
        guard var move = swipe, move.button == button else { return false }
        move.x += x
        move.y += y
        if !move.done, max(abs(move.x), abs(move.y)) >= 50 {
            move.done = true // one action per press
            let sideways = abs(move.x) >= abs(move.y)
            perform(.command(sideways ? (move.x < 0 ? "previousSpace" : "nextSpace") : (move.y < 0 ? "missionControl" : "appWindows")))
        }
        swipe = move
        return true
    }

    /// Applies a mouse's scrolling settings. Returns true when the event became a zoom and should not scroll.
    func scroll(_ event: CGEvent, from sender: String?) -> Bool {
        // Trackpads always name themselves, so an unnamed event only counts if it came from a stepped wheel.
        let isWheel = event.getIntegerValueField(.scrollWheelEventIsContinuous) == 0
        let settings = movement(sender ?? (isWheel ? selectedID : nil))
        guard settings.changesWheel else { return false }

        let turned = event.getIntegerValueField(.scrollWheelEventDeltaAxis1)
        if settings.zoomWithCommand, isWheel, turned != 0, Modifiers(rawValue: UInt(event.flags.rawValue)).clickable == .command {
            let now = ProcessInfo.processInfo.systemUptime
            if now - lastZoom > 0.06 { // a quick spin sends dozens of events
                lastZoom = now
                // Pushing the wheel away zooms in, whichever way macOS is set to scroll.
                let away = (turned > 0) != (NSEvent(cgEvent: event)?.isDirectionInvertedFromDevice ?? false)
                perform(.command(away ? "zoomIn" : "zoomOut"))
            }
            return true
        }
        let factor = settings.reverseScroll ? -settings.scrollSpeed : settings.scrollSpeed
        let steady = isWheel && !settings.scrollAcceleration
        if factor != 1 || steady { Wheel.adjust(event, by: factor, steady: steady) }
        return false
    }
}
