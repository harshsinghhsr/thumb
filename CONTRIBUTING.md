# Contributing to Thumb

Thanks for helping. Small, focused pull requests are the easiest to review. For anything large, open an issue first so we can agree on the approach.

## Get started

```sh
swift test               # run the tests
scripts/build.sh run     # build Thumb and open it
```

You can also open `Package.swift` in Xcode to edit and test. Use the script to run the app, because macOS grants Accessibility access to the finished app.

**Tip:** without a signing certificate, macOS asks for Accessibility access again after every build. A free Apple Development certificate, created in Xcode under **Settings > Accounts**, avoids that. If Thumb is switched on in System Settings but does nothing, remove it from the Accessibility list and allow it again.

## Where things are

| Folder | What is inside |
|---|---|
| `Sources/Thumb/App` | Start-up, menu bar icon, app icon |
| `Sources/Thumb/Actions` | What a button can do: commands, shortcuts, presets |
| `Sources/Thumb/Mouse` | Finding mice, telling them apart, pointer speed, scrolling |
| `Sources/Thumb/Settings` | The settings file |
| `Sources/Thumb/Store` | The app's state, and what happens to each click and scroll |
| `Sources/Thumb/Views` | The window |
| `Tests/ThumbTests` | Tests. They never press a real key or move a real pointer |

A click travels like this: `Store+EventTap` receives it from macOS, `Store+Input` decides what it means, `Store+Buttons` looks up the setting, and `Command` or `KeySender` carries it out.

## Common changes

**Add presets for an app.** Add an entry to `Actions/AppPresets.swift`. Only use shortcuts confirmed by the app's maker or found in its menus, and link the source in your pull request. This is the only file that should name particular apps.

**Add a command.** Add a line to `Command.groups` in `Actions/Command.swift`. Its id is saved in people's settings files, so never rename or reuse one.

**Add a setting.** Add a field to `Settings/MouseSettings.swift`, with a line in `init(from:)` so older files keep loading, and describe it in `docs/settings.md`.

## Guidelines

- No dependencies. Use what macOS and Swift already provide.
- Keep it simple: write the least code that does the job, and explain why in a comment when it is not obvious.
- Add a test for new behaviour.
- Use plain words in the window. No jargon.
- Always handle the case where an undocumented macOS function is missing.
- Check the window in light and dark mode.

## Make a release

1. Raise `CFBundleShortVersionString` and `CFBundleVersion` in `Resources/Info.plist`.
2. Run `scripts/build.sh dmg`. The result, `build/Thumb.dmg`, works on Apple silicon and Intel and holds nothing personal.
3. Attach it to a new GitHub release instead of committing it, so the repository stays small.

By contributing, you agree that your work is shared under the [MIT licence](LICENSE).
