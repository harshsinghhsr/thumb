import IOKit.hid

extension Mouse {
    /// What a mouse says about itself in its HID report descriptor.
    /// Known limit: ignores Push and Pop items, which none of the 100+ real descriptors this was tried on rely on.
    struct Traits {
        var buttons = 0
        var wheel = false
        /// Reports movement. Touchscreens and tablets can also claim to be mice, but report positions.
        var moves = false
        /// Has a touch surface or pen. Laptop touchpads report movement too, so `moves` alone is not enough.
        var touch = false
        var isMouse: Bool { moves && !touch }

        init() {}

        init(_ bytes: [UInt8]) {
            var i = 0, page = 0, low = 0
            var usages: [(page: Int, range: ClosedRange<Int>)] = []
            var inMouse: [Bool] = [] // one entry per open collection
            while i < bytes.count {
                let tag = bytes[i], size = [0, 1, 2, 4][Int(tag & 3)]
                guard i + size < bytes.count else { break }
                let value = (0..<size).reduce(0) { $0 | Int(bytes[i + 1 + $1]) << (8 * $1) }
                let usagePage = size == 4 ? value >> 16 : page, usage = value & 0xFFFF
                func has(_ page: Int, _ usage: Int) -> Bool { usages.contains { $0.page == page && $0.range.contains(usage) } }
                switch tag & 0xFC {
                case 0x04: page = value
                case 0x08: usages.append((usagePage, usage...usage))
                case 0x18: low = usage
                case 0x28: usages.append((usagePage, min(low, usage)...usage))
                case 0xA0: // collection; 1 is a top-level "application"
                    let isMouse = has(kHIDPage_GenericDesktop, kHIDUsage_GD_Mouse)
                        || has(kHIDPage_GenericDesktop, kHIDUsage_GD_Pointer)
                    // Digitizer, pen, touch screen, touch pad.
                    if value == 1, [1, 2, 4, 5].contains(where: { has(kHIDPage_Digitizer, $0) }) { touch = true }
                    inMouse.append(value == 1 ? isMouse : inMouse.last ?? false)
                case 0xC0: _ = inMouse.popLast()
                case 0x80 where inMouse.last == true && value & 1 == 0: // input that is not padding
                    buttons = max(buttons, usages.filter { $0.page == kHIDPage_Button }.map(\.range.upperBound).max() ?? 0)
                    wheel = wheel || has(kHIDPage_GenericDesktop, kHIDUsage_GD_Wheel)
                    moves = moves || (value & 4 != 0 && has(kHIDPage_GenericDesktop, kHIDUsage_GD_X))
                default: break
                }
                if tag & 0x0C == 0 { usages = [] } // usages only last until the next main item
                i += 1 + size
            }
        }
    }
}
