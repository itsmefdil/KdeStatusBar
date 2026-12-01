# Status Bar

A macOS-style menu bar for KDE Plasma 6: a clean, flat replacement for the System Tray.

![Status Bar in the panel](docs/screenshots/bar.png)

![App menu and system dropdowns](docs/screenshots/dropdowns.png)

*Screenshots use made-up apps, networks and devices.*

## Features

- **App icons** (StatusNotifierItems: Telegram, Slack, Discord, Steam …) as flat icons.
  In *Automatic* mode, gray icons follow the panel color, status dots stay colored and colorful
  logos keep their colors.
- **macOS-style menus**: right click (or left click on menu-only apps) opens the app's menu with
  checkmarks, shortcuts and submenus. With a menu open, pointing at another icon switches menus.
- **Hidden icons** behind **‹**: they slide out inline and collapse again after a few seconds.
  Idle apps are hidden automatically.
- **System items** with macOS dropdowns: **Battery** (percentage, time left, Energy Mode),
  **Wi-Fi** (networks, join with password), **Sound** (volume, output device), **Bluetooth**
  (devices, connect) and **Now Playing**. Bold SF Symbols-style glyphs and a real battery gauge.
- **Settings**: Show / Hidden / Never per app, order, keep colors, which system items to show,
  battery percentage, icon size (automatic by default), spacing, auto-collapse.
- Follows the Plasma color scheme (light/dark) and the global animation setting. Wayland first.

## Requirements

Plasma 6.6+, Qt 6.6+ (6.10 recommended), KF6 ≥ 6.19, CMake, extra-cmake-modules, a C++ compiler.
The widget has a small C++ part (the tray protocol is not available to QML in Plasma 6), so it
is built from source.

| Distribution | Build dependencies |
|--------------|--------------------|
| Arch Linux   | `sudo pacman -S base-devel cmake extra-cmake-modules qt6-base qt6-declarative kwindowsystem` |
| Fedora       | `sudo dnf install gcc-c++ cmake extra-cmake-modules qt6-qtbase-devel qt6-qtdeclarative-devel kf6-kwindowsystem-devel` |
| KDE neon / Kubuntu (with Plasma 6.6) | `sudo apt install build-essential cmake extra-cmake-modules qt6-base-dev qt6-declarative-dev libkf6windowsystem-dev` |
| openSUSE Tumbleweed | `sudo zypper install gcc-c++ cmake kf6-extra-cmake-modules qt6-base-devel qt6-declarative-devel kf6-kwindowsystem-devel` |

## Install (user, no sudo)

```sh
git clone https://github.com/itsmefdil/KdeStatusBar.git
cd KdeStatusBar
scripts/install.sh
```

`install.sh` builds the C++ module into `~/.local/lib/qml`, adds
`~/.config/plasma-workspace/env/kdestatusbar.sh` so Plasma finds it, and installs the widget.
**Log out and back in once** (or run `scripts/reload.sh`).

System-wide instead: `cmake -B build -DCMAKE_INSTALL_PREFIX=/usr && cmake --build build && sudo cmake --install build`,
then `kpackagetool6 -t Plasma/Applet -i package`.

## Replace the built-in System Tray

1. Right-click the panel → **Add or Manage Widgets…** → add **Status Bar** where the tray is.
2. Right-click the old **System Tray** → **Remove**. (Otherwise every app icon shows twice.)
3. Add the **Notifications** widget to the panel too (e.g. right of the clock). Plasma's
   notification popups are placed by that widget, which used to live inside the System Tray.
   Without it, popups still appear but stuck in the top-left corner, ignoring the
   *Popup position* setting. Check with `notify-send "Test" "Hello"`.
4. Settings: right-click the **‹** at the left of the Status Bar.

Pairs well with [Control Panel Tahoe](https://github.com/itsmefdil/KdeControlPanelTahoe) to the
right of the Status Bar, and the Global Menu on the left of a top panel.

## Uninstall

```sh
kpackagetool6 -t Plasma/Applet -r io.github.itsmefdil.kdestatusbar
rm -r ~/.local/lib/qml/io/github/itsmefdil/statusbar ~/.config/plasma-workspace/env/kdestatusbar.sh
```

## Develop

```sh
scripts/preview.sh      # run the widget in a window next to your panel
scripts/test.sh         # C++ tests + qmllint
scripts/reload.sh       # install + restart plasmashell
scripts/screenshot.sh   # README screenshots with made-up data
scripts/package.sh      # release files (source tarball + .plasmoid)
build/bin/menudump      # print the menus of all running tray apps
```

Design, decisions and implementation notes: [docs/DESIGN.md](docs/DESIGN.md).

## License

GPL-3.0-or-later
