import ServiceManagement
import SwiftUI

/// Settings for Thumb itself, below both tabs.
struct AppSettings: View {
    @Bindable var store: Store
    @AppStorage("showInMenuBar") private var showInMenuBar = true
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        VStack(spacing: 12) {
            SettingSwitch("Remap buttons", isOn: $store.enabled)
            SettingSwitch("Open at login", isOn: Binding(get: { opensAtLogin }, set: setLogin))
            if let loginError { note(loginError) }
            SettingSwitch("Show in menu bar", isOn: $showInMenuBar)
                .help("Off: close this window and Thumb runs with nothing on screen.")
            if !showInMenuBar {
                note("Close this window and Thumb keeps working, out of sight. Open Thumb again to come back here.")
            }
            Button(action: showFile) {
                HStack {
                    Text("Show settings file")
                    Spacer()
                    Image(systemName: "arrow.up.forward").font(.callout).foregroundStyle(.secondary)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func showFile() {
        if let file = store.settingsFile() { NSWorkspace.shared.activateFileViewerSelecting([file]) }
    }

    private func setLogin(_ on: Bool) {
        loginError = nil
        do { try on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister() }
        catch { loginError = "macOS refused: \(error.localizedDescription)" }
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }
}
