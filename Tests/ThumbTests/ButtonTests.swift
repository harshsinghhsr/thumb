import CoreGraphics
import XCTest
@testable import Thumb

final class ButtonTests: StoreTestCase {
    private let copyPaste = Preset.all[0], browse = Preset.all[2]

    // MARK: Mice

    func testFollowsConnectedMice() {
        XCTAssertEqual(store.selectedID, "a", "picks the first mouse")
        let d = Mouse(id: "d", name: "D", buttons: 5)
        store.update(mice: [a, b, c, d])
        XCTAssertEqual(store.selectedID, "d", "switches to a mouse that was just connected")
        store.update(mice: [a, b, c])
        XCTAssertEqual(store.selectedID, "a", "falls back when that mouse is unplugged")
    }

    func testRenaming() {
        store.rename(a, to: " Desk mouse ")
        XCTAssertEqual(store.name(a), "Desk mouse")
        store.rename(a, to: "")
        XCTAssertEqual(store.name(a), "A", "an empty name restores the original")
    }

    func testShowsOnlyPlausibleButtons() {
        XCTAssertEqual(store.visibleButtons(a), [wheel, back, front])
        XCTAssertEqual(store.visibleButtons(b), [wheel])
        XCTAssertEqual(store.visibleButtons(c), [wheel, back, front], "16 announced buttons are rarely real")
        XCTAssertEqual(click(back, on: "b"), [])
        XCTAssertEqual(store.visibleButtons(b), [wheel, back], "adds an unannounced button once pressed")
        XCTAssertEqual(store.selectedID, "b", "a pressed mouse becomes the selected one")
    }

    // MARK: Clicks

    func testUnmappedAndPrimaryButtonsAreLeftAlone() {
        XCTAssertEqual(click(back), [])
        XCTAssertEqual(click(0), [])
        XCTAssertEqual(click(1), [])
    }

    func testPresets() {
        store.apply(copyPaste, to: "a", app: nil)
        XCTAssertTrue(store.isActive(copyPaste, on: "a", app: nil))
        XCTAssertFalse(store.isActive(browse, on: "a", app: nil))
        XCTAssertEqual(click(front), .commands("copy"))
        XCTAssertEqual(click(back), .commands("paste"))
        XCTAssertEqual(click(back, on: "b"), [], "another mouse keeps its own settings")
    }

    func testReleaseFollowsItsPressWhenSettingsChangeInBetween() {
        set("copy", for: front)
        XCTAssertTrue(store.handle(front, down: true, from: "a"))
        store.set(.normal, for: front, on: "a", app: nil)
        XCTAssertTrue(store.handle(front, down: false, from: "a"))
    }

    func testDoesNothingWhileSwitchedOff() {
        set("copy", for: front)
        store.enabled = false
        XCTAssertEqual(click(front), [])
    }

    func testDoNothingBlocksTheClick() {
        set("nothing", for: front)
        XCTAssertTrue(store.handle(front, down: true, from: "a"))
        XCTAssertTrue(store.handle(front, down: false, from: "a"))
    }

    // MARK: Apps

    func testAppsInheritAndOverride() {
        store.apply(copyPaste, to: "a", app: nil)
        store.addApp("web", on: "a")
        XCTAssertEqual(store.scope, "web")
        XCTAssertEqual(click(front, in: "web"), .commands("copy"), "a new app starts out the same as all apps")

        set("forward", for: front, app: "web")
        XCTAssertEqual(click(front, in: "web"), .commands("forward"))
        XCTAssertEqual(click(back, in: "web"), .commands("paste"), "the other button still inherits")
        XCTAssertEqual(click(front, in: "other"), .commands("copy"), "other apps are unaffected")

        store.set(.normal, for: front, on: "a", app: "web")
        XCTAssertEqual(click(front, in: "web"), [], "an app can go back to a normal click")
        store.addApp("web", on: "a")
        XCTAssertEqual(store.choice(front, on: "a", app: "web"), .normal, "adding an app twice keeps its settings")

        store.set(nil, for: front, on: "a", app: "web")
        XCTAssertEqual(click(front, in: "web"), .commands("copy"), "clearing an override inherits again")
    }

    func testAppsWithTheirOwnPresets() throws {
        let pack = try XCTUnwrap(AppPack.all.first), app = pack.apps[0], preset = pack.presets[0]
        set("copy", for: front)
        store.addApp(app, on: "a")
        XCTAssertEqual(click(back, in: app), .commands(preset.back), "starts with the app's first preset")
        XCTAssertEqual(click(front, in: "other"), .commands("copy"))

        set("undo", for: back, app: app)
        store.addApp(app, on: "a")
        XCTAssertEqual(store.choice(back, on: "a", app: app), .command("undo"), "adding it again keeps your changes")
        store.addApp(app, on: "b")
        XCTAssertNil(store.choice(back, on: "b", app: app), "no preset for a mouse without side buttons")
        XCTAssertEqual(Store(file: file).config, store.config, "survives a restart")
    }

    // MARK: Held keys

    func testHeldKeys() {
        set("copy", for: front)
        XCTAssertEqual(click(front, holding: .command), .commands("copy"), "with nothing set, acts as a plain click")

        set("undo", for: front, holding: .command)
        XCTAssertEqual(click(front, holding: .command), .commands("undo"))
        XCTAssertEqual(click(front), .commands("copy"))
        XCTAssertEqual(click(front, holding: [.command, .shift]), .commands("copy"), "⇧⌘ is not ⌘")

        store.set(.normal, for: front, holding: .option, on: "a", app: nil)
        XCTAssertEqual(click(front, holding: .option), [], "a held key can bring back the normal click")
        XCTAssertTrue(store.uses(.option, on: "a", app: nil))
        XCTAssertFalse(store.uses(.shift, on: "a", app: nil))
    }

    func testHeldKeysWinOverTheApp() {
        set("undo", for: front, holding: .command)
        set("forward", for: front, app: "web")
        XCTAssertEqual(click(front, in: "web", holding: .command), .commands("undo"))
        XCTAssertEqual(click(front, in: "web"), .commands("forward"))
        set("redo", for: front, holding: .command, app: "web")
        XCTAssertEqual(click(front, in: "web", holding: .command), .commands("redo"), "an app can have its own")
    }

    func testIgnoresCapsLockAndFn() {
        let noise: Modifiers = [.command, .capsLock, .function, .numericPad]
        XCTAssertEqual(noise.clickable, .command)
    }

    // MARK: Hold and swipe, repeating

    private func swipe(_ x: Double, _ y: Double) -> [Action] {
        performed = []
        _ = store.handle(front, down: true, from: "a")
        for _ in 0..<20 {
            XCTAssertTrue(store.drag(front, x: x, y: y, from: "a"))
            XCTAssertFalse(store.drag(back, x: x, y: y, from: "a"), "follows only the held button")
        }
        _ = store.handle(front, down: false, from: "a")
        return performed
    }

    func testSwipesFourWaysOncePerPress() {
        set("swipe", for: front)
        XCTAssertEqual(swipe(-10, 2), .commands("previousSpace"))
        XCTAssertEqual(swipe(10, 2), .commands("nextSpace"))
        XCTAssertEqual(swipe(1, -10), .commands("missionControl"))
        XCTAssertEqual(swipe(1, 10), .commands("appWindows"))
        XCTAssertEqual(swipe(1, 1), .commands("missionControl"), "a small wobble is still a click")
        XCTAssertFalse(store.drag(front, x: 99, y: 0, from: "a"), "nothing follows the release")
    }

    // MARK: Hold and scroll

    private func holdAndScroll(_ x: Double, _ y: Double, times: Int = 10) -> (x: Int, y: Int) {
        scrolled = (0, 0)
        XCTAssertTrue(store.handle(front, down: true, from: "a"))
        for _ in 0..<times {
            XCTAssertTrue(store.dragScroll(front, x: x, y: y, from: "a"))
            XCTAssertFalse(store.dragScroll(back, x: x, y: y, from: "a"), "follows only the held button")
            XCTAssertFalse(store.dragScroll(front, x: x, y: y, from: "b"), "on the same mouse")
        }
        XCTAssertTrue(store.handle(front, down: false, from: "a"))
        XCTAssertFalse(store.dragScroll(front, x: x, y: y, from: "a"), "nothing follows the release")
        return scrolled
    }

    func testHoldAndScroll() {
        set("scroll", for: front)
        XCTAssertTrue(holdAndScroll(0, 10) == (0, -200), "moving down shows what is further down")
        XCTAssertTrue(holdAndScroll(-10, 0) == (200, 0))
        XCTAssertEqual(clicks, [], "scrolling is not a click")
        store.setMovement(on: "a") { $0.scrollSpeed = 0.1 }
        XCTAssertTrue(holdAndScroll(0, 1, times: 100) == (0, -20) || scrolled == (0, -19), "slow movement adds up: \(scrolled)")
    }

    func testAClickOnAScrollingButtonStaysAClick() {
        set("scroll", for: wheel)
        _ = store.handle(wheel, down: true, from: "a")
        XCTAssertTrue(store.dragScroll(wheel, x: 1, y: -2, from: "a"))
        XCTAssertTrue(store.handle(wheel, down: false, from: "a"))
        XCTAssertEqual(clicks, [wheel])
        XCTAssertTrue(scrolled == (0, 0), "a shaking hand does not scroll")
        XCTAssertEqual(performed, [])
    }

    func testUnpluggingEndsTheScrollingWithoutAClick() {
        set("scroll", for: front)
        _ = store.handle(front, down: true, from: "a")
        store.update(mice: [b, c])
        XCTAssertNil(store.scrolling)
        XCTAssertEqual(clicks, [])
    }

    // MARK: Double-click fix

    /// Presses at the given milliseconds, 5 ms each, and returns which presses got through.
    private func presses(_ button: Int = 0, at times: [Double], on mouse: String? = "a") -> [Bool] {
        times.map { time in
            let hidden = store.isBounce(button, down: true, at: time / 1000, from: mouse)
            XCTAssertEqual(store.isBounce(button, down: false, at: (time + 5) / 1000, from: mouse), hidden, "a release matches its press")
            return !hidden
        }
    }

    func testIgnoresTheSecondClickOfAWornSwitch() {
        XCTAssertEqual(presses(at: [1000, 1010]), [true, true], "off until chosen")
        store.setMovement(on: "a") { $0.fixDoubleClicks = true }
        XCTAssertEqual(presses(at: [2000, 2010, 2025]), [true, false, false])
        XCTAssertEqual(presses(at: [3000, 3080]), [true, true], "a quick real double click")
        XCTAssertEqual(presses(at: [4000, 4010], on: "b"), [true, true], "only on this mouse")
        XCTAssertEqual(presses(at: [5000, 5010], on: nil), [true, true], "clicks made by other apps")
        XCTAssertEqual(presses(1, at: [6000]) + presses(0, at: [6010]), [true, true], "two different buttons")
        XCTAssertEqual(presses(at: [6500]), [true])
        XCTAssertTrue(store.isBounce(0, down: true, at: 6.51, from: "a"), "and its release gets lost")
        XCTAssertEqual(presses(at: [6800]), [true], "the next click does not get stuck")
        store.resetMovement(on: "a")
        XCTAssertEqual(presses(at: [7000, 7010]), [true, true])
    }

    func testRepeatsWhileHeld() {
        set("volumeUp", for: front)
        _ = store.handle(front, down: true, from: "a")
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.8))
        _ = store.handle(front, down: false, from: "a")
        let count = performed.count
        XCTAssertGreaterThanOrEqual(count, 3)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
        XCTAssertEqual(performed.count, count, "stops on release")
    }

    func testAnotherButtonDoesNotStopTheRepeating() {
        set("volumeUp", for: front)
        _ = store.handle(front, down: true, from: "a")
        _ = store.handle(back, down: true, from: "a")
        _ = store.handle(back, down: false, from: "a")
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.8))
        XCTAssertGreaterThanOrEqual(performed.count, 3)
        _ = store.handle(front, down: false, from: "a")
    }

    // MARK: Several mice at once

    func testTheSameButtonOnTwoMice() {
        set("swipe", for: front)
        XCTAssertTrue(store.handle(front, down: true, from: "a"))
        XCTAssertFalse(store.handle(front, down: true, from: "b"))
        XCTAssertFalse(store.drag(front, x: 99, y: 0, from: "b"), "the other mouse does not swipe")
        XCTAssertFalse(store.handle(front, down: false, from: "b"), "nor lose its release")
        XCTAssertTrue(store.drag(front, x: 99, y: 0, from: "a"))
        XCTAssertTrue(store.handle(front, down: false, from: "a"))
        XCTAssertTrue(store.pressed.isEmpty)
    }

    func testUnpluggingAMouseForgetsItsButtons() {
        set("volumeUp", for: front)
        _ = store.handle(front, down: true, from: "a")
        store.update(mice: [b, c])
        XCTAssertTrue(store.pressed.isEmpty)
        let count = performed.count
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.6))
        XCTAssertEqual(performed.count, count, "stops repeating")
    }

    func testAMouseWithEveryPossibleButton() {
        for button in MouseButton.all { set("copy", for: button) }
        for button in MouseButton.all {
            XCTAssertEqual(click(button), .commands("copy"), "button \(button + 1)")
        }
        XCTAssertEqual(store.visibleButtons(a), Array(MouseButton.all), "each one is listed once pressed")
    }

    // MARK: Event tap

    func testListensForDraggingAsSoonAsSwipingIsChosen() {
        let dragging: CGEventMask = 1 << CGEventType.otherMouseDragged.rawValue
        let scrolling: CGEventMask = 1 << CGEventType.scrollWheel.rawValue
        store.trusted = true
        set("copy", for: front)
        XCTAssertEqual(tapMasks.last.map { $0 & (dragging | scrolling) }, 0, "asks only for what is needed")
        set("swipe", for: front)
        XCTAssertEqual(tapMasks.last.map { $0 & dragging }, dragging)
        set("copy", for: front)
        XCTAssertEqual(tapMasks.last.map { $0 & dragging }, 0)
        set("scroll", for: front)
        XCTAssertEqual(tapMasks.last.map { $0 & dragging }, dragging)
        store.setMovement(on: "a") { $0.reverseScroll = true }
        XCTAssertEqual(tapMasks.last.map { $0 & scrolling }, scrolling)
    }

    func testListensToTheMainButtonsOnlyForTheDoubleClickFix() {
        let left: CGEventMask = 1 << CGEventType.leftMouseDown.rawValue | 1 << CGEventType.leftMouseUp.rawValue
        store.trusted = true
        set("copy", for: front)
        XCTAssertEqual(tapMasks.last.map { $0 & left }, 0)
        store.setMovement(on: "a") { $0.fixDoubleClicks = true }
        XCTAssertEqual(tapMasks.last.map { $0 & left }, left)
        store.update(mice: [b, c])
        store.updateTap()
        XCTAssertEqual(tapMasks.last.map { $0 & left }, 0, "that mouse is gone")
    }

    func testDoesNotListenWithoutPermission() {
        set("swipe", for: front)
        XCTAssertEqual(tapMasks, [])
    }
}
