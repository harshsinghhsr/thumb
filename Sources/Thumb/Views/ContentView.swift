import SwiftUI

struct ContentView: View {
    @Bindable var store: Store

    var body: some View {
        HStack(spacing: 0) {
            Stage(store: store)
                .frame(width: 600)
                .frame(maxHeight: .infinity)
                .background(Color.stage)
            SidePanel(store: store)
                .frame(width: 270)
        }
        .ignoresSafeArea() // fills the title bar area too, about 30 points on top of the height below
        .frame(width: 870, height: 570)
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
            NSApp.setActivationPolicy(.accessory) // window closed: leave the Dock, keep working
        }
    }
}
