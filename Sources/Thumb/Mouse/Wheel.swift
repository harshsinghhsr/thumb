import CoreGraphics

enum Wheel {
    /// Scales a scroll event in place. A negative factor also turns it around.
    /// `steady` ignores how fast the wheel turned: every step moves the same distance.
    static func adjust(_ event: CGEvent, by factor: Double, steady: Bool = false) {
        let whole: [CGEventField] = [
            .scrollWheelEventDeltaAxis1, .scrollWheelEventDeltaAxis2,
            .scrollWheelEventPointDeltaAxis1, .scrollWheelEventPointDeltaAxis2,
        ]
        let precise: [CGEventField] = [.scrollWheelEventFixedPtDeltaAxis1, .scrollWheelEventFixedPtDeltaAxis2]
        // Read everything first: setting a line delta makes macOS recalculate the other two kinds.
        var wholeValues = whole.map { Double(event.getIntegerValueField($0)) }, preciseValues = precise.map(event.getDoubleValueField)
        if steady {
            for axis in 0...1 {
                let direction = Double((wholeValues[axis] != 0 ? wholeValues[axis] : preciseValues[axis]).signum)
                (wholeValues[axis], wholeValues[axis + 2], preciseValues[axis]) = (3 * direction, 30 * direction, 3 * direction)
            }
        }
        for (field, value) in zip(whole, wholeValues) {
            let scaled = value * factor
            // Never round a small step down to nothing.
            event.setIntegerValueField(field, value: value == 0 ? 0 : Int64(scaled.signum * max(1, abs(scaled).rounded())))
        }
        for (field, value) in zip(precise, preciseValues) { event.setDoubleValueField(field, value: value * factor) }
    }
}

private extension Double {
    var signum: Double { self > 0 ? 1 : self < 0 ? -1 : 0 }
}
