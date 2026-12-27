import SwiftUI

/// Shown until macOS lets Thumb see clicks.
struct AccessBanner: View {
    let store: Store

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.tapFailed ? "Thumb could not start" : "Thumb needs Accessibility access").fontWeight(.medium)
                Text(store.tapFailed ? "Press ⌘Q to quit Thumb, then open it again."
                                     : "macOS asks for this before any app can change what a click does.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if !store.tapFailed {
                Button("Allow…") { store.requestAccess() }.controlSize(.large)
            }
        }
        .padding(.horizontal, 14)
        .frame(width: 544, height: 54)
        .background(Tile())
    }
}
