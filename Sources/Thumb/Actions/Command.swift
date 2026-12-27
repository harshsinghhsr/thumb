import AppKit

/// A ready-made action from the button menus. Its id is what the settings file stores, so never change one.
struct Command: Identifiable {
    enum Kind {
        case key(UInt16, CGEventFlags)
        case dock(String)
        case media(Int)
        case stageManager
        case store // handled by Store, because it depends on the mouse or on how long the button is down
        case nothing
    }

    let id: String, title: String, symbol: String
    let kind: Kind

    init(_ id: String, _ title: String, _ symbol: String, _ kind: Kind) {
        (self.id, self.title, self.symbol, self.kind) = (id, title, symbol, kind)
    }

    func run() {
        switch kind {
        case .key(let code, let flags): KeySender.key(code, flags)
        case .dock(let name): KeySender.dock(name)
        case .media(let key): KeySender.media(key)
        case .stageManager: KeySender.toggleStageManager()
        case .store, .nothing: break
        }
    }

    /// Runs again and again while the button stays down.
    var repeats: Bool { Self.repeating.contains(id) }

    private static let repeating: Set = [
        "undo", "redo", "zoomIn", "zoomOut", "volumeUp", "volumeDown", "brightnessUp", "brightnessDown",
    ]

    // Known limit: key codes are physical QWERTY positions. Dvorak/AZERTY users can record a
    // shortcut instead. UCKeyTranslate could translate them.
    static let groups: [(name: String, commands: [Command])] = [
        ("Windows", [
            .init("stageManager", "Stage Manager", "squares.leading.rectangle", .stageManager),
            .init("missionControl", "Mission Control", "rectangle.3.group", .dock("com.apple.expose.awake")),
            .init("appWindows", "App windows", "macwindow.on.rectangle", .dock("com.apple.expose.front.awake")),
            .init("showDesktop", "Show desktop", "menubar.dock.rectangle", .dock("com.apple.showdesktop.awake")),
            .init("swipe", "Hold and swipe", "arrow.up.and.down.and.arrow.left.and.right", .store),
            .init("previousSpace", "Previous space", "arrow.left.to.line", .key(123, [.maskControl, .maskSecondaryFn, .maskNumericPad])),
            .init("nextSpace", "Next space", "arrow.right.to.line", .key(124, [.maskControl, .maskSecondaryFn, .maskNumericPad])),
        ]),
        ("Editing", [
            .init("copy", "Copy", "doc.on.doc", .key(8, .maskCommand)),
            .init("paste", "Paste", "doc.on.clipboard", .key(9, .maskCommand)),
            .init("cut", "Cut", "scissors", .key(7, .maskCommand)),
            .init("undo", "Undo", "arrow.uturn.backward", .key(6, .maskCommand)),
            .init("redo", "Redo", "arrow.uturn.forward", .key(6, [.maskCommand, .maskShift])),
            .init("selectAll", "Select all", "selection.pin.in.out", .key(0, .maskCommand)),
        ]),
        ("Browsing", [
            .init("back", "Back", "chevron.left", .key(33, .maskCommand)),
            .init("forward", "Forward", "chevron.right", .key(30, .maskCommand)),
            .init("newTab", "New tab", "plus.square.on.square", .key(17, .maskCommand)),
            .init("closeTab", "Close tab", "xmark.square", .key(13, .maskCommand)),
            .init("reopenTab", "Reopen closed tab", "arrow.counterclockwise.square", .key(17, [.maskCommand, .maskShift])),
            .init("reload", "Reload page", "arrow.clockwise", .key(15, .maskCommand)),
            .init("zoomIn", "Zoom in", "plus.magnifyingglass", .key(24, .maskCommand)),
            .init("zoomOut", "Zoom out", "minus.magnifyingglass", .key(27, .maskCommand)),
        ]),
        ("Media", [
            .init("playPause", "Play or pause", "playpause", .media(16)),
            .init("nextTrack", "Next track", "forward.end", .media(17)),
            .init("previousTrack", "Previous track", "backward.end", .media(18)),
            .init("volumeUp", "Volume up", "speaker.wave.3", .media(0)),
            .init("volumeDown", "Volume down", "speaker.wave.1", .media(1)),
            .init("mute", "Mute", "speaker.slash", .media(7)),
        ]),
        ("Pointer", [
            .init("scroll", "Hold and scroll", "arrow.up.and.down.circle", .store),
            .init("pointerSpeed", "Pointer speed", "cursorarrow.motionlines", .store),
            .init("slowPointer", "Slow pointer", "scope", .store),
        ]),
        ("System", [
            .init("screenshot", "Screenshot an area", "camera.viewfinder", .key(21, [.maskCommand, .maskShift])),
            .init("spotlight", "Spotlight", "magnifyingglass", .key(49, .maskCommand)),
            .init("minimise", "Minimise window", "minus.rectangle", .key(46, .maskCommand)),
            .init("brightnessUp", "Brightness up", "sun.max", .media(2)),
            .init("brightnessDown", "Brightness down", "sun.min", .media(3)),
            .init("nothing", "Do nothing", "nosign", .nothing),
            .init("lock", "Lock screen", "lock", .key(12, [.maskCommand, .maskControl])),
        ]),
    ]

    static let byID = Dictionary(uniqueKeysWithValues:
        (groups.flatMap(\.commands) + AppPack.all.flatMap(\.commands)).map { ($0.id, $0) })
}
