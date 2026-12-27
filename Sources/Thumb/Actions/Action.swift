import AppKit

/// What a mouse button does.
enum Action: Hashable {
    case normal
    case command(String)
    case shortcut(KeyCombo)
    case app(String)

    var title: String {
        switch self {
        case .normal: "Normal click"
        case .command(let id): Command.byID[id]?.title ?? "Normal click"
        case .shortcut(let combo): combo.label
        case .app(let path): "Open " + FileManager.default.displayName(atPath: path).replacingOccurrences(of: ".app", with: "")
        }
    }

    var symbol: String {
        switch self {
        case .normal: "cursorarrow.click"
        case .command(let id): Command.byID[id]?.symbol ?? "cursorarrow.click"
        case .shortcut: "keyboard"
        case .app: "app"
        }
    }

    func run() {
        switch self {
        case .normal: break
        case .command(let id): Command.byID[id]?.run()
        case .shortcut(let combo): KeySender.key(combo.code, CGEventFlags(rawValue: combo.flags))
        case .app(let path):
            NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: path), configuration: .init()) { _, error in
                if error != nil { NSSound.beep() }
            }
        }
    }
}

/// Kept short because people edit this by hand: "copy", {"open": "/Applications/Notes.app"},
/// or {"shortcut": "⌘K", "keyCode": 40, "flags": 1048576}.
extension Action: Codable {
    private enum Key: String, CodingKey { case open, shortcut, keyCode, flags }

    init(from decoder: Decoder) throws {
        if let id = try? decoder.singleValueContainer().decode(String.self) {
            guard id == "normal" || Command.byID[id] != nil else {
                throw DecodingError.dataCorrupted(.init(
                    codingPath: decoder.codingPath, debugDescription: "\"\(id)\" is not an action"))
            }
            self = id == "normal" ? .normal : .command(id)
            return
        }
        let values = try decoder.container(keyedBy: Key.self)
        if let path = try values.decodeIfPresent(String.self, forKey: .open) { self = .app(path); return }
        self = .shortcut(KeyCombo(
            code: try values.decode(UInt16.self, forKey: .keyCode),
            flags: try values.decode(UInt64.self, forKey: .flags),
            label: try values.decode(String.self, forKey: .shortcut)))
    }

    func encode(to encoder: Encoder) throws {
        switch self {
        case .normal: var value = encoder.singleValueContainer(); try value.encode("normal")
        case .command(let id): var value = encoder.singleValueContainer(); try value.encode(id)
        case .app(let path): var values = encoder.container(keyedBy: Key.self); try values.encode(path, forKey: .open)
        case .shortcut(let combo):
            var values = encoder.container(keyedBy: Key.self)
            try values.encode(combo.label, forKey: .shortcut)
            try values.encode(combo.code, forKey: .keyCode)
            try values.encode(combo.flags, forKey: .flags)
        }
    }
}
