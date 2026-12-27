import XCTest
@testable import Thumb

final class MouseTests: XCTestCase {
    /// Builds a small HID report descriptor, the way a real device describes itself.
    private func descriptor(usage: UInt8 = 2, buttons: UInt8, movesRelatively: Bool = true, wheel: Bool) -> [UInt8] {
        [0x05, 0x01, 0x09, usage, 0xA1, 0x01, 0x09, 0x01, 0xA1, 0x00] // a device with one group of controls
            + [0x05, 0x09, 0x19, 0x01, 0x29, buttons, 0x81, 0x02, 0x81, 0x03] // buttons, then padding
            + [0x05, 0x01, 0x09, 0x30, 0x09, 0x31, 0x81, movesRelatively ? 6 : 2] // X and Y
            + (wheel ? [0x09, 0x38, 0x81, 0x06] : [])
            + [0xC0, 0xC0]
    }

    func testReadsButtonsAndWheel() {
        let mouse = Mouse.Traits(descriptor(buttons: 5, wheel: true))
        XCTAssertTrue(mouse.isMouse)
        XCTAssertEqual(mouse.buttons, 5)
        XCTAssertTrue(mouse.wheel)

        let noWheel = Mouse.Traits(descriptor(buttons: 2, wheel: false))
        XCTAssertTrue(noWheel.isMouse)
        XCTAssertEqual(noWheel.buttons, 2)
        XCTAssertFalse(noWheel.wheel)
    }

    func testSeesThroughTouchDevicesThatClaimToBeMice() {
        XCTAssertFalse(Mouse.Traits(descriptor(buttons: 2, movesRelatively: false, wheel: false)).isMouse, "touchscreen")
        let touchpad: [UInt8] = [0x05, 0x0D, 0x09, 0x05, 0xA1, 0x01, 0xC0]
        XCTAssertFalse(Mouse.Traits(descriptor(buttons: 2, wheel: false) + touchpad).isMouse, "touchpad")
    }

    func testIgnoresButtonsOfOtherControlsInTheSameDevice() {
        let gamepad = descriptor(usage: 5, buttons: 12, movesRelatively: false, wheel: false)
        let combined = Mouse.Traits(descriptor(buttons: 3, wheel: true) + gamepad)
        XCTAssertTrue(combined.isMouse)
        XCTAssertEqual(combined.buttons, 3)
    }

    func testSurvivesATruncatedDescriptor() {
        XCTAssertEqual(Mouse.Traits([0x05]).buttons, 0)
        let full = descriptor(buttons: 5, wheel: true)
        for length in 0..<full.count { _ = Mouse.Traits(Array(full.prefix(length))) }
    }

    func testNames() {
        XCTAssertEqual(Mouse.displayName("Travel Mouse 2 ", maker: nil, vendorID: 1), "Travel Mouse 2")
        XCTAssertEqual(Mouse.displayName("USB Receiver", maker: "Maker", vendorID: 1), "Maker mouse (USB receiver)")
        XCTAssertEqual(Mouse.displayName("USB OPTICAL MOUSE", maker: "Maker", vendorID: 1), "Maker mouse")
        XCTAssertEqual(Mouse.displayName("", maker: nil, vendorID: 1), "Mouse")
    }

    func testScanningDoesNotCrash() {
        for mouse in Mouse.scan() { XCTAssertFalse(mouse.name.isEmpty) }
    }
}
