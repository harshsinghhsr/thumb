import CoreGraphics
import XCTest
@testable import Thumb

let wheel = MouseButton.wheel, back = MouseButton.back, front = MouseButton.front

/// A store with three pretend mice and a temporary settings file. It never presses a real key.
class StoreTestCase: XCTestCase {
    let a = Mouse(id: "a", name: "A", buttons: 5)
    let b = Mouse(id: "b", name: "B", buttons: 3)
    let c = Mouse(id: "c", name: "C", buttons: 16)

    var folder: URL!
    var file: URL!
    var store: Store!
    var performed: [Action] = []
    var pointerChanges: [String] = []
    var tapMasks: [CGEventMask] = []
    var clicks: [Int] = []
    var scrolled: (x: Int, y: Int) = (0, 0)

    override func setUp() {
        folder = FileManager.default.temporaryDirectory.appending(path: "thumb-tests-\(UUID().uuidString)")
        file = folder.appending(path: "config.json")
        performed = []
        pointerChanges = []
        tapMasks = []
        clicks = []
        scrolled = (0, 0)
        restart()
    }

    /// A new store with the same settings file, as after quitting and opening Thumb again.
    func restart() {
        store = Store(file: file)
        store.perform = { [unowned self] in performed.append($0) }
        store.setPointer = { [unowned self] in pointerChanges.append("\($3) \($0) \($1)" + ($2 == 1 ? "" : " x\($2)")) }
        store.sendClick = { [unowned self] in clicks.append($0) }
        store.sendScroll = { [unowned self] x, y, _ in scrolled = (scrolled.x + Int(x), scrolled.y + Int(y)) }
        store.createTap = { [unowned self] _, mask in
            tapMasks.append(mask)
            return nil
        }
        store.update(mice: [a, b, c])
    }

    override func tearDown() {
        store = nil
        try? FileManager.default.removeItem(at: folder)
    }

    /// Presses and releases a button, and returns what that did. Empty means the click went through untouched.
    func click(
        _ button: Int, on mouse: String = "a", in app: String? = nil, holding: Modifiers = [],
        file: StaticString = #filePath, line: UInt = #line
    ) -> [Action] {
        performed = []
        let caught = store.handle(button, down: true, from: mouse, app: app, holding: holding)
        let released = store.handle(button, down: false, from: mouse, app: app)
        XCTAssertEqual(released, caught, "release must match its press", file: file, line: line)
        XCTAssertEqual(caught, !performed.isEmpty, "a caught click must do something", file: file, line: line)
        return performed
    }

    func set(_ command: String, for button: Int, holding: Modifiers = [], app: String? = nil) {
        store.set(.command(command), for: button, holding: holding, on: "a", app: app)
    }
}

extension [Action] {
    static func commands(_ ids: String...) -> [Action] { ids.map(Action.command) }
}
