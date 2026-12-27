import Foundation
import IOKit.hidsystem

/// Sets how fast one mouse moves the pointer, leaving the trackpad and other mice alone.
/// macOS forgets these values when the mouse reconnects, so Store checks them every few seconds.
enum Pointer {
    static let range = 0.0...20.0 // the slider in System Settings stops at 3

    /// What System Settings asks for: used when Thumb has no setting of its own.
    static var system: (speed: Double, accelerates: Bool) {
        func global(_ key: String) -> Any? { CFPreferencesCopyAppValue(key as CFString, kCFPreferencesAnyApplication) }
        return (global("com.apple.mouse.scaling") as? Double ?? 0.6875, !(global("com.apple.mouse.linear") as? Bool ?? false))
    }

    /// How finely each mouse said it measures movement, before Thumb changed that.
    private static var ownResolution: [String: Int] = [:]

    /// Changes only what differs, and returns false if macOS refused.
    /// `factor` does what a DPI button does: 2 moves the pointer twice as far.
    @discardableResult static func set(speed: Double, accelerates: Bool, factor: Double = 1, on id: String) -> Bool {
        // The public client can only read some of these values, so this needs the full, private one.
        typealias Create = @convention(c) (CFAllocator?) -> Unmanaged<IOHIDEventSystemClient>?
        guard let symbol = privateSymbol("IOHIDEventSystemClientCreate"),
              let client = unsafeBitCast(symbol, to: Create.self)(kCFAllocatorDefault)?.takeRetainedValue()
        else { return false }
        // Without acceleration macOS ignores the resolution, and the speed itself is the factor.
        let straight = accelerates ? 0 : 1, fixed = Int(speed * (accelerates ? 1 : factor) * 65536)
        var worked = true
        defer { withExtendedLifetime(client) {} } // the services stop working without it
        for service in IOHIDEventSystemClientCopyServices(client) as? [IOHIDServiceClient] ?? [] {
            func read(_ key: String) -> Int? { IOHIDServiceClientCopyProperty(service, key as CFString) as? Int }
            func write(_ key: String, _ value: Int) {
                worked = IOHIDServiceClientSetProperty(service, key as CFString, value as CFNumber) && worked
            }
            guard let vendor = read(kIOHIDVendorIDKey), let product = read(kIOHIDProductIDKey), Mouse.id(vendor, product) == id,
                  IOHIDServiceClientConformsTo(service, UInt32(kHIDPage_GenericDesktop), UInt32(kHIDUsage_GD_Mouse)) != 0
            else { continue }
            let current = read(kIOHIDPointerResolutionKey) ?? 400 * 65536 // what macOS assumes
            let own = ownResolution[id] ?? current
            ownResolution[id] = own
            let resolution = accelerates ? Int(Double(own) / factor) : own
            let switching = read("HIDUseLinearScalingMouseAcceleration") ?? 0 != straight || current != resolution
            if switching {
                write(kIOHIDPointerResolutionKey, resolution)
                write("HIDUseLinearScalingMouseAcceleration", straight)
            }
            // Written last, because this is what makes macOS use the other two.
            if switching || read(kIOHIDMouseAccelerationTypeKey) != fixed { write(kIOHIDMouseAccelerationTypeKey, fixed) }
        }
        return worked
    }
}
