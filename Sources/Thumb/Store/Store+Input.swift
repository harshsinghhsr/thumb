import AppKit

/// What happens to each click, drag and scroll. Nothing here needs a real event tap, so tests call it directly.
extension Store {
    /// Returns true when the click should not reach other apps.
    func handle(_ button: Int, down: Bool, from sender: String?, app: String? = nil, holding: Modifiers = []) -> Bool {
        guard MouseButton.all.contains(button) else { return false }
        let id = sender ?? selectedID, press = Press(button: button, mouse: id)
        guard down else { return release(press) }

        pressed.insert(press)
        if let sender, mice.contains(where: { $0.id == sender }), selectedID != sender { selectedID = sender }
        // Not worth replacing a settings file that someone still has to repair.
        if !fileIsBroken, let id, let mouse = mice.first(where: { $0.id == id }), !visibleButtons(mouse).contains(button) {
            edit { $0.mice[id, default: MouseSettings()].extraButtons.append(button) }
        }
        let action = resolve(button, holding: holding, on: id, app: app).action
        guard enabled, action != .normal else { return false }
        swallowed.insert(press)
        if action == .command("swipe") {
            swipe = (press, 0, 0, false)
            return true
        }
        if action == .command("scroll") {
            scrolling = (press, CGEvent(source: nil)?.location ?? .zero, 0, 0, false)
            return true
        }
        if let id, action == .command("pointerSpeed") { changePointerStep(on: id) }
        if action == .command("slowPointer") {
            slowing = press
            updatePointer()
        }
        perform(action)
        if case .command(let id) = action, Command.byID[id]?.repeats == true { startRepeating(action, for: press) }
        return true
    }

    private func release(_ press: Press) -> Bool {
        if let swipe, swipe.press == press, !swipe.done { perform(.command("missionControl")) } // a click without moving
        if let scrolling, scrolling.press == press, !scrolling.moved { sendClick(press.button) } // still an ordinary click
        // Swallow a release only if its press was, even when settings changed in between.
        let wasSwallowed = swallowed.contains(press)
        forgetPresses { $0 == press }
        return wasSwallowed
    }

    func forgetPresses(where matches: (Press) -> Bool) {
        if pressed.contains(where: matches) { pressed = pressed.filter { !matches($0) } }
        swallowed = swallowed.filter { !matches($0) }
        if let swipe, matches(swipe.press) { self.swipe = nil }
        if let scrolling, matches(scrolling.press) { self.scrolling = nil }
        if let slowing, matches(slowing) {
            self.slowing = nil
            updatePointer()
        }
        if let repeater, matches(repeater.press) {
            repeater.timer.invalidate()
            self.repeater = nil
        }
    }

    private func startRepeating(_ action: Action, for press: Press) {
        var left = 150 // stops by itself if macOS ever loses the release
        let timer = Timer(fire: Date(timeIntervalSinceNow: 0.4), interval: 0.08, repeats: true) { [weak self] timer in
            left -= 1
            guard let self, left > 0 else { return timer.invalidate() }
            self.perform(action)
        }
        RunLoop.main.add(timer, forMode: .common)
        repeater?.timer.invalidate()
        repeater = (press, timer)
    }

    /// Follows the mouse while a "Hold and swipe" button is down. Returns true if that button owns the movement.
    func drag(_ button: Int, x: Double, y: Double, from sender: String?) -> Bool {
        guard var move = swipe, move.press == Press(button: button, mouse: sender ?? selectedID) else { return false }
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

    /// Scrolls while a "Hold and scroll" button is down. Returns true if that button owns the movement.
    func dragScroll(_ button: Int, x: Double, y: Double, from sender: String?) -> Bool {
        guard var move = scrolling, move.press == Press(button: button, mouse: sender ?? selectedID) else { return false }
        move.x += x
        move.y += y
        if max(abs(move.x), abs(move.y)) >= 4 { move.moved = true } // less is a hand that shook during a click
        var sent = (x: 0.0, y: 0.0)
        if move.moved {
            // Moving down shows what is further down. The part of a pixel left over waits for the next movement.
            let speed = 2 * movement(move.press.mouse).scrollSpeed
            sent = ((-move.x * speed).rounded(.towardZero), (-move.y * speed).rounded(.towardZero))
            move.x += sent.x / speed
            move.y += sent.y / speed
        }
        scrolling = move
        sendScroll(Int32(sent.x), Int32(sent.y), move.pointer)
        return true
    }

    /// Worn switches let go and press again within a few milliseconds, which no finger can do.
    /// Returns true when the event belongs to such a press and should not reach anything.
    func isBounce(_ button: Int, down: Bool, at time: Double, from sender: String?) -> Bool {
        // Trackpads name themselves and clicks made by other apps have no sender, so neither is ever held back.
        guard let sender else { return false }
        let press = Press(button: button, mouse: sender)
        guard down else {
            released[press] = time
            return bounced.remove(press) != nil
        }
        guard movement(sender).fixDoubleClicks, let last = released[press], time - last < 0.03 else {
            bounced.remove(press) // in case macOS lost the release of a hidden press
            return false
        }
        bounced.insert(press)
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
        if factor != 1 || steady { Wheel.adjust(event, by: factor, steady: steady, carry: &scrollCarry) }
        return false
    }
}
