# Settings file

Thumb keeps your settings in `~/Library/Application Support/Thumb/config.json`. **Show settings file** in the app takes you there.

You can edit it while Thumb is running: changes apply within two seconds. If there is a mistake in the file, Thumb shows it and carries on with your last working settings. If the mistake is there when Thumb starts, it uses everything else it can read. Before Thumb saves over a file with a mistake, it keeps a copy next to it, called `config.broken.json`. The file can also be a symbolic link to one kept somewhere else.

```json
{
  "enabled": true,
  "mice": {
    "1234:abcd": {
      "name": "Travel Mouse",
      "nickname": "Desk mouse",
      "buttons": {
        "front": "copy",
        "back": "paste",
        "command+front": "undo",
        "wheel": { "open": "/System/Applications/Notes.app" },
        "button6": { "shortcut": "⌘K", "keyCode": 40, "flags": 1048576 }
      },
      "apps": {
        "com.apple.Safari": { "front": "newTab" }
      },
      "pointerSpeed": 2.5,
      "scrollSpeed": 1.5,
      "reverseScroll": true
    }
  }
}
```

Each mouse is listed by its maker and model number, so the easiest way to start is to change something in the app first.

| Setting | Meaning | Default |
|---|---|---|
| `enabled` | Remap buttons at all | `true` |
| `nickname` | Your own name for the mouse | none |
| `buttons` | Buttons for every app | none |
| `apps` | Buttons for one app, by bundle id. Only what differs from `buttons` | none |
| `pointerSpeed` | 0 to 20. The slider in System Settings stops at 3 | follows System Settings |
| `pointerAcceleration` | `false` makes the pointer follow your hand exactly | follows System Settings |
| `scrollSpeed` | 0.1 to 10, where 2 is twice as fast | `1` |
| `scrollAcceleration` | `false` makes every wheel step the same size | `true` |
| `reverseScroll` | Turn the scrolling direction around | `false` |
| `zoomWithCommand` | Hold ⌘ and turn the wheel to zoom | `false` |
| `fixDoubleClicks` | Ignore a press that comes within 30 milliseconds of the last release | `false` |

`name` and `extraButtons` are filled in by Thumb.

## Buttons

`wheel`, `back`, `front`, then `button6` and up. Put held keys in front with a plus: `command`, `option`, `control`, `shift`, for example `shift+command+front`.

## Actions

- `"normal"` leaves the click alone.
- `{ "open": "/path/to/App.app" }` opens an app.
- `{ "shortcut": "⌘K", "keyCode": 40, "flags": 1048576 }` presses a shortcut. Recording it in the app is easier than writing it by hand.
- Or one of these:

| Group | Commands |
|---|---|
| Windows | `stageManager`, `missionControl`, `appWindows`, `showDesktop`, `swipe`, `previousSpace`, `nextSpace` |
| Editing | `copy`, `paste`, `cut`, `undo`, `redo`, `selectAll` |
| Browsing | `back`, `forward`, `newTab`, `closeTab`, `reopenTab`, `reload`, `zoomIn`, `zoomOut` |
| Pointer | `scroll`, `pointerSpeed`, `slowPointer` |
| Media | `playPause`, `nextTrack`, `previousTrack`, `volumeUp`, `volumeDown`, `mute` |
| System | `screenshot`, `spotlight`, `minimise`, `brightnessUp`, `brightnessDown`, `nothing`, `lock` |

`scroll` scrolls while you hold the button and move the mouse, and follows `scrollSpeed`. `pointerSpeed` switches between normal, double and half speed until you quit Thumb. `slowPointer` works while the button is down.

Commands for particular apps are listed in [`AppPresets.swift`](../Sources/Thumb/Actions/AppPresets.swift).
