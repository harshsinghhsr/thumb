import Foundation

typealias Buttons = [String: Action] // keyed by MouseButton.key

/// Everything chosen for one mouse. New fields need a line in `init(from:)`, so older files keep loading.
struct MouseSettings: Codable, Equatable {
    var name = ""
    var nickname: String?
    var buttons: Buttons = [:]         // every app
    var apps: [String: Buttons] = [:]  // bundle id: only what differs from `buttons`
    // Pointer and scrolling, in every app. nil follows System Settings.
    var pointerSpeed: Double?
    var pointerAcceleration: Bool?
    var scrollSpeed = 1.0
    var scrollAcceleration = true
    var reverseScroll = false
    var zoomWithCommand = false
    var fixDoubleClicks = false
    var extraButtons: [Int] = []       // buttons this mouse sent without announcing them

    var changesPointer: Bool { pointerSpeed != nil || pointerAcceleration != nil }
    var changesWheel: Bool { reverseScroll || scrollSpeed != 1 || !scrollAcceleration || zoomWithCommand }

    init() {}

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        name = try values.decodeIfPresent(String.self, forKey: .name) ?? ""
        nickname = try values.decodeIfPresent(String.self, forKey: .nickname)
        let problems = decoder.userInfo[Config.Problems.key] as? Config.Problems
        func known(_ entries: [String: Entry]) -> Buttons {
            var result: Buttons = [:]
            for (key, entry) in entries {
                if let button = MouseButton.standardKey(key), let action = entry.action { result[button] = action }
                else { problems?.list.append(entry.problem ?? "\"\(key)\" is not a button") }
            }
            return result
        }
        buttons = known(try values.decodeIfPresent([String: Entry].self, forKey: .buttons) ?? [:])
        apps = try (values.decodeIfPresent([String: [String: Entry]].self, forKey: .apps) ?? [:]).mapValues(known)
        reverseScroll = try values.decodeIfPresent(Bool.self, forKey: .reverseScroll) ?? false
        pointerSpeed = try values.decodeIfPresent(Double.self, forKey: .pointerSpeed)
            .map { min(max($0, Pointer.range.lowerBound), Pointer.range.upperBound) }
        pointerAcceleration = try values.decodeIfPresent(Bool.self, forKey: .pointerAcceleration)
        scrollSpeed = min(max(try values.decodeIfPresent(Double.self, forKey: .scrollSpeed) ?? 1, 0.1), 10)
        scrollAcceleration = try values.decodeIfPresent(Bool.self, forKey: .scrollAcceleration) ?? true
        zoomWithCommand = try values.decodeIfPresent(Bool.self, forKey: .zoomWithCommand) ?? false
        fixDoubleClicks = try values.decodeIfPresent(Bool.self, forKey: .fixDoubleClicks) ?? false
        extraButtons = try values.decodeIfPresent([Int].self, forKey: .extraButtons) ?? []
    }

    /// One action that may be unreadable, so a single mistake does not lose all the others.
    private struct Entry: Decodable {
        var action: Action?
        var problem: String?

        init(from decoder: Decoder) {
            do { action = try Action(from: decoder) }
            catch DecodingError.dataCorrupted(let context) { problem = context.debugDescription }
            catch { problem = "The action for \"\(decoder.codingPath.last?.stringValue ?? "a button")\" is incomplete" }
        }
    }
}
