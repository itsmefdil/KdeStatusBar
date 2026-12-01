# KdeStatusBar — Design

A KDE Plasma 6 panel widget that replaces the built-in **System Tray** with a
**macOS-style menu bar extras** strip: flat monochrome icons, no pill background, a
rounded highlight on hover, and small native-looking dropdown menus right under the
icon. Sibling of KdeControlPanelTahoe and KdeTodoSidebar; same goals: **simple, elegant,
smooth**.

- Target: Plasma 6.6+, Qt 6.10, KF6, Wayland first (X11 should work but is not the focus)
- Plugin ID: `io.github.itsmefdil.kdestatusbar`
- QML module (C++): `io.github.itsmefdil.statusbar`
- License: GPL-3.0-or-later
- Written from scratch, no code copied from plasma-workspace's systemtray

---

## 0. Why this needs C++

The built-in tray cannot be restyled or reused from another widget in Plasma 6:

| What we would want to reuse                   | Status on Plasma 6.6.7                                |
|-----------------------------------------------|-------------------------------------------------------|
| `statusnotifieritem` data engine (QML access to tray icons) | **removed**, not installed              |
| `org.kde.plasma.private.systemtray` QML module | only works inside the System Tray containment       |
| System Tray QML files                          | compiled into the `.so` (qrc), cannot be overridden  |

So the widget has two parts:

1. A small **C++ QML module** that talks to D-Bus: StatusNotifierItem (SNI) host and
   DBusMenu client.
2. A normal **QML plasmoid** for everything you see, styled like Tahoe.

No dependency on `libdbusmenu-qt6` (not packaged here) or `libplasma-dev`: the DBusMenu
protocol is small enough to implement directly with QtDBus, and rendering the menu in QML
is what gives it the macOS look anyway.

---

## 1. What it looks like

```
 ┌──────────────────────────────────────────────────────────────────────────────┐
 │  ◆  Konsole  File  Edit  View …          ‹ ⓓ ◐ ▶  🔋 ᯤ 🔊  ⊜   Tue 1 Dec 21.04 │
 └──────────────────────────────────────────────────────────────────────────────┘
    └─ Global Menu (built-in) ─┘           └── KdeStatusBar ───┘ │   └ clock
                                            │ │       │          └ Control Panel Tahoe
                                            │ │       └ native extras (battery, Wi-Fi, sound)
                                            │ └ app icons (SNI: Discord, Telegram, Steam, …)
                                            └ overflow chevron (hidden items)
```

Item on hover / menu open:

```
        ╭────╮
   ⓓ   │ ◐  │   ▶          ← rounded highlight, stays while its menu is open
        ╰────╯
     ╭──────────────────────────╮
     │  Open Telegram            │ ← row hover = accent fill, white text
     │  ───────────────────────  │
     │ ✓ Notifications           │
     │  Night Mode           ›   │ ← submenu (drill-down, see §5)
     │  ───────────────────────  │
     │  Quit                ⌘Q   │
     ╰──────────────────────────╯
```

### Panel layout (recommended, set up by the user, not by the widget)

- Panel at the top, thickness 26–28 px, floating off, opacity "translucent" (KWin blur).
- Left: launcher icon + **Global Menu** (`org.kde.plasma.appmenu`, built-in).
- Spacer.
- Right: **KdeStatusBar** → **Control Panel Tahoe** → **Digital Clock** (date format
  `ddd d MMM`, no seconds).
- Built-in **System Tray: removed** (otherwise every app icon shows twice), but see risk R1.

---

## 2. Items shown

### 2.1 App icons (StatusNotifierItem)

Any app that registers with `org.kde.StatusNotifierWatcher` (kded6). That covers Qt/KDE apps,
Electron (Discord, Slack, VS Code), Steam, Telegram, and legacy XEmbed icons through
`xembedsniproxy`.

| SNI property / signal                  | Used for                                               |
|----------------------------------------|--------------------------------------------------------|
| `Id`                                   | **stable key** for saved order/visibility (not the D-Bus service name, which has a PID) |
| `Category`                             | default ordering: ApplicationStatus → Communications → SystemServices → Hardware |
| `Status` (Passive/Active/NeedsAttention) | Passive → hidden into overflow; NeedsAttention → attention icon + small accent dot |
| `IconName` + `IconThemePath`, `IconPixmap` | icon (theme name preferred, pixmap fallback)       |
| `AttentionIconName/Pixmap`, `OverlayIconName/Pixmap` | attention state, overlay badge            |
| `Title`, `ToolTip`                     | tooltip (title bold + subtitle)                        |
| `ItemIsMenu`, `Menu`                   | left click opens the menu instead of `Activate`        |
| `NewIcon`, `NewStatus`, `NewToolTip`, `NewTitle`, `NewAttentionIcon`, `NewOverlayIcon` | live refresh |

Mouse mapping (same as macOS where possible):

| Input          | Action                                                                |
|----------------|-----------------------------------------------------------------------|
| Left click     | `ItemIsMenu` → our menu; otherwise `Activate(x, y)`                    |
| Right click    | our menu (from `Menu` path); if the app has no `Menu`, `ContextMenu(x, y)` (app draws its own) |
| Middle click   | `SecondaryActivate(x, y)`                                             |
| Wheel          | `Scroll(delta, "vertical"/"horizontal")`                              |

### 2.2 Native extras (QML only, no SNI)

These are Plasma applets inside the built-in tray, not SNI items, so removing the tray
removes them. We provide macOS-style replacements for the ones that belong in a menu bar.
Each can be turned off in settings.

| Extra        | Backend (same modules Tahoe already uses)               | Click → dropdown                     |
|--------------|---------------------------------------------------------|--------------------------------------|
| Battery      | `org.kde.plasma.private.battery` (`BatteryControlModel`) + `batterymonitor` (`PowerProfilesControl`) | %, power source, time left, Energy Mode, "Battery Settings…" |
| Wi-Fi        | `org.kde.plasma.networkmanagement`                      | on/off, network list, "Network Settings…" |
| Sound        | `org.kde.plasma.private.volume`                         | slider + output devices               |
| Bluetooth    | `org.kde.bluezqt` (off by default, Tahoe covers it)      | on/off, paired devices                |
| Now Playing  | `Mpris2Model` (off by default)                          | shows only while something plays      |

Icons are monochrome symbolic (`battery-070-symbolic`, `network-wireless-signal-good-symbolic`,
…). Battery optionally shows the percentage as text next to the icon (macOS option).

Not replaced (stay in System Settings / Tahoe): Clipboard, Vaults, Disks & Devices,
Display Configuration, Weather, Printers.

---

## 3. C++ module `io.github.itsmefdil.statusbar`

```
plugin/
├── CMakeLists.txt
├── statusbarplugin.cpp        # qt_add_qml_module, registers types
├── dbustypes.h/.cpp           # marshalling: IconPixmap a(iiay), ToolTip (sa(iiay)ss),
│                              #   DBusMenu layout (ia{sv}av), item properties a(ia{sv})
├── sniwatcherclient.h/.cpp    # RegisterStatusNotifierHost, Registered/Unregistered signals,
│                              #   RegisteredStatusNotifierItems; survives kded6 restarts
├── statusnotifieritem.h/.cpp  # one QObject per app: properties + Activate/ContextMenu/…
├── sniitemsmodel.h/.cpp       # QAbstractListModel exposed to QML (QML_ELEMENT)
├── sniproxymodel.h/.cpp       # order + Visible/Overflow/All filtering from the settings
└── dbusmenumodel.h/.cpp       # one menu level as a list model, AboutToShow, Event("clicked")
```

### 3.1 `SniItemsModel` (what QML sees)

| Role            | Type    | Notes                                                    |
|-----------------|---------|----------------------------------------------------------|
| `itemId`        | string  | SNI `Id`                                                 |
| `title`         | string  |                                                          |
| `category`      | string  |                                                          |
| `status`        | enum    | Passive / Active / NeedsAttention                        |
| `icon`, `attentionIcon` | string or QIcon | theme name when the icon is in the system theme, else QIcon |
| `overlayIcon`   | QIcon   |                                                          |
| `iconIsMonochrome`, `iconIsSymbolic` | bool | see §3.3                        |
| `iconMask`, `iconAccent` | QIcon | template-with-accent icons only (§3.3)          |
| `iconRevision`  | int     | bumps on every icon refresh                              |
| `toolTipTitle`, `toolTipText` | string |                                                |
| `hasMenu`, `itemIsMenu` | bool |                                                       |
| `menu`          | object  | `DBusMenuModel*`, created lazily on first open           |

Invokables: `activate(index, x, y, window)`, `secondaryActivate(index, x, y, window)`,
`contextMenu(index, x, y)`, `scroll(index, delta, orientation)`. `window` is `Window.window`
from QML; on Wayland it is used to request an xdg-activation token, which is handed to the
app with `ProvideXdgActivationToken` before `Activate` (same as the built-in tray), so the app
is allowed to raise its window.

Actions take the item's `entry` (not a row), so they work through any proxy.
Sorting/visibility is done by `SniProxyModel` (§8), one instance per bar section.

### 3.2 `DBusMenuModel`

- Protocol `com.canonical.dbusmenu`: `GetLayout(parent, depth=1, props)`, `AboutToShow(id)`,
  `Event(id, "clicked"|"opened"|"closed", …)`, signals `LayoutUpdated`,
  `ItemsPropertiesUpdated`.
- Roles: `label` (mnemonic `_` stripped), `enabled`, `visible`, `isSeparator`, `iconName`,
  `iconData` (PNG → image provider), `toggleType` (none/checkmark/radio), `toggleState`,
  `hasSubmenu`, `shortcut` (rendered as text, e.g. `Ctrl+Q`).
- QML creates one `DBusMenuModel` per visible level (`service`, `menuPath`, `parentId`);
  a submenu page is simply a new model with the row's id as `parentId`.
- Fetches one level at a time (`depth = 1`) so huge app menus stay fast.

### 3.3 Icons (monochrome)

macOS menu bar icons are template images: one color, follows light/dark. Tray icons here come
in four kinds, measured on real apps:

| Kind | Example | How it is shown in `auto` mode |
|------|---------|-------------------------------|
| Theme icon name (`-symbolic` preferred) | Discover `update-low` | name passed to `Kirigami.Icon` as a **string**, so symbolic SVGs are recolored by the theme (`ColorScheme-Text` follows the panel, `ColorScheme-Accent` stays) |
| Grayscale pixmap | white or gray app glyphs | `isMask` + panel text color |
| Gray glyph + colored accent (≤ 40% colored) | Telegram plane + unread dot (35%), Slack `#` + status dot (26%) | C++ splits it once into a gray mask (tinted) and an accent layer (kept) |
| Colorful | a full-color app badge or logo | original colors |

- C++ decides once per icon change (`SniTypes::isMonochrome`, `splitTemplate`, `themeIconName`);
  QML only picks a source. No image provider, no `MultiEffect`, no per-frame work.
- Setting `monochromeMode`: `auto` (default), `all` (mask everything; colorful badges become
  solid blocks, so only for users who want strict uniformity), `none`.
- Lesson: passing a `QIcon` for a symbolic theme icon renders the light-theme Breeze variant
  (dark glyph on a dark panel); it must be passed by name.

---

## 4. QML plasmoid

```
package/
├── metadata.json                 # X-Plasma-API-Minimum-Version 6.0
└── contents/
    ├── config/main.xml, config.qml
    └── ui/
        ├── main.qml              # PlasmoidItem, preferredRepresentation = compact (the bar is the compact rep)
        ├── StatusBar.qml         # RowLayout: chevron, app items, extras
        ├── theme/Tokens.qml      # singleton, same pattern as Tahoe
        ├── SniButton.qml         # one app icon: highlight, tinting, attention dot, mouse mapping
        ├── OverflowChevron.qml   # "‹" / "›"
        ├── menu/
        │   ├── MenuPopup.qml     # PlasmaCore.Dialog anchored to the button + StackView (drill-down)
        │   ├── MenuPage.qml      # one level: DBusMenuModel + rows, keyboard, "‹ Title" header on submenus
        │   └── MenuRow.qml       # check column, icon, label, shortcut, › chevron, separator
        ├── extras/
        │   ├── BatteryExtra.qml, WifiExtra.qml, SoundExtra.qml, BluetoothExtra.qml, MediaExtra.qml
        │   └── pages/            # dropdown content per extra
        └── config/
            ├── ConfigBase.qml    # declares every cfg_ key once (no warnings on any page)
            ├── ConfigItems.qml   # every known item: Show / Hidden / Never, keep colors, ↑/↓ order, forget
            └── ConfigAppearance.qml  # icon size, spacing, icon colors, auto-collapse
```

### Overflow (hidden items)

Bartender style, not a popup: clicking `‹` **slides the hidden icons in inline** to the left of
the chevron (width + opacity, 220 ms OutCubic); the chevron rotates to `›`. It collapses again
after 10 s without hover, or on a second click. Passive items always live here.

---

## 5. Design tokens

### Size

| Token            | Value | Notes                                                |
|------------------|-------|------------------------------------------------------|
| `iconSize`       | auto  | 90% of the height the panel gives the widget, rounded to even, clamped 14–28. Measured: a 30 px panel gives the widget 22 px → 20 px, equal to Tahoe's glyph (user's Tahoe icon size 90%). Fixed 14–28 in settings |
| `itemPadding`    | 6     | horizontal, each side → item ≈ 28 px wide            |
| `itemSpacing`    | 2     | between items                                        |
| `highlightRadius`| 6     | hover/open highlight                                 |
| `highlightInset` | 0     | the highlight fills the bar height, like macOS       |
| `menuRadius`     | 12    | Tahoe menus are rounder than older macOS             |
| `menuPadding`    | 5     |                                                      |
| `menuRowHeight`  | 24    | separator row 9                                      |
| `menuRowRadius`  | 6     |                                                      |
| `menuMinWidth`   | 200   | max 360, long labels elide                           |
| `dropdownWidth`  | 300   | native extras dropdowns                              |

### Color (follows the Plasma color scheme)

| Token            | Dark                 | Light                |
|------------------|----------------------|----------------------|
| `iconColor`      | `Kirigami.Theme.textColor` | same           |
| `highlight`      | white 16%            | black 10%            |
| `highlightOpen`  | white 22%            | black 14%            |
| `menuRowHover`   | `Kirigami.Theme.highlightColor`, text = `highlightedTextColor` | same |
| `separator`      | white 10%            | black 10%            |
| `textSecondary`  | text 55%             | text 50%             |
| `attentionDot`   | `Kirigami.Theme.highlightColor` (setting: red) |       |

Menus use the Plasma dialog background (KWin blur), same as Tahoe's popup.

### Typography

| Use            | Size | Weight   |
|----------------|------|----------|
| menu row       | 13   | Normal   |
| shortcut       | 13   | Normal, `textSecondary` |
| menu header (app title, optional) | 11 | DemiBold, `textSecondary` |
| battery % text | 12   | Normal   |

---

## 6. Motion

| Token     | Duration | Easing   | Used for                                  |
|-----------|----------|----------|-------------------------------------------|
| `fast`    | 100 ms   | OutCubic | hover highlight fade, press               |
| `normal`  | 180 ms   | OutCubic | menu fade-out, icon cross-fade on `NewIcon` |
| `slide`   | 220 ms   | OutCubic | overflow expand/collapse, item add/remove (width) |
| `page`    | 260 ms   | OutQuint | submenu drill-down                        |

Rules:
1. Menus **appear instantly** (macOS does) and fade out with `normal`.
2. The item's highlight stays on while its menu/dropdown is open.
3. When a menu is open, hovering another bar item switches menus without a click (macOS menu bar
   behavior).
4. New/removed SNI items animate their width from/to 0, so neighbours never jump.
5. `Kirigami.Units.longDuration == 0` → all durations 0.

---

## 7. Interaction & accessibility

- Keyboard inside menus: ↑/↓ move, → / Enter opens submenu, ← / Esc goes back, Enter activates,
  typing a letter jumps to the next row starting with it.
- Every button: `Accessible.name` = tooltip title, `Accessible.role` = Button / MenuItem.
- Strings in `i18n()`, English only (same as Tahoe).

---

## 8. Configuration

**Items** page
- Every item seen so far (remembered by key even when the app is closed, with a "Not running"
  label and a *Forget* button). Each: **Show** / **Hidden** (overflow) / **Never**, plus
  **Keep colors** (per-app `monochromeMode = none`).
- Order with ↑/↓ buttons (↑ = further left in the bar). Drag-and-drop in the bar itself is a
  possible later addition.
- The page runs its own `SniItemsModel` to show live icons with the same tinting as the bar.

**Appearance** page
- Icon size (14–22 px), space between icons (0–8 px), app icon colors (Automatic / Monochrome
  for all / Original colors, with a one-line explanation), collapse hidden icons after N seconds
  (0 = never).

Config keys (`main.xml`): `itemOrder`, `hiddenItems`, `neverItems`, `keepColorItems`,
`knownItems` (`key<TAB>title`), `monochromeMode`, `iconSize`, `itemSpacing`, `autoCollapse`.

**Item key** = SNI `Id`, or the title when an app has no `Id`. Display name = `Title`, or the
key tidied up (`Slack_status_icon_1` → "Slack status icon"). The tooltip title is *not* used:
apps put live data in it (unread counts like "Telegram Desktop (12)", "You have unread messages"), which would
rewrite the config on every new message.

---

## 9. Build, install, distribution

```
KdeStatusBar/
├── CMakeLists.txt        # ECM + Qt6 Core/DBus/Gui/Quick; installs the QML module and the package
├── plugin/               # §3
├── package/              # §4
├── tests/                # QtTest: marshalling now; model + DBusMenu against a fake SNI later
├── scripts/
│   ├── common.sh         # shared paths
│   ├── install.sh        # user install (see below)
│   ├── reload.sh         # install + restart plasmashell
│   ├── preview.sh        # plasmawindowed, runs next to the real tray (multiple hosts are allowed)
│   ├── test.sh           # ctest + qmllint
│   ├── build.sh          # cmake configure + build into ./build
│   └── package.sh        # source tarball for releases (M5)
├── docs/DESIGN.md
├── README.md
└── LICENSE
```

**User install without sudo (default for development):**
- QML module → `~/.local/lib/qml/io/github/itsmefdil/statusbar/`
- `~/.config/plasma-workspace/env/kdestatusbar.sh` exports
  `QML_IMPORT_PATH=$HOME/.local/lib/qml:$QML_IMPORT_PATH` (sourced by the Plasma session at login;
  one re-login needed the first time).
- Plasmoid package → `kpackagetool6 --install package/`.

**System install:** `cmake --install build --prefix /usr` (for distro packages / AUR later).

**KDE Store:** a `.plasmoid` cannot contain a compiled `.so`, so the Store page can only link to
GitHub releases with build instructions. Releases = GitHub tag + source tarball (same release
workflow as TodoSidebar).

If the QML module is missing, the plasmoid shows a single warning icon with "Status Bar plugin
not installed" instead of failing silently.

---

## 10. Risks (to verify in M0)

| #  | Risk | Plan |
|----|------|------|
| R1 | **Notification popups** are served by the Notifications applet that lives inside the built-in tray. | **Resolved (M4)**: without the applet, plasmashell still shows popups but pins them at (0,0), ignoring *Popup position* (seen by the user after removing the tray). Adding `org.kde.plasma.notifications` to the panel standalone fixes it; README step 3. |
| R2 | `Activate(x, y)` needs global coordinates; on Wayland a panel item does not know its screen position exactly. | Use the panel's screen geometry + item position (`Plasmoid.containment` / `mapToGlobal`). Most apps ignore x/y anyway. |
| R3 | Apps without a `Menu` path need `ContextMenu(x, y)` and draw their own (non-macOS) menu, which may be placed oddly on Wayland. | Accept; list such apps in README. |
| R4 | Two hosts while developing (built-in tray + ours) → `Activate` would fire from both only if both are clicked, so this is safe; but duplicated icons are expected in preview. | Document. |
| R5 | `QML_IMPORT_PATH` via the env script only applies after re-login. | `reload.sh` restarts plasmashell with the variable set for the current session too. |

---

## 11. Milestones

| #  | Scope | What you can try |
|----|-------|------------------|
| M0 | **Spike**: CMake scaffold, `SniWatcherClient` + `SniItemsModel` (icons in color), bare row of icons in `plasmawindowed`; left click = `Activate`. Verify R1, R2. | real app icons appear, clicking Telegram/Discord opens them |
| M1 | `DBusMenuModel` + `MenuPopup`/`MenuView`/`MenuRow`, right click / `ItemIsMenu`, checkmarks, radio, submenus, separators, icons | right-click menus in macOS style |
| M2 | macOS styling: tokens, monochrome icons (`isMask`), hover/open highlight, menu-switch-on-hover, attention dot, tooltips, add/remove animation | looks finished for app icons |
| M3 | Overflow chevron + Items/Appearance settings (Show/Hidden/Never, order, keep colors) | tidy bar with only chosen icons |
| M4 | Native extras: Battery, Wi-Fi, Sound (then Bluetooth, Now Playing) with dropdowns | built-in tray can be removed |
| M5 | Tests, `scripts/`, README + screenshots, release workflow, panel setup guide | v1.0.0 |

---

## 12. Implementation notes

### M0 — Spike (done)
- Scaffold: CMake + ECM (`ecm_add_qml_module`), Qt 6.10, KF6 WindowSystem ≥ 6.19
  (`KWaylandExtras::xdgActivationToken`). Builds with no warnings.
- `SniWatcherClient` registers `org.kde.StatusNotifierHost-<pid>-kdestatusbar<n>` (unique next to
  plasmashell's own host), reads `RegisteredStatusNotifierItems`, follows
  Registered/Unregistered, and re-syncs when kded6 restarts.
- `StatusNotifierItem` fetches everything with one `GetAll`; New* signals and
  `PropertiesChanged` are coalesced (30 ms) into one refresh. Falls back to the
  `org.freedesktop.StatusNotifierItem` interface name when `org.kde.*` does not answer.
  Rows are only inserted after the first fetch, so QML never shows an empty icon.
- `Activate` failing (method not implemented) falls back to `ContextMenu`, like the built-in tray.
- `main.qml` loads `StatusBar.qml` through a `Loader`; when the C++ module is missing a warning
  icon with a tooltip is shown instead of an empty widget. The same component is used as full
  representation so `plasmawindowed` previews the bar.
- Verified live: all 7 running SNI items (theme icons, `IconThemePath` icons, raw pixmaps, the
  ayatana path `/org/ayatana/NotificationItem/systray`) show up in `scripts/preview.sh`.
- **R1** (notifications): the notification server is owned by plasmashell through the
  Notifications applet inside the tray (configured as a tray child in
  `plasma-org.kde.plasma.desktop-appletsrc`). To be confirmed in M4 when the tray is actually
  removed; fallback A (standalone Notifications applet) stays the plan.
- **R2** (click coordinates): confirmed inaccurate on Wayland — `mapToGlobal` returns
  window-local values (the window position is unknown to Qt). Accepted: our menus are anchored by
  the compositor, and only apps drawing their own `ContextMenu` would use x/y.
- Left click → `Activate` with an xdg-activation token raises the app window (confirmed by the
  user with Telegram/Slack).

### M1 — Menus (done)
- `DBusMenuModel` (C++): one level per model; `AboutToShow` then `GetLayout(parent, 1)`;
  `LayoutUpdated` / `ItemsPropertiesUpdated` trigger a debounced re-fetch; `Event(id, "clicked")`,
  `"opened"` / `"closed"` per level. Mnemonics `_` stripped (`__` → `_`), shortcuts shown as
  `Ctrl+Q`, invisible items dropped, leading/trailing/double separators removed.
- Verified against every running app with `build/bin/menudump` (dev tool, `tests/menudump.cpp`):
  checkmarks, disabled rows, shortcuts, icons, and Slack's *Troubleshooting* submenu all parse.
- Right click, or left click on `ItemIsMenu` items, opens our menu when the item exports one;
  otherwise `ContextMenu(x, y)` lets the app draw its own.
- **Activate not implemented** (ayatana/libappindicator, e.g. the `systray` item): the item emits
  `activateUnsupported` and the bar opens its menu, so left click is never a no-op.
  `ProvideXdgActivationToken` failures are expected for non-KDE apps and not logged.
- `MenuPopup` = `PlasmaCore.Dialog` (`AppletPopup`, `hideOnWindowDeactivate`): theme background +
  blur, anchored to the button by Plasma. The window is shown only once the first page has its
  final size (the page computes its height itself; `Column.implicitHeight` lags one frame), so it
  never opens empty and jumps. Pages are cleared *after* the window hides, otherwise the Dialog
  warns "trying to show an empty dialog".
- Clicking the same bar item again closes the menu (300 ms guard against the deactivate+click race,
  same trick as TodoSidebar).
- Submenus drill down inside the same window (decision 1): "‹ Title" header row, slide 260 ms.
- Keyboard: ↑/↓ (skips separators/disabled), → / Enter / Space, ← / Esc back, Esc on root closes.
- Checked by rendering real app menus in the preview window.
- Still to check in the real panel: focus/close-on-outside-click behavior (only testable with a
  real click; an automated open is not given focus by KWin).

### M2 — macOS styling (done)
- Icons: see §3.3 (auto monochrome with theme names, grayscale masks and template+accent split).
- Bar is a horizontal `ListView`: new items fade/grow in (`slide`), removed items fade out
  (`normal`), neighbours slide (`displaced`).
- Hover highlight `Tokens.highlight`; while the item's menu is open it stays on with
  `highlightOpen`. Tooltips are suppressed while any menu is open.
- **Menu switch on hover**: with a menu open, pointing at another item that has a menu opens it.
  The window stays up; the new page keeps the previous size (`placeholderWidth/Height`) until its
  items arrive, so there is no shrink/flicker. Deferred clears are guarded by a `generation`
  counter so a quick close → reopen never wipes the new page.
- `NeedsAttention`: the attention icon if the app has one, plus a 6 px accent dot at the icon's
  top-right corner.
- Config key `monochromeMode` (auto/all/none) in `main.xml`; the settings page comes in M3.
- `scripts/dev-hook-bar.py`: renders the bar in all three modes to PNG for review.

### M3 — Overflow + settings (done)
- `SniProxyModel` (C++, unit-tested): Visible / Overflow / All sections; Never items are dropped;
  Passive items always go to Overflow; saved order first, new items after by category
  (ApplicationStatus → Communications → SystemServices → Hardware) then title. Uses Qt 6.10's
  `begin/endFilterChange()` (falls back to `invalidateFilter()` on older Qt).
- Bar layout: `[hidden icons][‹][visible icons]`. The hidden list sits in a clip whose width
  animates 0 ↔ content (`slide`), fading in; the chevron rotates to `›`. It collapses after
  `autoCollapse` seconds without the pointer on the bar (never while a menu is open) and when the
  overflow becomes empty.
- The chevron is always shown as the bar's handle (dimmed when nothing is hidden): **right click
  on it opens Configure Status Bar…** (`Plasmoid.internalAction("configure")`). Every other spot
  of the bar is an app icon whose right click is the app's menu, so Plasma's own widget context
  menu is otherwise unreachable (user report: no Configure on right click).
- Both lists share one delegate; `activateUnsupported(entry)` finds the button in either list.
- The bar records every app in `knownItems` the first time it is seen (title updates rewrite it;
  live tooltip text never does).
- Verified by rendering the bar and the settings page in the preview window.

### M4 — Native extras (done)
- `backends/`: Network, Bluetooth, Sound and Media are KdeControlPanelTahoe's backends (Network
  adds `PlasmaNM.ConnectionIcon` for the bar icon, Sound adds a volume icon). `BatteryBackend` is
  new: `BatteryControlModel` (percent, state, plugged in, smoothed remaining time) and
  `PowerProfilesControl` (Low Power / Balanced / High Performance).
- `Backends.qml` loads only the enabled extras, each with `Qt.createComponent`, so a missing
  package hides just that item. Before a backend is destroyed (extra turned off) it emits
  `aboutToRemove`; if its dropdown is open the popup is dismissed and cleared first (otherwise the
  page's bindings hit a destroyed object).
- `MenuPopup.openContent(button, component, props)`: the same window shows app menus and extra
  dropdowns, so hover-switching works across both.
- Shared dropdown controls in `controls/`: `DropdownPage`, `DropdownHeader` (bold title + switch
  or value), `ActionRow` (menu-row look; optional round badge that turns accent when active,
  check/radio, trailing text/icon), `SectionLabel`, `DropdownSeparator`, `StatusSlider` (Tahoe's
  slider).
- Bar order (left → right, like macOS): Now Playing (only while a player exists), Bluetooth,
  Sound, Battery (percentage left of the icon), **Wi-Fi last**, next to Control Center. Sound: wheel = ±5 %, middle click = mute. Now Playing: middle click =
  play/pause. Battery percentage text is optional.
- Wi-Fi dropdown: connected network as accent badge, "Other Networks" (max 10) with signal icons
  and locks, inline password field + Join for new secured networks; scans on open and every 10 s.
- Config: `extras` (default `network,sound,battery`), `batteryPercent`; "System items" section on
  the Items page.
- Verified by rendering with live data in the preview window.
- Sizing fixes after user feedback ("order not like macOS, sizes inconsistent and small"):
  automatic icon size from the panel thickness; `roundToIconSize: false` on every bar icon
  (Kirigami rounds 18 px down to 16 px by default, which made symbolic glyphs look small and
  uneven); optical scale 1.35× for the wide battery glyph and 1.2× for Wi-Fi (its glyph fills
  only the lower part of its box); the battery percentage uses the system font size.
- Second round ("still small, not bold enough", compared with Tahoe's glyph next to it): theme
  symbolic icons are thin and padded, so the system items now use **bundled glyphs** in
  `package/contents/icons/` drawn like SF Symbols on a 24 px grid with 2.2 px strokes
  (`sb-wifi-0..3`, `sb-wifi-off`, `sb-volume-0..3`, `sb-volume-muted`, `sb-bluetooth`,
  `sb-bolt`; inactive Wi-Fi arcs at 30 % opacity, which the mask keeps). Wired/VPN connections
  still use the theme icon. The battery is drawn in QML (`BatteryGlyph`): 45 % outline + nub,
  white fill to the charge level, red at ≤ 20 % on battery, bolt cut out in the panel color
  while plugged in.
- Third round ("still not OK"): logged the real geometry in the panel — the widget gets 22 px,
  not the panel's 30 px, so 65 % gave 14 px. Auto size is now 90 % of the widget height (20 px),
  matching the user's Tahoe icon (90 %). Hover highlight fills the bar height.
- Battery body enlarged to 1.45 × 0.7 of the icon size (29 × 14 px at 20 px) after "battery still
  feels small".
- The files carry an `sb-` prefix: a file named `bluetooth.svg` rendered as a solid square
  (it collided with the theme icon lookup), the prefixed name renders correctly.

### M5 — Release (done)
- Version 1.0.0. README screenshots come from `scripts/screenshot.sh`, which renders
  `dev/demo/Shots.qml` (mock backends, made-up apps/networks/devices/media) in the preview
  window, so no personal data is published. Review screenshots taken from the real system during
  M0–M4 were deleted before the first commit.
- CI (`.github/workflows/ci.yml`): builds the C++ module and runs the tests in an Arch Linux
  container (Ubuntu runners have no KF6). Release (`release.yml`, on `v*` tags): same build, then
  attaches a source tarball and the QML package (`.plasmoid`) to a GitHub Release. The
  `.plasmoid` alone is not enough (it needs the C++ module), which the release notes say.

---

## 13. Open decisions

1. ~~Submenus~~: drill-down inside one popup (implemented in M1).
2. **Notifications**: keep a bell item in the bar, or nothing (macOS has no bell; notification
   history would open from the clock in macOS).
3. **Clock**: use the built-in Digital Clock (proposed) or add a macOS-style clock extra later.
4. ~~Monochrome by default~~: `auto` (M2): only icons that are already gray (or gray + accent)
   are tinted; colorful ones keep their colors. Per-app override comes with the M3 settings.
