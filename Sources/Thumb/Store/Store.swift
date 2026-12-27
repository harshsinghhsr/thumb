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
    var configNotice: String? // good news about the file, until it is dismissed
    private(set) var mice: [Mouse] = []
    var selectedID: String?
    var selectedApp: String? { didSet { recording = nil } }
    var holding: Modifiers = [] { didSet { recording = nil } } // the held keys being edited
    var pressed: Set<Press> = []
    var trusted = false
    var tapFailed = false
    var recording: Int?

    let file: URL?
    @ObservationIgnored private var fileDate: Date?
    @ObservationIgnored private var hasSettings = false // a file has been read, or written, since Thumb started
    /// The file on disk holds something Thumb could not read, so saving over it would lose that.
    @ObservationIgnored private(set) var fileIsBroken = false
    @ObservationIgnored private var timer: Timer?

    // Used by the extensions.
    @ObservationIgnored var tap: CFMachPort?
    @ObservationIgnored var tapMask: CGEventMask = 0
    var pointerSteps: [String: Int] = [:] // by mouse, forgotten when Thumb quits
    @ObservationIgnored var slowing: Press? // a "Slow pointer" button that is down
    @ObservationIgnored var swallowed: Set<Press> = [] // buttons whose press was hidden from other apps
    @ObservationIgnored var swipe: (press: Press, x: Double, y: Double, done: Bool)?
    @ObservationIgnored var scrolling: (press: Press, pointer: CGPoint, x: Double, y: Double, moved: Bool)?
    @ObservationIgnored var released: [Press: Double] = [:] // when each button last came up
    @ObservationIgnored var bounced: Set<Press> = [] // presses hidden because a worn switch made them up
    @ObservationIgnored var repeater: (press: Press, timer: Timer)?
    @ObservationIgnored var lastZoom = 0.0
    @ObservationIgnored var scrollCarry = Wheel.Carry()
    @ObservationIgnored var steered: Set<String> = [] // mice whose pointer speed Thumb has changed

    // Tests replace these, so they never catch a real click, move a real pointer or press a key.
    @ObservationIgnored var createTap: (Store, CGEventMask) -> CFMachPort? = Store.eventTap
    @ObservationIgnored var setPointer: (_ speed: Double, _ accelerates: Bool, _ factor: Double, _ id: String) -> Void = {
        Pointer.set(speed: $0, accelerates: $1, factor: $2, on: $3)
    }
    @ObservationIgnored var sendClick: (_ button: Int) -> Void = { KeySender.click($0) }
    @ObservationIgnored var sendScroll: (_ x: Int32, _ y: Int32, _ pointer: CGPoint) -> Void = {
        KeySender.scroll(x: $0, y: $1, pointer: $2)
    }
    @ObservationIgnored var perform: (Action) -> Void = { action in DispatchQueue.main.async { action.run() } }

    init(file: URL?) {
        self.file = file
        reloadIfChanged()
    }

    /// A button that is down, and the mouse it is on.
    struct Press: Hashable {
        let button: Int, mouse: String?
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

    /// Picks up edits made outside the app. After a mistake in the file, the last good settings stay active.
    /// If the mistake was there when Thumb started, there are none, so it uses whatever it can read.
    func reloadIfChanged() {
        guard let file, let date = dateOnDisk(), date != fileDate else { return }
        fileDate = date
        do {
            let (read, problems) = try Config.read(file)
            fileIsBroken = !problems.isEmpty
            configError = problems.first.map {
                "Settings file problem: \($0). "
                    + (hasSettings ? "Your last working settings are still on." : "Your other settings are on.")
            }
            if problems.isEmpty || !hasSettings { config = read }
            hasSettings = true
            if problems.isEmpty { configNotice = nil }
        } catch {
            fileIsBroken = true
            var reason = error.localizedDescription
            if case DecodingError.dataCorrupted(let context) = error { reason = context.debugDescription }
            configError = "Settings file problem: \(reason.trimmingCharacters(in: ["."])). "
                + (hasSettings ? "Your last working settings are still on." : "Thumb cannot read your settings until it is fixed.")
        }
    }

    /// Every change goes through here: it reloads, changes, saves and applies.
    func edit(_ change: (inout Config) -> Void) {
        reloadIfChanged() // never write over a change made in an editor a moment ago
        change(&config)
        guard let file else { return }
        do {
            if fileIsBroken { // keep a copy, or nothing is saved
                let copy = unusedCopy(of: file)
                // The file itself, not a symbolic link to it: that would point at what is about to be replaced.
                try FileManager.default.copyItem(at: file.resolvingSymlinksInPath(), to: copy)
                configNotice = "Saved. The file with the mistake was kept as \(copy.lastPathComponent)."
            }
            try config.write(file)
            fileDate = dateOnDisk()
            (fileIsBroken, hasSettings, configError) = (false, true, nil)
        } catch {
            configError = "Could not save: \(error.localizedDescription)"
        }
        updateTap()
    }

    /// config.broken.json, then config.broken-2.json and so on. Never replaces an older copy.
    private func unusedCopy(of file: URL) -> URL {
        let folder = file.deletingLastPathComponent()
        var copy = folder.appending(path: "config.broken.json"), number = 2
        while FileManager.default.fileExists(atPath: copy.path) {
            copy = folder.appending(path: "config.broken-\(number).json")
            number += 1
        }
        return copy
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
        // The release will never come from a mouse that has gone.
        for mouse in mice where !found.contains(where: { $0.id == mouse.id }) { forgetPresses { $0.mouse == mouse.id } }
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
