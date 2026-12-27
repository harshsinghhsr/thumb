import SwiftUI

@main
enum Main {
    static func main() {
        let arguments = CommandLine.arguments
        // scripts/build.sh uses this to draw the icon file.
        if let i = arguments.firstIndex(of: "--icon"), i + 1 < arguments.count {
            return MainActor.assumeIsolated { Logo.writeIcon(to: arguments[i + 1]) }
        }
        ThumbApp.main()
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
        .windowResizability(.contentSize)
        .commands { CommandGroup(replacing: .newItem) {} }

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
