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

    /// Reads what it can. Buttons and actions it does not know are left out and listed as problems.
    static func read(_ file: URL) throws -> (config: Config, problems: [String]) {
        let problems = Problems(), decoder = JSONDecoder()
        decoder.userInfo[Problems.key] = problems
        let config = try decoder.decode(Config.self, from: Data(contentsOf: file))
        return (config, problems.list.sorted())
    }

    /// Collects problems while decoding, which can only return the settings themselves.
    final class Problems {
        static let key = CodingUserInfoKey(rawValue: "problems")!
        var list: [String] = []
    }

    func write(_ file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        // Follow symlinks so people can keep the file in a dotfiles folder.
        try encoder.encode(self).write(to: file.resolvingSymlinksInPath(), options: .atomic)
    }
}
