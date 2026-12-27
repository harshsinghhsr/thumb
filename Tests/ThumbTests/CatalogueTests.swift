import AppKit
import XCTest
@testable import Thumb

/// Catches typos in the lists of commands and presets.
final class CatalogueTests: XCTestCase {
    func testPresetsUseRealCommands() {
        for preset in Preset.all + AppPack.all.flatMap(\.presets) {
            XCTAssertNotNil(Command.byID[preset.front], preset.title)
            XCTAssertNotNil(Command.byID[preset.back], preset.title)
        }
    }

    func testEveryAppIsListedOnceAndHasPresets() {
        let apps = AppPack.all.flatMap(\.apps)
        XCTAssertEqual(Set(apps).count, apps.count)
        for pack in AppPack.all { XCTAssertFalse(pack.presets.isEmpty, pack.apps[0]) }
    }

    func testEveryIconExists() {
        for command in Command.byID.values {
            XCTAssertNotNil(NSImage(systemSymbolName: command.symbol, accessibilityDescription: nil), command.symbol)
        }
    }

    func testReadsShortcuts() {
        func parsed(_ keys: String) -> (code: UInt16, flags: CGEventFlags)? {
            guard case .key(let code, let flags)? = AppPack.parse(keys) else { return nil }
            return (code, flags)
        }
        XCTAssertEqual(parsed("⇧⌘A")?.code, 0)
        XCTAssertEqual(parsed("⇧⌘A")?.flags, [.maskCommand, .maskShift])
        XCTAssertEqual(parsed("]")?.code, 30)
        XCTAssertEqual(parsed("]")?.flags, [])
        XCTAssertEqual(parsed("F12")?.flags, .maskSecondaryFn)
        XCTAssertNil(parsed("⌘§"))
    }
}
