# Thumb

A native Mac app that remaps mouse buttons and changes scrolling and pointer speed. Swift package, no dependencies, macOS 14 or later.

## Install it for someone

1. Check for the build tools: `xcode-select -p`. If that fails, ask the person to run `xcode-select --install` and finish its window.
2. Clone the repository and run `scripts/build.sh install`. It builds Thumb, **quits any running copy**, puts it in `/Applications` and opens it. Done when it prints `Built /Applications/Thumb.app` and `pgrep -x Thumb` finds it.
3. Ask the person to click **Allow…** in Thumb and switch it on under System Settings > Privacy & Security > Accessibility. macOS accepts this only from them.
4. Ask them to try a button. That is the only real proof that it works.

Without build tools, send them to [docs/install.md](docs/install.md). Opening the download needs an exception in System Settings, which is their decision: leave that step, and macOS's download checks, to them.

## Set up someone's buttons

Edit `~/Library/Application Support/Thumb/config.json`. [docs/settings.md](docs/settings.md) lists every setting, button and action.

- Mice are listed by model id. If the file or the mouse is missing, ask the person to change any setting in Thumb first, which creates the entry.
- Keep everything already in the file. Thumb applies a change within two seconds.
- After a mistake, Thumb's window says what is wrong and keeps the last good settings. Nothing is printed, so check the file with `plutil -convert json -o /dev/null <file>` and compare each name with docs/settings.md.

## Change the code

Read [CONTRIBUTING.md](CONTRIBUTING.md) first: it has the folder map, the guidelines and the steps for common changes. Done when `swift test` and `scripts/build.sh` both pass.

- `scripts/build.sh run` quits the copy the person is using. Use plain `scripts/build.sh` unless they want to try the change.
- Real clicks cannot be tested from a terminal. Tests replace `Store.perform`, `setPointer`, `sendClick`, `sendScroll` and `createTap`, so keep new input logic in `Store` where they reach it.
- `swift test` needs Xcode. The Command Line Tools can only build.
