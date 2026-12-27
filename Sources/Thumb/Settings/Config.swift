import Foundation

/// The settings file, ~/Library/Application Support/Thumb/config.json.
struct Config: Codable, Equatable {
    var enabled = true
    var mice: [String: MouseSettings] = [:] // "vendor:product" in hex

    static let defaultFile = URL.applicationSupportDirectory.appending(path: "Thumb/config.json")

    init() {}

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        enabled = try values.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        mice = try values.decodeIfPresent([String: MouseSettings].self, forKey: .mice) ?? [:]
    }

    static func read(_ file: URL) throws -> Config {
        try JSONDecoder().decode(Config.self, from: Data(contentsOf: file))
    }

    func write(_ file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        // Follow symlinks so people can keep the file in a dotfiles folder.
        try encoder.encode(self).write(to: file.resolvingSymlinksInPath(), options: .atomic)
    }
}
