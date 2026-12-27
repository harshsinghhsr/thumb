import AppKit
import IOKit.hid

extension Mouse {
    /// Which mouse produced an event. Accessibility access is enough, no Input Monitoring needed.
    static func sender(of event: CGEvent) -> String? {
        senderID(event).flatMap { service in
            if let known = known[service] { return known }
            known[service] = lookUp(service)
            return known[service]
        }
    }

    // Registry ids are never reused, so this cannot go stale. Scrolling asks many times a second.
    private static var known: [UInt64: String] = [:]

    private static func senderID(_ event: CGEvent) -> UInt64? {
        typealias CopyHID = @convention(c) (CGEvent) -> Unmanaged<CFTypeRef>?
        typealias Sender = @convention(c) (CFTypeRef) -> UInt64
        guard let copy = privateSymbol("CGEventCopyIOHIDEvent"), let sender = privateSymbol("IOHIDEventGetSenderID"),
              let hid = unsafeBitCast(copy, to: CopyHID.self)(event)?.takeRetainedValue() else { return nil }
        return unsafeBitCast(sender, to: Sender.self)(hid)
    }

    private static func lookUp(_ registryID: UInt64) -> String? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IORegistryEntryIDMatching(registryID))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        func number(_ key: String) -> Int? {
            IORegistryEntrySearchCFProperty(service, kIOServicePlane, key as CFString, kCFAllocatorDefault,
                IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents)) as? Int
        }
        guard let vendor = number(kIOHIDVendorIDKey), let product = number(kIOHIDProductIDKey) else { return nil }
        return id(vendor, product)
    }
}
