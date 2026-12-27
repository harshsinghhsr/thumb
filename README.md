<p align="center"><img src="docs/icon.png" width="128" alt=""></p>
<h1 align="center">Thumb</h1>
<p align="center">Make the extra buttons on your mouse useful. A small, native Mac app.</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshot-dark.png">
  <img src="docs/screenshot.png" alt="Thumb's window: a mouse with a setting next to each button, and a list of presets">
</picture>

## What it does

- **Remap buttons.** The wheel click, both side buttons and any extra buttons can copy, paste, switch spaces, open Mission Control, toggle Stage Manager, control music, open an app or press any shortcut you record.
- **Presets.** Set both side buttons with one click.
- **Different buttons per app.** Popular apps come with ready-made presets.
- **Second actions.** Hold ⌘, ⌥, ⌃ or ⇧ while clicking to do something else.
- **Hold and swipe.** Hold a button and move the mouse to change space or see your windows.
- **Pointer and scrolling.** Speed, acceleration, reversed scrolling and ⌘ + wheel to zoom, for the mouse only. Your trackpad stays as it is.
- **Out of the way.** Close the window and it keeps working. You can hide the menu bar icon too.

Thumb finds your mouse by itself and remembers settings for each model. Any mouse that macOS recognises should work. If yours does not, please open an issue.

## Install

You need macOS 14 or later, and Xcode 15 or later to build it.

1. Download or clone this repository and open a terminal in its folder.
2. Build Thumb and move it to your Applications folder:

   ```sh
   scripts/build.sh install
   ```

3. Click **Allow…** in Thumb and switch it on under **System Settings > Privacy & Security > Accessibility**.

If you use another app that changes mouse buttons, quit it first. Otherwise both will answer the same click.

To remove Thumb, quit it, then delete it from Applications along with `~/Library/Application Support/Thumb`.

## Privacy

Thumb needs Accessibility access because macOS requires it for any app that changes what a click does. It listens to the extra mouse buttons, and to scrolling only when a setting needs it. It reads the keyboard only inside its own window, while you record a shortcut. It never connects to the internet.

## Settings file

Everything you choose is stored in one readable file that you can edit, copy to another Mac or keep in version control. See [docs/settings.md](docs/settings.md).

## Good to know

- Some features rely on macOS functions that Apple does not document: telling mice apart, pointer speed and Mission Control. A macOS update could break them, and they keep Thumb out of the Mac App Store.
- Shortcuts are sent by key position on a US keyboard. On other layouts, record the shortcut yourself if a ready-made one presses the wrong key.

## Contributing

Bug reports, app presets and fixes are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

[MIT](LICENSE)
