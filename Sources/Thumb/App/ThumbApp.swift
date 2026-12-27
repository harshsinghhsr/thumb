import SwiftUI

@main
enum Main {
    static func main() {
        let arguments = CommandLine.arguments
        // scripts/build.sh uses this to draw the icon file.
        if let i = arguments.firstIndex(of: "--icon"), i + 1 < arguments.count {
            return MainActor.assumeIsolated { Logo.writeIcon(to: arguments[i + 1]) }
        }
        if let running = olderCopy() {
            show(running)
            return
        }
        ThumbApp.main()
    }

    /// Two copies would both answer every click, so the one that started first stays.
    private static func olderCopy() -> NSRunningApplication? {
        guard let id = Bundle.main.bundleIdentifier else { return nil }
        let this = NSRunningApplication.current
        func order(_ app: NSRunningApplication) -> (Date, pid_t) { (app.launchDate ?? .distantPast, app.processIdentifier) }
        return NSRunningApplication.runningApplications(withBundleIdentifier: id)
            .first { $0 != this && !$0.isTerminated && order($0) < (this.launchDate ?? .now, this.processIdentifier) }
    }

    /// Opening an app that is already running asks it to show its window.
    private static func show(_ app: NSRunningApplication) {
        guard let url = app.bundleURL else { return }
        var finished = false
        NSWorkspace.shared.openApplication(at: url, configuration: .init()) { _, _ in
            DispatchQueue.main.async { finished = true }
        }
        let deadline = Date(timeIntervalSinceNow: 5)
        while !finished, Date() < deadline { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)) }
    }
}

struct ThumbApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var store = Store.shared
    @AppStorage("showInMenuBar") private var showInMenuBar = true

    var body: some Scene {
        Window("Thumb", id: "main") {
            ContentView(store: store)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 870, height: 570)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandGroup(after: .appInfo) {
                Button("Check for Updates…") { NSWorkspace.shared.open(AppSettings.latestRelease) }
            }
        }

        MenuBarExtra(isInserted: $showInMenuBar) {
            MenuBarItems(store: store)
        } label: {
            Image(nsImage: Logo.menuBar).accessibilityLabel("Thumb")
        }
    }
}

struct MenuBarItems: View {
    @Bindable var store: Store
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Toggle("Remap buttons", isOn: $store.enabled)
        Button("Open Thumb") {
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
        }
        Divider()
        Button("Quit Thumb") { NSApp.terminate(nil) }
    }
}
