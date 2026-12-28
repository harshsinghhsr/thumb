<p align="center"><img src="docs/images/icon.png" width="128" alt="Thumb's icon: a mouse with an orange side button"></p>
<h1 align="center">Thumb: remap mouse buttons on a Mac</h1>
<p align="center">A free, open source Mac app for the side buttons, wheel and pointer of any mouse.<br>Give each button a job, reverse the scroll direction without changing your trackpad, and turn off mouse acceleration.</p>
<p align="center"><a href="https://github.com/harshsinghhsr/thumb/releases/latest"><b>Download for Mac</b></a> &nbsp; <a href="docs/install.md">Install guide</a> &nbsp; <a href="#common-questions">Common questions</a></p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshot-dark.png">
  <img src="docs/images/screenshot.png" alt="Thumb's window: a mouse with a setting next to each button, and a list of presets">
</picture>

## What it does

- **Remap mouse buttons.** The wheel click (middle click), both side buttons and any extra buttons can copy, paste, go back and forward, switch spaces, open Mission Control, toggle Stage Manager, control music, open an app or press any keyboard shortcut you record.
- **Presets.** Set both side buttons with one click.
- **Hold and swipe.** Hold a button and move the mouse to change space or see your windows, like a trackpad gesture.
- **Hold and scroll.** Hold a button and move the mouse to scroll in any direction. A plain click still does what it always did.
- **A DPI button on any mouse.** **Pointer speed** switches between normal, double and half speed. **Slow pointer** slows it down while you hold the button, for precise work.
- **Fix double clicks.** For a worn mouse that clicks twice when you click once.
- **Out of the way.** Close the window and it keeps working. You can hide the Dock and menu bar icons too.

Thumb finds your mouse by itself and remembers settings for each model.

### Different buttons in each app

Give an app its own buttons. Popular apps come with ready-made presets.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/per-app-dark.png">
  <img src="docs/images/per-app.png" alt="Safari with its own mouse buttons: new tab and close tab">
</picture>

### Second actions

Hold ⌘, ⌥, ⌃ or ⇧ while clicking to do something else with the same button.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/second-action-dark.png">
  <img src="docs/images/second-action.png" alt="Command and a side button set to undo and redo">
</picture>

### Scrolling and pointer speed

Reverse the scroll direction, change the scroll and pointer speed, turn acceleration off, or hold ⌘ and turn the wheel to zoom. This changes the mouse only. Your trackpad stays as it is.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/movement-dark.png">
  <img src="docs/images/movement.png" alt="Mouse settings: pointer speed, acceleration, scroll speed and reversed scrolling">
</picture>

## Install

You need macOS 14 or later.

<details open>
<summary><b>Download the app</b> (nothing else needed)</summary>

1. Download **Thumb.dmg** from the [latest release](https://github.com/harshsinghhsr/thumb/releases/latest), open it and drag Thumb onto **Applications**.
2. Open Thumb. macOS says it was not opened, because Thumb is not checked by Apple. Click **Done**.
3. In **System Settings > Privacy & Security**, scroll down to **Security** and click **Open Anyway**.
4. In Thumb, click **Allow…** and switch it on under **Accessibility**.

[The same steps with pictures](docs/install.md)

</details>

<details>
<summary><b>Build it yourself</b> (no warning from macOS)</summary>

You need Xcode 16 or later, or just Apple's free Command Line Tools: `xcode-select --install`.

```sh
git clone https://github.com/harshsinghhsr/thumb.git
cd thumb
scripts/build.sh install
```

Then click **Allow…** in Thumb and switch it on under **Accessibility**.

</details>

<details>
<summary><b>Ask an AI agent to do it</b></summary>

Give your coding agent this:

> Install Thumb from https://github.com/harshsinghhsr/thumb on this Mac. Follow AGENTS.md in the repository.

It can build Thumb, install it and set up your buttons. macOS makes you switch on Accessibility yourself.

</details>

If you use another app that changes mouse buttons, quit it first. Otherwise both will answer the same click.

## Common questions

**How do I reverse the scroll direction of my mouse but not my trackpad?**
macOS has one setting for both. In Thumb, open **Movement** and switch on **Reverse direction**. Only the mouse changes.

**Why do my mouse's side buttons do nothing on my Mac?**
macOS passes side buttons on to the app you are using, and many apps ignore them. Choose **Back and forward** in Thumb to send the shortcut that browsers and Finder understand.

**How do I turn off mouse acceleration on a Mac?**
Open **Movement** and switch off **Acceleration** under **Pointer**. The pointer then follows your hand exactly.

**My mouse clicks twice when I click once. Can Thumb fix that?**
Often, yes. Open **Movement** and switch on **Fix double clicks**. Thumb then ignores a second click that comes faster than a finger can press. Your own double clicks still work. It cannot help if the button lets go while you drag something.

**How do I quit Thumb?**
Press ⌘Q in Thumb, or choose **Quit Thumb** from its menu bar icon. Your buttons then go back to normal. **Quit** in the Dock only puts Thumb away, and your buttons keep working. Open Thumb again to get the window back.

**How do I update Thumb?**
Open **General** and click **Check for updates**. It opens the download page in your browser and shows the version you have, so you can compare.

**Will it work with my mouse?**
Any USB or Bluetooth mouse that macOS recognises should work. It has been tested with a Lenovo WL310. If yours does not work, please [open an issue](https://github.com/harshsinghhsr/thumb/issues).

**Does it work with gaming mice that have many buttons?**
Yes, up to 32 buttons, as long as the mouse sends them as mouse buttons. Press each one once and it appears in Thumb. Some mice send number keys from their side buttons instead, and Thumb leaves those alone. If the mouse remembers its own settings, use its maker's app once to turn them into mouse buttons.

**What about the DPI button?**
It keeps working as it always did. On most mice it changes the speed inside the mouse and tells the Mac nothing, so no app can see it or remap it. If yours does show up in Thumb when you press it, you can remap it. You can also give any other button the same job with **Pointer speed**.

**Does it work on Intel Macs?**
The download includes an Intel version. It starts correctly, but nobody has tried it on a real Intel Mac yet. Please tell us how it goes.

**Does it collect anything?**
No. It never connects to the internet. See below.

## Privacy

Thumb needs Accessibility access because macOS requires it for any app that changes what a click does. It listens to the extra mouse buttons, and to scrolling or the two main buttons only when a setting needs it. It reads the keyboard only inside its own window, while you record a shortcut. It never connects to the internet.

## Settings file

Everything you choose is stored in one readable file that you can edit, copy to another Mac or keep in version control. See [docs/settings.md](docs/settings.md).

## Good to know

- Some features rely on macOS functions that Apple does not document: telling mice apart, pointer speed and Mission Control. A macOS update could break them, and they keep Thumb out of the Mac App Store.
- Shortcuts are sent by key position on a US keyboard. On other layouts, record the shortcut yourself if a ready-made one presses the wrong key.

## Contributing

Bug reports, app presets and fixes are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

[MIT](LICENSE)
