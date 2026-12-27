import CoreGraphics
import XCTest
@testable import Thumb

final class MovementTests: StoreTestCase {
    private struct Turn {
        let before: [Double], after: [Double], zoomed: Bool
        var unchanged: Bool { before == after && !zoomed }
    }

    /// Sends a made-up scroll event through the store. Values are lines, points and exact lines, each as y then x.
    private func turn(
        _ y: Int32, _ x: Int32 = 0, from sender: String? = "a", trackpad: Bool = false, flags: CGEventFlags = []
    ) -> Turn {
        let fields: [CGEventField] = [
            .scrollWheelEventDeltaAxis1, .scrollWheelEventDeltaAxis2,
            .scrollWheelEventPointDeltaAxis1, .scrollWheelEventPointDeltaAxis2,
            .scrollWheelEventFixedPtDeltaAxis1, .scrollWheelEventFixedPtDeltaAxis2,
        ]
        let event = CGEvent(scrollWheelEvent2Source: nil, units: trackpad ? .pixel : .line,
                            wheelCount: 2, wheel1: y, wheel2: x, wheel3: 0)!
        event.setIntegerValueField(.scrollWheelEventIsContinuous, value: trackpad ? 1 : 0)
        event.flags = flags
        let before = fields.map(event.getDoubleValueField)
        let zoomed = store.scroll(event, from: sender)
        return Turn(before: before, after: fields.map(event.getDoubleValueField), zoomed: zoomed)
    }

    // MARK: Scrolling

    func testLeavesScrollingAloneByDefault() {
        XCTAssertTrue(turn(3, -2).unchanged)
    }

    func testReversesOnlyTheChosenMouse() {
        store.setMovement(on: "a") { $0.reverseScroll = true }
        let spin = turn(3, -2)
        XCTAssertEqual(spin.before[0], 3)
        XCTAssertEqual(spin.after, spin.before.map { -$0 }, "flips direction, keeps speed")
        XCTAssertEqual(turn(3, from: nil).after[0], -3, "an unnamed wheel counts as the selected mouse")
        XCTAssertTrue(turn(3, from: "b").unchanged)
        XCTAssertTrue(turn(30, from: "trackpad", trackpad: true).unchanged)
        XCTAssertTrue(turn(30, from: nil, trackpad: true).unchanged)
    }

    func testScrollSpeed() {
        store.setMovement(on: "a") { $0.scrollSpeed = 2 }
        let spin = turn(3, -2)
        for (before, after) in zip(spin.before, spin.after) { XCTAssertEqual(after, before * 2, accuracy: 0.01) }

        store.setMovement(on: "a") { $0.scrollSpeed = 0.25 }
        XCTAssertEqual(turn(1).after[0], 1, "slow scrolling never drops a step")
        XCTAssertEqual(turn(-1).after[0], -1)
        XCTAssertEqual(turn(0, 1).after[0], 0)
    }

    func testSlowSmoothScrollingAddsUp() {
        store.setMovement(on: "a") { $0.scrollSpeed = 0.25 }
        func pixels(_ values: [Int32]) -> [Double] { values.map { turn($0, trackpad: true).after[2] } }
        XCTAssertEqual(pixels([1, 1, 1, 1, 1, 1, 1, 1]), [0, 0, 0, 1, 0, 0, 0, 1], "gentle movement is slowed too")
        XCTAssertEqual(pixels([40, -40]), [10, -10])
        XCTAssertEqual(pixels([3, -1, -1, -1, -1]), [0, 0, 0, 0, -1], "turning around starts afresh")
        XCTAssertEqual(pixels([0]), [0])
    }

    func testWithoutAccelerationEveryStepIsEqual() {
        store.setMovement(on: "a") { $0.scrollAcceleration = false }
        XCTAssertEqual(turn(1).after, turn(12).after)
        XCTAssertEqual(turn(-9).after[0], -3)
    }

    func testCommandAndWheelZooms() {
        store.setMovement(on: "a") { $0.zoomWithCommand = true }
        XCTAssertTrue(turn(1, flags: .maskCommand).zoomed)
        XCTAssertTrue(turn(1, flags: .maskCommand).zoomed)
        XCTAssertEqual(performed, .commands("zoomIn"), "once per burst")
        XCTAssertTrue(turn(1).unchanged)
        XCTAssertTrue(turn(1, flags: [.maskCommand, .maskShift]).unchanged)
    }

    // MARK: Pointer

    private var systemPointer: String { "a \(Pointer.system.speed) \(Pointer.system.accelerates)" }

    func testLeavesThePointerAloneByDefault() {
        store.setMovement(on: "a") { $0.scrollSpeed = 2 }
        XCTAssertEqual(pointerChanges, [])
    }

    func testResetReturnsToSystemSettingsOnce() {
        store.setMovement(on: "a") { ($0.pointerSpeed, $0.pointerAcceleration) = (5, false) }
        XCTAssertEqual(pointerChanges, ["a 5.0 false"])
        store.resetMovement(on: "a")
        store.resetMovement(on: "a")
        XCTAssertEqual(pointerChanges, ["a 5.0 false", systemPointer])
        XCTAssertFalse(store.movement("a").changesWheel)
    }

    func testQuittingRestoresThePointer() {
        store.setMovement(on: "a") { $0.pointerSpeed = 5 }
        store.releasePointer()
        XCTAssertEqual(pointerChanges.last, systemPointer)
    }

    // MARK: Pointer speed from a button

    func testChangingThePointerSpeedFromAButton() {
        set("pointerSpeed", for: front)
        for speed in [" x2.0", " x0.5", ""] {
            XCTAssertTrue(store.handle(front, down: true, from: "a"))
            XCTAssertTrue(store.handle(front, down: false, from: "a"))
            XCTAssertEqual(pointerChanges.last, systemPointer + speed)
        }
        XCTAssertFalse(pointerChanges.contains { !$0.hasPrefix("a ") }, "other mice keep their speed")
        XCTAssertNil(store.config.mice["a"]?.pointerSpeed, "nothing is saved")
    }

    func testSlowPointerLastsAsLongAsTheButton() {
        set("slowPointer", for: front)
        _ = store.handle(front, down: true, from: "a")
        XCTAssertEqual(pointerChanges.last, systemPointer + " x0.35")
        _ = store.handle(back, down: true, from: "a")
        _ = store.handle(back, down: false, from: "a")
        XCTAssertEqual(pointerChanges.last, systemPointer + " x0.35", "another button changes nothing")
        _ = store.handle(front, down: false, from: "a")
        XCTAssertEqual(pointerChanges.last, systemPointer)
    }

    func testNothingLeavesThePointerSlow() {
        set("slowPointer", for: front)
        _ = store.handle(front, down: true, from: "a")
        store.releasePointer()
        XCTAssertEqual(pointerChanges.last, systemPointer, "quitting")

        set("pointerSpeed", for: back)
        _ = store.handle(front, down: false, from: "a")
        _ = store.handle(back, down: true, from: "a")
        store.resetMovement(on: "a")
        XCTAssertEqual(pointerChanges.last, systemPointer, "Reset to Mac settings")
        XCTAssertEqual(store.pointerStep("a"), 1)

        _ = store.handle(back, down: true, from: "a")
        store.enabled = false
        store.updatePointer()
        XCTAssertEqual(pointerChanges.last, systemPointer, "switching Thumb off")
    }
}
