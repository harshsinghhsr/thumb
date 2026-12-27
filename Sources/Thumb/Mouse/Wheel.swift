import CoreGraphics

enum Wheel {
    /// Parts of a step too small to send yet, kept until they add up. Same order as the fields below.
    typealias Carry = [Double]

    /// Scales a scroll event in place. A negative factor also turns it around.
    /// `steady` ignores how fast the wheel turned: every step moves the same distance.
    static func adjust(_ event: CGEvent, by factor: Double, steady: Bool = false, carry: inout Carry) {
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
        let isSmooth = event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0
        if carry.count != whole.count { carry = whole.map { _ in 0 } }
        for (index, (field, value)) in zip(whole, wholeValues).enumerated() {
            var scaled = value * factor
            if isSmooth {
                if carry[index] * scaled > 0 { scaled += carry[index] } // starts afresh after turning around
                carry[index] = scaled - scaled.rounded(.towardZero)
                scaled.round(.towardZero)
            } else if value != 0 {
                scaled = scaled.signum * max(1, abs(scaled).rounded()) // every click of a stepped wheel does something
            }
            event.setIntegerValueField(field, value: Int64(scaled))
        }
        for (field, value) in zip(precise, preciseValues) { event.setDoubleValueField(field, value: value * factor) }
    }
}

private extension Double {
    var signum: Double { self > 0 ? 1 : self < 0 ? -1 : 0 }
}
