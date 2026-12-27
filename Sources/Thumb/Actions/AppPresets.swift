import AppKit

/// Ready-made buttons for popular apps, using each app's own default shortcuts.
///
/// To add an app: find its bundle id with `osascript -e 'id of app "Name"'`, list the shortcuts as
/// commands, then pair them up as presets. Only use shortcuts confirmed by the app's maker or found
/// in the app itself. This is the only file that should name particular apps.
struct AppPack {
    let apps: [String] // bundle ids
    let commands: [Command]
    let presets: [Preset] // the first one is applied when the app is added

    static func pack(for app: String?) -> AppPack? { all.first { pack in app.map(pack.apps.contains) ?? false } }

    /// "⇧⌘A" to a key press. nil if a character is not known.
    static func parse(_ keys: String) -> Command.Kind? {
        let codes: [String: UInt16] = [
            "A": 0, "D": 2, "F": 3, "Y": 16, "0": 29, "1": 18, "2": 19, "E": 14, "K": 40, "M": 46, "N": 45, "O": 31,
            "P": 35, "R": 15, "T": 17, "V": 9, "[": 33, "]": 30, "-": 27, ".": 47, "↩": 36, "␣": 49, "⇥": 48,
            "←": 123, "→": 124, "↓": 125, "↑": 126, "F12": 111,
        ]
        let modifiers: [Character: CGEventFlags] = ["⌃": .maskControl, "⌥": .maskAlternate, "⇧": .maskShift, "⌘": .maskCommand]
        let held = keys.prefix { modifiers[$0] != nil }, key = String(keys.dropFirst(held.count))
        guard let code = codes[key] else { return nil }
        // Real arrow and F-key presses carry these bits, and some apps check for them.
        let extra: CGEventFlags = "←→↓↑".contains(key) ? [.maskSecondaryFn, .maskNumericPad] : key == "F12" ? .maskSecondaryFn : []
        return .key(code, held.reduce(into: extra) { $0.insert(modifiers[$1]!) })
    }

    private static func key(_ id: String, _ title: String, _ symbol: String, _ keys: String) -> Command {
        .init(id, title, symbol, parse(keys)!) // the tests build every pack, so a typo never ships
    }

    static let all: [AppPack] = [
        .init(apps: ["com.google.Chrome", "com.brave.Browser", "org.mozilla.firefox"], commands: [
            key("browser.nextTab", "Next tab", "arrow.right.square", "⌥⌘→"),
            key("browser.previousTab", "Previous tab", "arrow.left.square", "⌥⌘←"),
        ], presets: [
            .init(title: "Switch tabs", front: "browser.nextTab", back: "browser.previousTab"),
            .init(title: "Reopen and close tab", front: "reopenTab", back: "closeTab"),
        ]),
        .init(apps: ["com.microsoft.edgemac"], commands: [
            key("edge.nextTab", "Next tab", "arrow.right.square", "⌃⇥"),
            key("edge.previousTab", "Previous tab", "arrow.left.square", "⌃⇧⇥"),
        ], presets: [
            .init(title: "Switch tabs", front: "edge.nextTab", back: "edge.previousTab"),
            .init(title: "Reopen and close tab", front: "reopenTab", back: "closeTab"),
        ]),
        .init(apps: ["com.apple.Safari"], commands: [
            key("safari.nextTab", "Next tab", "arrow.right.square", "⇧⌘]"),
            key("safari.previousTab", "Previous tab", "arrow.left.square", "⇧⌘["),
        ], presets: [
            .init(title: "Switch tabs", front: "safari.nextTab", back: "safari.previousTab"),
            .init(title: "Reopen and close tab", front: "reopenTab", back: "closeTab"),
        ]),
        .init(apps: ["com.microsoft.VSCode", "com.todesktop.230313mzl4w4u92"], commands: [ // the second is Cursor
            key("code.forward", "Next place in code", "chevron.right", "⌃⇧-"),
            key("code.back", "Last place in code", "chevron.left", "⌃-"),
            key("code.definition", "Go to definition", "text.magnifyingglass", "F12"),
            key("code.openFile", "Open file by name", "doc.text.magnifyingglass", "⌘P"),
            key("code.palette", "Command palette", "command", "⇧⌘P"),
        ], presets: [
            .init(title: "Definition and back", front: "code.definition", back: "code.back"),
            .init(title: "Code history", front: "code.forward", back: "code.back"),
            .init(title: "Files and commands", front: "code.openFile", back: "code.palette"),
        ]),
        .init(apps: ["com.apple.dt.Xcode"], commands: [
            key("xcode.run", "Run", "play", "⌘R"),
            key("xcode.stop", "Stop", "stop", "⌘."),
            key("xcode.forward", "Next place in code", "chevron.right", "⌃⌘→"),
            key("xcode.back", "Last place in code", "chevron.left", "⌃⌘←"),
            key("xcode.openFile", "Open file by name", "doc.text.magnifyingglass", "⇧⌘O"),
        ], presets: [
            .init(title: "Code history", front: "xcode.forward", back: "xcode.back"),
            .init(title: "Run and stop", front: "xcode.run", back: "xcode.stop"),
        ]),
        .init(apps: ["com.googlecode.iterm2"], commands: [
            key("iterm.nextTab", "Next tab", "arrow.right.square", "⌘→"),
            key("iterm.previousTab", "Previous tab", "arrow.left.square", "⌘←"),
        ], presets: [.init(title: "Switch tabs", front: "iterm.nextTab", back: "iterm.previousTab")]),
        .init(apps: ["com.apple.Terminal"], commands: [
            key("terminal.nextTab", "Next tab", "arrow.right.square", "⌃⇥"),
            key("terminal.previousTab", "Previous tab", "arrow.left.square", "⌃⇧⇥"),
        ], presets: [.init(title: "Switch tabs", front: "terminal.nextTab", back: "terminal.previousTab")]),
        .init(apps: ["com.github.GitHubClient"], commands: [
            key("github.history", "History", "clock", "⌘2"),
            key("github.changes", "Changes", "plusminus", "⌘1"),
        ], presets: [.init(title: "History and changes", front: "github.history", back: "github.changes")]),
        .init(apps: ["com.anthropic.claudefordesktop"], commands: [
            key("claude.new", "New chat", "square.and.pencil", "⌘N"),
            key("claude.palette", "Command palette", "command", "⌘K"),
        ], presets: [.init(title: "New chat and commands", front: "claude.new", back: "claude.palette")]),
        .init(apps: ["com.tinyspeck.slackmacgap"], commands: [
            key("slack.nextUnread", "Next unread", "arrow.down.message", "⌥⇧↓"),
            key("slack.previousUnread", "Previous unread", "arrow.up.message", "⌥⇧↑"),
            key("slack.mute", "Mute huddle", "mic.slash", "⇧⌘␣"),
            key("slack.threads", "Threads", "bubble.left.and.bubble.right", "⇧⌘T"),
        ], presets: [
            .init(title: "Unread messages", front: "slack.nextUnread", back: "slack.previousUnread"),
            .init(title: "Threads and mute", front: "slack.threads", back: "slack.mute"),
        ]),
        .init(apps: ["com.hnc.Discord"], commands: [
            key("discord.deafen", "Deafen", "headphones", "⇧⌘D"),
            key("discord.mute", "Mute microphone", "mic.slash", "⇧⌘M"),
            key("discord.nextUnread", "Next unread", "arrow.down.message", "⌥⇧↓"),
            key("discord.previousUnread", "Previous unread", "arrow.up.message", "⌥⇧↑"),
        ], presets: [
            .init(title: "Deafen and mute", front: "discord.deafen", back: "discord.mute"),
            .init(title: "Unread messages", front: "discord.nextUnread", back: "discord.previousUnread"),
        ]),
        .init(apps: ["us.zoom.xos"], commands: [
            key("zoom.video", "Camera on or off", "video", "⇧⌘V"),
            key("zoom.mute", "Mute microphone", "mic.slash", "⇧⌘A"),
        ], presets: [.init(title: "Camera and mute", front: "zoom.video", back: "zoom.mute")]),
        .init(apps: ["com.microsoft.teams", "com.microsoft.teams2"], commands: [
            key("teams.video", "Camera on or off", "video", "⇧⌘O"),
            key("teams.mute", "Mute microphone", "mic.slash", "⇧⌘M"),
            key("teams.hand", "Raise hand", "hand.raised", "⇧⌘K"),
        ], presets: [
            .init(title: "Camera and mute", front: "teams.video", back: "teams.mute"),
            .init(title: "Raise hand and mute", front: "teams.hand", back: "teams.mute"),
        ]),
        .init(apps: ["com.apple.MobileSMS"], commands: [
            key("messages.next", "Next conversation", "arrow.down.message", "⌃⇥"),
            key("messages.previous", "Previous conversation", "arrow.up.message", "⌃⇧⇥"),
        ], presets: [.init(title: "Switch conversations", front: "messages.next", back: "messages.previous")]),
        .init(apps: ["notion.id"], commands: [
            key("notion.new", "New page", "square.and.pencil", "⌘N"),
            key("notion.search", "Search", "magnifyingglass", "⌘P"),
        ], presets: [
            .init(title: "Back and forward", front: "forward", back: "back"),
            .init(title: "New page and search", front: "notion.new", back: "notion.search"),
        ]),
        .init(apps: ["com.apple.Notes"], commands: [
            key("notes.new", "New note", "square.and.pencil", "⌘N"),
            key("notes.search", "Search all notes", "magnifyingglass", "⌥⌘F"),
        ], presets: [.init(title: "New note and search", front: "notes.new", back: "notes.search")]),
        .init(apps: ["com.microsoft.Excel"], commands: [
            key("excel.nextSheet", "Next sheet", "arrow.right.square", "⌥→"),
            key("excel.previousSheet", "Previous sheet", "arrow.left.square", "⌥←"),
        ], presets: [.init(title: "Switch sheets", front: "excel.nextSheet", back: "excel.previousSheet")]),
        .init(apps: ["com.microsoft.Powerpoint"], commands: [
            key("powerpoint.present", "Start slide show", "play.rectangle", "⇧⌘↩"),
            key("powerpoint.newSlide", "New slide", "plus.rectangle", "⇧⌘N"),
        ], presets: [.init(title: "Present and new slide", front: "powerpoint.present", back: "powerpoint.newSlide")]),
        .init(apps: ["com.microsoft.Word"], commands: [
            key("word.comment", "Add comment", "text.bubble", "⌥⌘A"),
        ], presets: [.init(title: "Comment and undo", front: "word.comment", back: "undo")]),
        .init(apps: ["com.figma.Desktop"], commands: [
            key("figma.zoomSelection", "Zoom to selection", "plus.magnifyingglass", "⇧2"),
            key("figma.zoomFit", "Zoom to fit", "arrow.up.left.and.arrow.down.right", "⇧1"),
        ], presets: [.init(title: "Zoom in and fit", front: "figma.zoomSelection", back: "figma.zoomFit")]),
        .init(apps: ["com.adobe.Photoshop"], commands: [
            key("photoshop.bigger", "Bigger brush", "plus.circle", "]"),
            key("photoshop.smaller", "Smaller brush", "minus.circle", "["),
            key("photoshop.fit", "Fit on screen", "arrow.up.left.and.arrow.down.right", "⌘0"),
        ], presets: [
            .init(title: "Brush size", front: "photoshop.bigger", back: "photoshop.smaller"),
            .init(title: "Fit and undo", front: "photoshop.fit", back: "undo"),
        ]),
        .init(apps: ["com.apple.finder"], commands: [
            key("finder.quickLook", "Quick Look", "eye", "⌘Y"),
            key("finder.parent", "Go up a folder", "arrow.turn.left.up", "⌘↑"),
        ], presets: [
            .init(title: "Back and forward", front: "forward", back: "back"),
            .init(title: "Quick Look and go up", front: "finder.quickLook", back: "finder.parent"),
        ]),
        .init(apps: ["com.spotify.client", "com.apple.Music"], commands: [], presets: [
            .init(title: "Next and previous song", front: "nextTrack", back: "previousTrack"),
        ]),
    ]
}
