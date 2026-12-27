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

    /// Changes only what differs, and returns false if macOS refused.
    @discardableResult static func set(speed: Double, accelerates: Bool, on id: String) -> Bool {
        // The public client can only read some of these values, so this needs the full, private one.
        typealias Create = @convention(c) (CFAllocator?) -> Unmanaged<IOHIDEventSystemClient>?
        guard let symbol = privateSymbol("IOHIDEventSystemClientCreate"),
              let client = unsafeBitCast(symbol, to: Create.self)(kCFAllocatorDefault)?.takeRetainedValue()
        else { return false }
        let straight = accelerates ? 0 : 1, fixed = Int(speed * 65536)
        var worked = true
        for service in IOHIDEventSystemClientCopyServices(client) as? [IOHIDServiceClient] ?? [] {
            func read(_ key: String) -> Int? { IOHIDServiceClientCopyProperty(service, key as CFString) as? Int }
            func write(_ key: String, _ value: Int) {
                worked = IOHIDServiceClientSetProperty(service, key as CFString, value as CFNumber) && worked
            }
            guard let vendor = read(kIOHIDVendorIDKey), let product = read(kIOHIDProductIDKey), Mouse.id(vendor, product) == id,
                  IOHIDServiceClientConformsTo(service, UInt32(kHIDPage_GenericDesktop), UInt32(kHIDUsage_GD_Mouse)) != 0
            else { continue }
            let switching = read("HIDUseLinearScalingMouseAcceleration") ?? 0 != straight
            if switching { write("HIDUseLinearScalingMouseAcceleration", straight) }
            if switching || read(kIOHIDMouseAccelerationTypeKey) != fixed { write(kIOHIDMouseAccelerationTypeKey, fixed) }
        }
        return worked
    }
}
