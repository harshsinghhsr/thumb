import ServiceManagement
import SwiftUI

/// The General tab: settings for Thumb itself.
struct AppSettings: View {
    @Bindable var store: Store
    @AppStorage("showInMenuBar") private var showInMenuBar = true
    @AppStorage("showInDock") private var showInDock = true
    @State private var login = SMAppService.mainApp.status
    @State private var loginError: String?

    var body: some View {
        VStack(spacing: 12) {
            SettingSwitch("Remap buttons", isOn: $store.enabled)
            SettingSwitch("Open at login", isOn: Binding(
                get: { login == .enabled || login == .requiresApproval }, set: setLogin))
            if let loginError { note(loginError) }
            if login == .requiresApproval {
                note("macOS needs your approval first. Switch Thumb on under Login Items.")
                Button("Open Login Items…") { SMAppService.openSystemSettingsLoginItems() }
                    .controlSize(.small)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            SettingSwitch("Show in menu bar", isOn: $showInMenuBar)
            SettingSwitch("Show in Dock", isOn: $showInDock)
                .help("Off: Thumb leaves the Dock when you close this window. Your buttons keep working either way.")
            if !showInMenuBar, !showInDock {
                note("Close this window and Thumb keeps working, out of sight. Open Thumb again to come back here.")
            }
            link("Show settings file", action: showFile)
            link("Check for updates", detail: Self.version) { NSWorkspace.shared.open(Self.latestRelease) }
                .help("Opens the download page in your browser. Thumb itself never goes online.")
        }
        // It can also be changed in System Settings, so look again on returning to Thumb.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            login = SMAppService.mainApp.status
        }
    }

    private static let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    static let latestRelease = URL(string: "https://github.com/harshsinghhsr/thumb/releases/latest")!

    private func link(_ title: String, detail: String = "", action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                Spacer()
                Text(detail).monospacedDigit().foregroundStyle(.secondary)
                Image(systemName: "arrow.up.forward").font(.callout).foregroundStyle(.secondary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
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
        login = SMAppService.mainApp.status
    }
}
