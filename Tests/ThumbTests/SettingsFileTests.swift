import XCTest
@testable import Thumb

final class SettingsFileTests: StoreTestCase {
    /// Writes the file the way someone with a text editor would.
    private func write(_ text: String, secondsFromNow: Double) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try text.write(to: file, atomically: true, encoding: .utf8)
        let date = Date(timeIntervalSinceNow: secondsFromNow)
        try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: file.path)
        store.reloadIfChanged()
    }

    func testEverythingSurvivesARestart() {
        set("copy", for: front, holding: [.command, .shift])
        store.set(.shortcut(.init(code: 40, flags: 1 << 20, label: "⌘K")), for: wheel, on: "a", app: "web")
        store.set(.app("/x.app"), for: 5, on: "a", app: nil)
        store.setMovement(on: "a") { ($0.pointerSpeed, $0.scrollSpeed, $0.reverseScroll) = (4, 1.5, true) }
        store.rename(b, to: "Spare")
        XCTAssertEqual(Store(file: file).config, store.config)
    }

    func testPicksUpEdits() throws {
        try write(#"{"mice": {"a": {"buttons": {"front": "undo", "command+shift+front": "redo"}}}}"#, secondsFromNow: 10)
        XCTAssertNil(store.configError)
        XCTAssertTrue(store.enabled, "missing fields use their defaults")
        XCTAssertEqual(click(front), .commands("undo"))
        XCTAssertEqual(click(front, holding: [.shift, .command]), .commands("redo"), "held keys work in any order")
    }

    func testKeepsSpeedsWithinReason() throws {
        try write(#"{"mice": {"a": {"pointerSpeed": 999, "scrollSpeed": -5}}}"#, secondsFromNow: 10)
        XCTAssertEqual(store.movement("a").pointerSpeed, Pointer.range.upperBound)
        XCTAssertEqual(store.movement("a").scrollSpeed, 0.1)
    }

    func testABrokenFileKeepsTheLastGoodSettings() throws {
        set("undo", for: front)
        let broken = [
            #"{"mice": {"a""#,
            #"{"mice": {"a": {"buttons": {"front": "undoo"}}}}"#,
            #"{"mice": {"a": {"buttons": {"frnt": "undo"}}}}"#,
            #"{"mice": {"a": {"buttons": {"cmd+front": "undo"}}}}"#,
        ]
        for (index, text) in broken.enumerated() {
            try write(text, secondsFromNow: 10 + Double(index))
            XCTAssertNotNil(store.configError, text)
            XCTAssertEqual(store.resolve(front, on: "a", app: nil).action, .command("undo"), text)
        }
        store.enabled = false // saving replaces the broken file, so a copy is kept
        let copy = try String(contentsOf: folder.appending(path: "config.broken.json"), encoding: .utf8)
        XCTAssertEqual(copy, broken.last)
        XCTAssertNil(store.configError)
    }
}
