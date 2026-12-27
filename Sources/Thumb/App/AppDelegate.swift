import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Store.shared.start()
        // Opened by macOS at login: start working without popping up a window.
        let event = NSAppleEventManager.shared().currentAppleEvent
        if event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem {
            DispatchQueue.main.async { NSApp.windows.filter(\.canBecomeMain).forEach { $0.close() } }
        }
    }

    func applicationWillTerminate(_ notification: Notification) { Store.shared.releasePointer() }

    /// Opening Thumb while it runs. macOS brings back a closed or minimised window by itself, but not one
    /// left on another desktop space.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        for window in sender.windows where window.canBecomeMain && window.isVisible { window.makeKeyAndOrderFront(nil) }
        return true
    }

    // Closing the window keeps remapping alive, with or without the menu bar icon.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}
