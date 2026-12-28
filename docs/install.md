# Install Thumb on a Mac

You need macOS 14 or later. This guide is for the ready-made download. To build Thumb yourself, see the [README](../README.md#install).

The first three pictures are drawings, so the real windows look slightly different.

## 1. Put Thumb in Applications

Download **Thumb.dmg** from the [latest release](https://github.com/harshsinghhsr/thumb/releases/latest) and open it. Drag Thumb onto the Applications folder.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="images/install-drag-dark.png">
  <img width="600" src="images/install-drag.png" alt="Drag the Thumb icon onto the Applications folder">
</picture>

## 2. Try to open it

Open Thumb from Applications. macOS stops it the first time. Click **Done**, not **Move to Bin** (or **Move to Trash**).

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="images/install-not-opened-dark.png">
  <img width="600" src="images/install-not-opened.png" alt="macOS message: Thumb Not Opened, with the buttons Move to Bin and Done">
</picture>

macOS shows this for every app that Apple has not checked, which takes a paid developer account. Apple advises against opening such apps unless you trust where they came from. Only download Thumb from this repository. If you would rather not make an exception, [build it yourself](../README.md#install).

## 3. Allow it to open

Open **System Settings > Privacy & Security** and scroll down to **Security**. Click **Open Anyway** next to Thumb, then confirm with your password. You only do this once for each version you download.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="images/install-open-anyway-dark.png">
  <img width="600" src="images/install-open-anyway.png" alt="Privacy and Security settings with an Open Anyway button next to Thumb">
</picture>

No button? It disappears about an hour after you tried to open Thumb. Open Thumb again, then look once more.

## 4. Let it change your clicks

Click **Allow…** in Thumb, then switch Thumb on under **System Settings > Privacy & Security > Accessibility**. Thumb notices within two seconds.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="images/allow-dark.png">
  <img width="600" src="images/allow.png" alt="Thumb needs Accessibility access, with an Allow button">
</picture>

## If something is wrong

- **Thumb is switched on under Accessibility but does nothing.** Remove it from that list with the minus button, then click **Allow…** again. This is normal after replacing Thumb with a newer download.
- **It says "No mouse found".** Move or click the mouse to wake it up. Bluetooth mice disconnect while they sleep.
- **A button does two things.** Quit any other app that changes mouse buttons.

## Remove Thumb

Switch off **Open at login**, quit Thumb with ⌘Q, then delete it from Applications along with `~/Library/Application Support/Thumb`.
