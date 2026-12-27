import SwiftUI

struct ContentView: View {
    @Bindable var store: Store
    @AppStorage("showInDock") private var showInDock = true

    var body: some View {
        HStack(spacing: 0) {
            GeometryReader { space in
                // The mouse and its buttons are laid out on 600 x 600 points, and grow with the window.
                let scale = max(1, min(space.size.width / 600, space.size.height / 600, 1.6))
                Stage(store: store)
                    .frame(width: 600, height: 600)
                    .scaleEffect(scale)
                    .frame(width: space.size.width, height: space.size.height)
            }
            .background(Color.stage)
            SidePanel(store: store)
                .frame(width: 270)
        }
        .ignoresSafeArea() // fills the title bar area too, about 30 points on top of the height below
        .frame(minWidth: 870, maxWidth: .infinity, minHeight: 570, maxHeight: .infinity)
        .tint(.signal)
        .onAppear {
            NSApp.setActivationPolicy(.regular)
            // Come to the desktop space in use, instead of switching away from it.
            DispatchQueue.main.async {
                for window in NSApp.windows where window.canBecomeMain { window.collectionBehavior.insert(.moveToActiveSpace) }
            }
        }
        .onDisappear {
            store.recording = nil
            if !showInDock { NSApp.setActivationPolicy(.accessory) } // window closed: leave the Dock, keep working
        }
    }
}
