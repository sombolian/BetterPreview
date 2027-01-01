<p align="center"><img src="Assets/AppIcon.png" width="112" alt="BetterPreview icon"></p>
<h1 align="center">BetterPreview</h1>
<p align="center"><b>Window previews for the Mac’s Dock, like the Windows taskbar.</b><br>Point at an app in the Dock, see its open windows, click the one you want.</p>
<p align="center"><a href="https://github.com/sombolian/BetterPreview/releases/latest"><img src="docs/images/download.svg" height="44" alt="Download BetterPreview for Mac"></a></p>
<p align="center"><sub>Free and open source · macOS 14 or later · Apple silicon</sub></p>

![Animation: the pointer rests on Notes in the Dock and its two windows appear, moves on to Calendar, rests on a preview to see that window at full size, and a click brings it forward](docs/images/peek.gif)

It adds to Apple’s own Dock and changes nothing about it.

- **All windows of an app in one place.** Minimized, hidden and on other Spaces too.
- **Follows you along the Dock.** Move to the next icon and its windows are there.
- **Look before you click.** Rest on a preview to see that window at full size, where it really is.
- **Scroll** over the icon to step through the windows.
- **Close or quit from the preview.** The power button quits the app, a middle-click closes only that window.
- **Light and dark.** The previews follow your Mac’s appearance.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/previews-dark.png">
  <img src="docs/images/previews.png" alt="Two window previews above the Notes icon in the Dock">
</picture>

## Many windows of one app

When the pictures don’t fit next to each other any more, they become a list. It works the same way: point, rest to look, click.

![A list of thirteen windows above the Notes icon in the Dock](docs/images/list.png)

It works with the Dock at the bottom, left or right, on any display. It never takes the keyboard from the window you’re in, and it’s idle until you point at the Dock.

## Install

**With one line in Terminal.** It downloads the latest release, puts it in Applications and opens it. [The script](install.sh) is short, so you can read it first.

```sh
curl -fsSL https://raw.githubusercontent.com/sombolian/BetterPreview/main/install.sh | bash
```

**By hand.**

1. Download **BetterPreview.zip** from the [latest release](https://github.com/sombolian/BetterPreview/releases/latest), unzip it and drag **BetterPreview** to Applications.
2. Open it. macOS says **“BetterPreview” Not Opened**. Click **Done**.
3. Open **System Settings › Privacy & Security**, scroll down to the line about BetterPreview and click **Open Anyway**. Enter your password and open it. The button is there for about an hour after step 2.

You only do this once per version. macOS asks because the app isn’t notarized: that takes a paid Apple developer account, so Apple hasn’t checked this download. If you’d rather not trust it, [build it yourself](#build-from-source). The Terminal line skips the question, because macOS only asks about files that came through a browser or a similar app.

## Permissions

| Permission | What for |
| --- | --- |
| Accessibility | Finding the icon you point at, and switching windows |
| Screen Recording | The pictures. Without it you get a list of titles |

After an update macOS wants both of them again, because BetterPreview has no paid Apple certificate. Click **Allow** in the app and it starts over by itself.

<details>
<summary><b>macOS 27.3 or later: where Accessibility went</b></summary>
<br>

macOS 27.3 calls this permission **System & App Protection Override**, and you add the app there yourself. **Allow** in BetterPreview opens the page and shows these steps:

1. Under **System Settings › Privacy & Security**, open **System & App Protection Override** and click **+**.
2. Choose BetterPreview. Not listed? Click **Choose App** and pick it in Applications.
3. Click **Override System Protections**. *Choose Apps* covers just a few, and the previews need them all.
4. Confirm the warnings every app gets, then enter your password.

Apps you allowed before updating keep their access. On macOS 27.0 to 27.2 the page is called *Device Control and Data Access*. BetterPreview was tested on macOS 27.2; the steps for 27.3 come from Apple and from other developers.
</details>

## Privacy

Nothing leaves your Mac. BetterPreview makes no network connections. The pictures stay in memory, only while they’re needed.

## Settings

Open BetterPreview again to change the hover delay, the preview size, the full-size look, minimized windows, ignored apps and opening at login. There is no menu bar icon.

<p align="center"><img src="docs/images/settings.png" width="620" alt="The settings window"></p>

## Questions

### Can the Mac show window previews when I hover over the Dock?

Not by itself. BetterPreview adds that, with the same 400 ms wait as the Windows taskbar. You can change the wait.

### How is it different from DockDoor?

[DockDoor](https://dockdoor.net) is free too and does much more: a window switcher, gestures, music controls. It’s notarized by Apple and runs on macOS 13 and Intel Macs. BetterPreview does only the previews, with six settings.

### Should I get BetterPreview or BetterDock?

BetterPreview keeps Apple’s Dock. [BetterDock](https://github.com/sombolian/BetterDock) replaces it, has these previews built in and shows one icon for an app that’s open several times. You don’t need both.

### Why do the previews show icons instead of pictures?

macOS sometimes asks again whether BetterPreview may record the screen. Until you answer, it shows the app’s icon.

### How do I uninstall it?

Turn off *Open at login*, quit it with the power button in its settings, and move it to the Trash.

## Build from source

You need Xcode 26 or later. There are no packages to fetch.

```sh
git clone https://github.com/sombolian/BetterPreview.git
cd BetterPreview
./build.sh --install
```

`./build.sh` alone leaves the app in `build/`, and `./test.sh` runs the tests.

Every new build needs its permissions again. `KEEP_PERMISSIONS=1 ./build.sh --install` keeps them, but then any program on your Mac that claims to be BetterPreview could use them too.

## More for the Mac

[BetterSwitch](https://github.com/sombolian/BetterSwitch) (Alt+Tab with window pictures) · [BetterSnap](https://github.com/sombolian/BetterSnap) (snipping tool that copies text in 18 languages) · [BetterDock](https://github.com/sombolian/BetterDock) (a Dock with one icon per app, widgets, and a live card that shows your music, timers and what just happened) · [LidAwake](https://github.com/sombolian/lidawake-mac) (keep a closed MacBook awake)

## License

[MIT](LICENSE). Not related to Better Preview, the photo culling app. Mac, macOS and Finder are trademarks of Apple Inc. Windows is a trademark of Microsoft. BetterPreview is an independent app, not made or endorsed by either.
