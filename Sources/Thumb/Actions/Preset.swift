/// Sets both side buttons at once.
struct Preset: Identifiable {
    let title: String, front: String, back: String
    var id: String { title }

    static let all: [Preset] = [
        .init(title: "Copy and paste", front: "copy", back: "paste"),
        .init(title: "Stage Manager", front: "stageManager", back: "missionControl"),
        .init(title: "Back and forward", front: "forward", back: "back"),
        .init(title: "Switch spaces", front: "nextSpace", back: "previousSpace"),
        .init(title: "Tabs", front: "newTab", back: "closeTab"),
        .init(title: "Undo and redo", front: "redo", back: "undo"),
        .init(title: "Music", front: "nextTrack", back: "playPause"),
    ]
}
