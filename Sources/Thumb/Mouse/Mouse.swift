import AppKit
import IOKit.hid

struct Mouse: Identifiable, Hashable {
    let id: String // "vendor:product" in hex, so settings follow the model across reconnects
    let name: String
    let buttons: Int // as announced, 0 if unknown
    var hasWheel = true
    var connection = ""

    static func id(_ vendor: Int, _ product: Int) -> String { String(format: "%04x:%04x", vendor, product) }

    /// Every connected mouse, leaving out trackpads, touchscreens and software-only devices.
    static func scan() -> [Mouse] {
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerSetDeviceMatchingMultiple(manager, [kHIDUsage_GD_Mouse, kHIDUsage_GD_Pointer].map {
            [kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop, kIOHIDDeviceUsageKey: $0]
        } as CFArray)
        var found: [String: Mouse] = [:]
        for device in IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice> ?? [] {
            func property<T>(_ key: String) -> T? { IOHIDDeviceGetProperty(device, key as CFString) as? T }
            let product: String = property(kIOHIDProductKey) ?? ""
            let transport: String = property(kIOHIDTransportKey) ?? ""
            guard property("Built-In") != true, transport != "Virtual",
                  !product.localizedCaseInsensitiveContains("trackpad"),
                  let vendorID: Int = property(kIOHIDVendorIDKey), let productID: Int = property(kIOHIDProductIDKey)
            else { continue }
            let descriptor: Data? = property(kIOHIDReportDescriptorKey)
            let traits = descriptor.map { Traits([UInt8]($0)) } ?? Traits()
            guard descriptor == nil || traits.isMouse else { continue }
            let id = id(vendorID, productID)
            // One receiver can show up as several devices: keep the one with the most buttons.
            if (found[id]?.buttons ?? -1) < traits.buttons {
                found[id] = Mouse(id: id, name: displayName(product, maker: property(kIOHIDManufacturerKey), vendorID: vendorID),
                                  buttons: traits.buttons, hasWheel: traits.wheel || descriptor == nil,
                                  connection: transport.contains("Bluetooth") ? "Bluetooth" : transport)
            }
        }
        // Some keyboards also announce a mouse, so list those last.
        func rank(_ mouse: Mouse) -> Int { mouse.name.localizedCaseInsensitiveContains("keyboard") ? 1 : 0 }
        return found.values.sorted { (rank($0), $0.name, $0.id) < (rank($1), $1.name, $1.id) }
    }

    /// The device's own name, unless it is something like "USB Receiver" that says nothing about the mouse.
    static func displayName(_ product: String, maker: String?, vendorID: Int) -> String {
        let name = product.trimmingCharacters(in: .whitespaces)
        let filler: Set = ["usb", "wireless", "optical", "mouse", "receiver", "dongle", "device",
                           "2.4g", "2.4ghz", "hid", "gaming", "bluetooth"]
        guard name.lowercased().split(separator: " ").allSatisfy({ filler.contains(String($0)) }) else { return name }
        let makers = [0x046D: "Logitech", 0x045E: "Microsoft", 0x17EF: "Lenovo", 0x1532: "Razer", 0x413C: "Dell",
                      0x03F0: "HP", 0x1038: "SteelSeries", 0x1B1C: "Corsair", 0x0B05: "ASUS", 0x2717: "Xiaomi", 0x24AE: "Rapoo"]
        let maker = makers[vendorID] ?? maker?.trimmingCharacters(in: .whitespaces) ?? ""
        let isReceiver = ["receiver", "dongle"].contains { name.localizedCaseInsensitiveContains($0) }
        let kind = isReceiver ? " (USB receiver)" : ""
        return (maker.isEmpty ? "Mouse" : maker + " mouse") + kind
    }
}
