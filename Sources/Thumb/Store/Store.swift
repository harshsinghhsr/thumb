import AppKit
import Observation

/// The app's state: settings, connected mice and the event tap. Everything here runs on the main thread.
/// Extensions hold the rest: buttons, movement, the event tap and what happens to each event.
///
/// Known limit: the tap shares the main run loop with the UI. If clicks ever lag, give it its own thread.
@Observable
final class Store {
    static let shared = Store(file: Config.defaultFile)

    private(set) var config = Config()
    private(set) var configError: String?
    private(set) var mice: [Mouse] = []
    var selectedID: String?
    var selectedApp: String? { didSet { recording = nil } }
    var holding: Modifiers = [] { didSet { recording = nil } } // the held keys being edited
    var pressed: Set<Int> = []
    var trusted = false
    var tapFailed = false
    var recording: Int?

    let file: URL?
    @ObservationIgnored private var fileDate: Date?
    @ObservationIgnored private var timer: Timer?

    // Used by the extensions.
    @ObservationIgnored var tap: CFMachPort?
    @ObservationIgnored var tapMask: CGEventMask = 0
    @ObservationIgnored var swallowed: Set<Int> = [] // buttons whose press was hidden from other apps
    @ObservationIgnored var swipe: (button: Int, x: Double, y: Double, done: Bool)?
    @ObservationIgnored var repeater: Timer?
    @ObservationIgnored var lastZoom = 0.0
    @ObservationIgnored var steered: Set<String> = [] // mice whose pointer speed Thumb has changed

    // Tests replace these two, so they never press a key or move a real pointer.
    @ObservationIgnored var setPointer: (_ speed: Double, _ accelerates: Bool, _ id: String) -> Void = {
        Pointer.set(speed: $0, accelerates: $1, on: $2)
    }
    @ObservationIgnored var perform: (Action) -> Void = { action in DispatchQueue.main.async { action.run() } }

    init(file: URL?) {
        self.file = file
        reloadIfChanged()
    }

    var enabled: Bool {
        get { config.enabled }
        set { edit { $0.enabled = newValue } }
    }

    var selected: Mouse? { mice.first { $0.id == selectedID } }

    /// The app being edited, or nil for all apps.
    var scope: String? {
        guard let selectedApp, let selectedID, config.mice[selectedID]?.apps[selectedApp] != nil else { return nil }
        return selectedApp
    }

    // MARK: Settings file

    private func dateOnDisk() -> Date? {
        guard let file else { return nil }
        let attributes = try? FileManager.default.attributesOfItem(atPath: file.resolvingSymlinksInPath().path)
        return attributes?[.modificationDate] as? Date
    }

    /// Picks up edits made outside the app. A broken file changes nothing: the last good settings stay active.
    func reloadIfChanged() {
        guard let file, let date = dateOnDisk(), date != fileDate else { return }
        fileDate = date
        do {
            config = try Config.read(file)
            configError = nil
        } catch DecodingError.dataCorrupted(let context) {
            configError = context.debugDescription.trimmingCharacters(in: ["."]) + "."
        } catch {
            configError = error.localizedDescription
        }
    }

    /// Every change goes through here: it reloads, changes and saves.
    func edit(_ change: (inout Config) -> Void) {
        reloadIfChanged() // never write over a change made in an editor a moment ago
        change(&config)
        guard let file else { return }
        do {
            if configError != nil { // the file on disk is someone's half-finished edit: keep a copy
                let copy = file.deletingLastPathComponent().appending(path: "config.broken.json")
                try? FileManager.default.removeItem(at: copy)
                try FileManager.default.copyItem(at: file, to: copy)
            }
            try config.write(file)
            fileDate = dateOnDisk()
            configError = nil
        } catch {
            configError = "Could not save: \(error.localizedDescription)"
        }
    }

    /// Makes sure there is a file to show, then returns it.
    func settingsFile() -> URL? {
        if dateOnDisk() == nil { edit { _ in } }
        return file
    }

    // MARK: Devices

    func start() {
        refresh()
        timer = .scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.refresh() }
    }

    func update(mice found: [Mouse]) {
        guard found != mice else { return }
        let arrived = found.first { mouse in !mice.contains { $0.id == mouse.id } }
        let isFirstScan = mice.isEmpty
        mice = found
        if selected == nil { selectedID = mice.first?.id }
        else if let arrived, !isFirstScan { selectedID = arrived.id } // just plugged in: show that one
    }

    private func refresh() {
        let now = AXIsProcessTrusted()
        if now != trusted { trusted = now }
        update(mice: Mouse.scan())
        reloadIfChanged()
        updateTap()
        updatePointer()
    }

    func requestAccess() {
        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
    }

}
