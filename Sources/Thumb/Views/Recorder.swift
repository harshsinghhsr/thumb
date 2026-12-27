import SwiftUI

/// Takes the place of a button's setting while it waits for a shortcut.
struct Recorder: View {
    let done: (KeyCombo?) -> Void
    @State private var monitor: Any?

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text("Type a shortcut").font(.system(size: 14, weight: .medium))
                Text("Press Esc to cancel").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Cancel") { done(nil) }.controlSize(.small)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tile(lit: true))
        .onAppear {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                done(KeyCombo(event))
                return nil
            }
        }
        .onDisappear { monitor.map(NSEvent.removeMonitor) }
    }
}
