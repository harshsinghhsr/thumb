import AppKit
import UniformTypeIdentifiers

/// Name and icon for a bundle id, falling back to the id itself if the app is gone.
struct AppInfo {
    let name: String, icon: NSImage

    init(_ bundleID: String) {
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
        name = url.map { FileManager.default.displayName(atPath: $0.path).replacingOccurrences(of: ".app", with: "") } ?? bundleID
        icon = url.map { NSWorkspace.shared.icon(forFile: $0.path) } ?? NSWorkspace.shared.icon(for: .application)
        icon.size = NSSize(width: 18, height: 18)
    }
}

func pickApp() -> URL? {
    let panel = NSOpenPanel()
    panel.directoryURL = URL(fileURLWithPath: "/Applications")
    panel.allowedContentTypes = [.application]
    panel.prompt = "Choose"
    return panel.runModal() == .OK ? panel.url : nil
}
