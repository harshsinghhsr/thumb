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
    var extraButtons: Set<Int> = []    // buttons this mouse sent without announcing them

    var changesPointer: Bool { pointerSpeed != nil || pointerAcceleration != nil }
    var changesWheel: Bool { reverseScroll || scrollSpeed != 1 || !scrollAcceleration || zoomWithCommand }

    init() {}

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        name = try values.decodeIfPresent(String.self, forKey: .name) ?? ""
        nickname = try values.decodeIfPresent(String.self, forKey: .nickname)
        buttons = try values.decodeIfPresent(Buttons.self, forKey: .buttons) ?? [:]
        apps = try values.decodeIfPresent([String: Buttons].self, forKey: .apps) ?? [:]
        reverseScroll = try values.decodeIfPresent(Bool.self, forKey: .reverseScroll) ?? false
        pointerSpeed = try values.decodeIfPresent(Double.self, forKey: .pointerSpeed)
            .map { min(max($0, Pointer.range.lowerBound), Pointer.range.upperBound) }
        pointerAcceleration = try values.decodeIfPresent(Bool.self, forKey: .pointerAcceleration)
        scrollSpeed = min(max(try values.decodeIfPresent(Double.self, forKey: .scrollSpeed) ?? 1, 0.1), 10)
        scrollAcceleration = try values.decodeIfPresent(Bool.self, forKey: .scrollAcceleration) ?? true
        zoomWithCommand = try values.decodeIfPresent(Bool.self, forKey: .zoomWithCommand) ?? false
        extraButtons = try values.decodeIfPresent(Set<Int>.self, forKey: .extraButtons) ?? []
        func checked(_ buttons: Buttons) throws -> Buttons {
            var result: Buttons = [:]
            for (key, action) in buttons {
                guard let standard = MouseButton.standardKey(key) else {
                    throw DecodingError.dataCorrupted(.init(
                        codingPath: decoder.codingPath, debugDescription: "\"\(key)\" is not a button"))
                }
                result[standard] = action
            }
            return result
        }
        buttons = try checked(buttons)
        apps = try apps.mapValues(checked)
    }
}
