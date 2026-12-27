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

    // MARK: Mistakes in the file

    private let syntaxError = #"{"mice": {"a""#
    private func text(_ name: String) -> String? { try? String(contentsOf: folder.appending(path: name), encoding: .utf8) }

    func testAMistakeKeepsTheLastGoodSettings() throws {
        set("undo", for: front)
        let broken = [
            syntaxError,
            #"{"mice": {"a": {"buttons": {"front": "undoo"}}}}"#,
            #"{"mice": {"a": {"buttons": {"front": {"shortcut": "⌘K"}}}}}"#,
            #"{"mice": {"a": {"buttons": {"frnt": "undo"}}}}"#,
            #"{"mice": {"a": {"apps": {"web": {"cmd+front": "undo"}}}}}"#,
        ]
        for (index, text) in broken.enumerated() {
            try write(text, secondsFromNow: 10 + Double(index))
            XCTAssertNotNil(store.configError, text)
            XCTAssertEqual(store.resolve(front, on: "a", app: nil).action, .command("undo"), text)
        }
        store.enabled = false
        XCTAssertEqual(text("config.broken.json"), broken.last, "saving keeps a copy")
        XCTAssertNil(store.configError)
        XCTAssertNotNil(store.configNotice, "and says so")
    }

    func testAMistakeAtStartLosesOnlyThatEntry() throws {
        let file = #"{"mice": {"b": {"nickname": "Mine", "buttons": {"wheel": "copy", "front": "fromANewerVersion"}}}}"#
        try write(file, secondsFromNow: 0)
        restart()
        XCTAssertNotNil(store.configError)
        XCTAssertEqual(store.name(b), "Mine")
        XCTAssertEqual(click(wheel, on: "b"), .commands("copy"))

        XCTAssertEqual(click(back, on: "b"), [], "a click on an unannounced button")
        XCTAssertEqual(text("config.json"), file, "does not touch a file that needs repair")
        XCTAssertNotNil(store.configError)

        store.enabled = false
        XCTAssertEqual(text("config.broken.json"), file)
        restart()
        XCTAssertNil(store.configError)
        XCTAssertEqual(store.name(b), "Mine", "saving keeps everything that could be read")
    }

    func testRepairingAnUnreadableFileInSteps() throws {
        try write(syntaxError, secondsFromNow: 0)
        restart()
        XCTAssertNotNil(store.configError)
        try write(#"{"mice": {"a": {"buttons": {"front": "copy", "back": "pste"}}}}"#, secondsFromNow: 10)
        XCTAssertEqual(click(front), .commands("copy"), "uses what it can read by now")
        try write(#"{"mice": {"a": {"buttons": {"front": "copy", "back": "paste"}}}}"#, secondsFromNow: 20)
        XCTAssertEqual(click(back), .commands("paste"))
        XCTAssertNil(store.configError)
    }

    func testNeverReplacesAnOlderCopy() throws {
        try write(syntaxError + "1", secondsFromNow: 10)
        store.enabled = false
        try write(syntaxError + "2", secondsFromNow: 20)
        store.enabled = true
        XCTAssertEqual(text("config.broken.json"), syntaxError + "1")
        XCTAssertEqual(text("config.broken-2.json"), syntaxError + "2")
        store.enabled = false
        XCTAssertNil(text("config.broken-3.json"), "no copy without a mistake")
    }

    func testALinkedFile() throws {
        let real = folder.appending(path: "dotfiles.json")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try syntaxError.write(to: real, atomically: true, encoding: .utf8)
        try FileManager.default.createSymbolicLink(at: file, withDestinationURL: real)
        restart()
        XCTAssertNotNil(store.configError)
        store.enabled = false
        XCTAssertEqual(text("config.broken.json"), syntaxError, "copies the contents, not the link")
        XCTAssertNoThrow(try FileManager.default.destinationOfSymbolicLink(atPath: file.path), "the link stays")
        XCTAssertEqual(text("dotfiles.json"), text("config.json"))
    }

    func testTheSameSettingsAlwaysMakeTheSameFile() throws {
        for button in [9, 5, 7, 6, 8] { _ = click(button) }
        XCTAssertEqual(store.movement("a").extraButtons, [9, 5, 7, 6, 8], "a list, so its order never changes by itself")
    }
}
