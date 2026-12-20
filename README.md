# Dotmatrix

A monochrome dot-matrix desktop shell for **Hyprland**, built with [Quickshell](https://quickshell.org).

Black, white and one red. Clocks, meters and even album covers are drawn with dots. One island at the top of the screen changes shape to show what is going on: music, volume, a new notification, a timer, a screenshot you just took.

![Desktop](docs/desktop.jpg)

## Contents

- [What is inside](#what-is-inside)
- [Screenshots](#screenshots)
- [Requirements](#requirements)
- [Install](#install)
- [Keybinds](#keybinds)
- [How it works](#how-it-works)
- [Settings](#settings)
- [Commands for scripts](#commands-for-scripts)
- [Troubleshooting](#troubleshooting)
- [Uninstall](#uninstall)

## What is inside

- **Island.** A capsule at the top center of every monitor. It shows the time and the track that is playing, and grows when you hover it.
- **Side panels.** The left panel has an analog clock, a calendar, network, memory and CPU. The right one has the music player, an audio visualizer, the weather and a large dot clock.
- **Control center.** Wi-Fi, Bluetooth, sound, microphone, night light, do not disturb, game mode, volume and brightness, timers and notifications.
- **Command bar.** Starts apps and works as a calculator, clipboard history, emoji picker and wallpaper picker.
- **Workspace map.** Every workspace with its windows drawn to scale. You can drag a window to another workspace.
- **Dock.** Hidden at the bottom edge and slides up when the mouse touches the edge.
- **Big player.** The album cover is redrawn as a dot matrix.
- **Lock screen.** Uses your normal login password (PAM).
- **Power menu, polkit password prompt, keybind cheatsheet.**
- **Live wallpaper.** Three animated shader scenes. Rendering pauses when a window is fullscreen.
- **Light strip.** A thin red line at the bottom edge that reacts to notifications, downloads and charging.
- **Two languages.** The interface is in English or Russian.

## Screenshots

| Island (hover) | Control center |
|---|---|
| ![Island](docs/island.png) | ![Control center](docs/control-center.png) |

| Command bar: calculator | Command bar: emoji |
|---|---|
| ![Calculator](docs/launcher-calc.png) | ![Emoji](docs/launcher-emoji.png) |

| Wallpaper picker | Big player |
|---|---|
| ![Wallpapers](docs/wallpapers.png) | ![Player](docs/player.png) |

| Dock | Island with a timer |
|---|---|
| ![Dock](docs/dock.png) | ![Timer](docs/island-timer.png) |

**Power menu**

![Power menu](docs/power-menu.jpg)

**Keybind cheatsheet (Super + /)**

![Cheatsheet](docs/cheatsheet.jpg)

**Lock screen**

![Lock screen](docs/lock.jpg)

## Requirements

- Hyprland. Both config styles work: the Lua config (`hyprland.lua`) and the classic one (`hyprland.conf`).
- Quickshell 0.3 or newer.
- PipeWire, NetworkManager and BlueZ for the sound, network and Bluetooth tiles.
- Fonts: IBM Plex Mono, Material Symbols Rounded, Doto and an emoji font.
- Tools used by single features:

| Tool | Used for |
|---|---|
| `grim`, `slurp`, `wl-clipboard` | screenshots |
| `cliphist` | clipboard history |
| `wf-recorder` | screen recording |
| `tesseract` | copying text from the screen (OCR) |
| `hyprpicker` | color picker |
| `hyprsunset` | night light |
| `brightnessctl` | brightness slider |
| `cava` | audio visualizer |
| `libqalculate` (`qalc`) | unit and currency conversion in the calculator |
| `playerctl` | media keys |
| `inotify-tools` | showing new screenshots in the island |
| `jq`, `curl` | weather and helper scripts |

The installer below takes care of all of this on Arch Linux. On other distros, install the same packages under their local names.

## Install

One command:

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/notrakd/dotmatrix-hyprland/main/install.sh)
```

Or clone it yourself:

```sh
git clone https://github.com/notrakd/dotmatrix-hyprland ~/.config/quickshell/dotmatrix
~/.config/quickshell/dotmatrix/install.sh
```

The installer:

1. clones the repo to `~/.config/quickshell/dotmatrix` (when started with the one command);
2. installs the packages with `pacman`, plus the Material Symbols font from the AUR if you have `yay` or `paru`;
3. downloads the Doto font into `~/.local/share/fonts/dotmatrix` if you do not have it;
4. adds one line to your Hyprland config that loads the keybinds and starts the shell. It keeps a backup next to it as `*.before-dotmatrix`.

Then log out and back in.

### Connect it to Hyprland by hand

The installer does this for you. If you prefer to do it yourself, the `hypr` folder has a ready file with autostart and every keybind. Add one line to your config.

**Lua config** (`~/.config/hypr/hyprland.lua`):

```lua
dofile(os.getenv("HOME") .. "/.config/quickshell/dotmatrix/hypr/dotmatrix.lua")
```

**Classic config** (`~/.config/hypr/hyprland.conf`):

```ini
source = ~/.config/quickshell/dotmatrix/hypr/dotmatrix.conf
```

Then log out and back in. To try it without logging out, run:

```sh
qs -c dotmatrix
```

### If you already use another bar or shell

Stop it first, otherwise two bars and two notification servers will fight. For example, remove `exec-once = waybar` or the autostart line of your old Quickshell config. Remove any of your own keybinds that use the same keys as `hypr/dotmatrix.*`, or change the keys in that file.

### Update

```sh
cd ~/.config/quickshell/dotmatrix && git pull
```

Then press `Ctrl + Super + R` to restart the shell.

## Keybinds

These come from `hypr/dotmatrix.lua` and `hypr/dotmatrix.conf`. Change them there. Press `Super + /` to see every keybind that has a description, including your own.

### Shell

| Keys | Action |
|---|---|
| `Super` (tap and release) | Command bar: apps and calculator |
| `Super + V` | Clipboard history |
| `Super + .` | Emoji |
| `Super + Tab` | Workspace map |
| `Super + N` | Control center on the focused monitor |
| `Super + M` | Big player |
| `Super + G` | Game mode |
| `Super + J` | Hide or show the island |
| `Super + A` | Pin or unpin the dock |
| `Super + /` | Keybind cheatsheet |
| `Ctrl + Alt + Delete` | Power menu |
| `Ctrl + Super + T` | Wallpaper picker |
| `Super + Alt + N` | Next wallpaper scene |
| `Ctrl + Super + Shift + D` | Night light on or off |
| `Ctrl + Super + R` | Restart the shell |
| `Super + L` | Lock the screen |

### Utilities

| Keys | Action |
|---|---|
| `Super + Shift + S` | Screenshot of a region. Saved to `~/Pictures/Screenshots` and copied. |
| `Print` | Screenshot of the monitor, copied to the clipboard |
| `Super + Shift + X` | Copy the text inside a region (OCR) |
| `Super + Shift + T` | Translate the text inside a region in Google Translate |
| `Super + Shift + A` | Search a region with Google Lens |
| `Super + Shift + C` | Pick a color, copied as `#RRGGBB` |
| `Super + Shift + R` | Record a region. Press again to stop. |
| `Super + Shift + Alt + R` | Record the whole monitor with sound |

### Media keys

Volume, mute, microphone mute, play/pause, next, previous and brightness keys work too. The island shows the new volume.

### Mouse

| Where | Action |
|---|---|
| Island: hover | Expand it |
| Island: left click | On the music: open the big player. Elsewhere: keep it expanded. |
| Island: right click | Control center on that monitor |
| Island: middle click | Play or pause |
| Island: wheel | Volume. Over the track: seek. |
| Island: workspace dots | Go to that workspace |
| Status capsule (top right) | Click: control center. Wheel: volume. Middle click: mute. |
| Tray capsule (top left) | Click: open the app. Right click: its menu. Red cross on hover: quit the app completely. |
| Bottom edge of the screen | Show the dock |
| Dock | Click: focus or start. Middle click: new window. |

## How it works

### Island

The island lives at the top center of every monitor and takes the shape that fits what is happening:

- **compact**: time, plus the track if music is playing;
- **full** (hover or click): date, dot clock, weather, the track with seek bar and buttons, CPU, RAM, volume, battery, network speed and a forecast for the next 24 hours;
- **short events**, shown for a moment:
  - volume and keyboard layout changes;
  - a new notification;
  - copied text;
  - a fresh screenshot with a preview (click to open it);
  - a Bluetooth device connected or disconnected;
  - a charger plugged in;
  - a finished timer;
- **long events**, shown while they last:
  - screen recording (red dot and time; click to stop);
  - a running timer;
  - downloads and system updates.

A red ring around the unread counter means the microphone or the camera is in use right now. When a window is fullscreen the island hides; move the mouse to the top edge to bring it back.

### Command bar

Tap `Super` and release it without pressing anything else. The bar opens at the bottom of the screen. `Tab` switches between its four tabs:

1. **Apps.** Type to search. Apps you start often move up.
2. **Clipboard.** History from `cliphist`. `Enter` copies the entry again.
3. **Emoji.** Search by English name. `Enter` copies the emoji.
4. **Wallpaper.** Live previews of the three scenes.

**Calculator.** In the apps tab, start with `=`, for example `=12*7+1`. Plain math is solved on the spot. Anything else goes to `qalc`, so `=100 usd to eur` and `=5 km to miles` work too. `Enter` copies the result.

Arrows move the selection and `Esc` closes the bar.

### Control center

Open it with `Super + N`, a right click on the island, or a click on the status capsule. It opens on the monitor where you called it.

- **Top row:** uptime, lock, sleep, log out, reboot and power off. The last three need a second click to confirm.
- **Tiles:**
  - Wi-Fi, Bluetooth, sound, microphone;
  - night light (`hyprsunset` at 4300 K);
  - do not disturb (the island and the light strip stay quiet);
  - game mode;
  - screenshot;
  - wallpaper.
- **Sliders:** volume and screen brightness.
- **Timer:** 5 or 15 minutes, pomodoro (25 minutes of work, 5 of break) and a stopwatch. A running timer shows in the island.
- **Notifications:** click one to run its action, the cross removes it.

### Workspace map

`Super + Tab` shows every workspace with its windows to scale.

- Click a window to jump to it.
- Drag a window onto another workspace to move it there.
- Keys `1` to `9` switch workspaces and `Esc` closes the map.

### Game mode

`Super + G` turns the island into a small dot and hides the side panels, the dock and the light strip. It also pauses the wallpaper.

### Power menu

`Ctrl + Alt + Delete`. Use the arrows and `Enter`, the keys `1` to `5`, or the mouse:

1. lock
2. sleep
3. log out
4. reboot
5. power off

### Lock screen

`Super + L` locks the screen. Type your login password and press `Enter`. Wrong attempts shake the dots and say so. To lock after some idle time, point your idle daemon at the same shortcut. Example for `hypridle`:

```ini
general {
    lock_cmd = qs -c dotmatrix ipc call lock lock
}
```

### Live wallpaper

There are three scenes: **dot field**, **rings** and **terrain**. They are drawn on the GPU at 30 fps, and the frame rate can be changed in the settings. They dim slowly in the evening. The wallpaper stops rendering while a window is fullscreen and in game mode, so games and videos do not lose performance.

## Settings

Everything is in `Settings.qml` at the root of the folder. Edit it and press `Ctrl + Super + R`.

| Setting | Default | What it does |
|---|---|---|
| `language` | `"en"` | `"en"` or `"ru"` |
| `primaryName` | `""` | Monitor for the side panels and the tray, for example `"DP-1"`. Empty means the first one. See `hyprctl monitors`. |
| `dockApps` | kitty, Dolphin, Firefox, Telegram, VS Code | Pinned apps by desktop file id. Apps that are not installed are skipped. |
| `dock` | `true` | Show the dock at all |
| `showPanels` | `true` | Side panels on the primary monitor |
| `showTray` | `true` | Tray capsule next to the island |
| `showWeatherInIsland` | `true` | Weather in the expanded island |
| `weatherCity` | `""` | City for the weather. Empty means it is found by your IP. |
| `workspaceDots` | `5` | Workspace dots in the island |
| `hoverOpenDelay` | `220` | Milliseconds of hover before the island expands |
| `glyph` | `true` | The light strip at the bottom |
| `sounds` | `true` | Short sounds on lock, unlock and finished timers |
| `notificationSound` | `false` | A sound for every notification |
| `wallpaperFps` | `30` | Wallpaper frame rate |
| `screenshotDir` | `~/Pictures/Screenshots` | Where screenshots go |
| `translateTo` | `"en"` | Target language for `Super + Shift + T` |

Colors, fonts and animation speed are in `Theme.qml`.

## Commands for scripts

The shell can be controlled from a terminal or a script:

```sh
qs -c dotmatrix ipc call island toggle            # expand or collapse the island
qs -c dotmatrix ipc call controlCenter toggle     # control center
qs -c dotmatrix ipc call bar apps                 # command bar (also: clipboard, emoji, wallpaper, close)
qs -c dotmatrix ipc call overview toggle          # workspace map
qs -c dotmatrix ipc call session toggle           # power menu
qs -c dotmatrix ipc call lock lock                # lock the screen
qs -c dotmatrix ipc call lock preview             # show the lock screen for 4 seconds without locking
qs -c dotmatrix ipc call dotmatrix timer 25       # start a 25 minute timer
qs -c dotmatrix ipc call dotmatrix stopTimer
qs -c dotmatrix ipc call dotmatrix game           # game mode on or off
qs -c dotmatrix ipc call dotmatrix dnd            # do not disturb on or off
```

`qs -c dotmatrix ipc show` lists everything.

## Troubleshooting

**Nothing appears after `qs -c dotmatrix`.** Run it in a terminal and read the errors. A missing font or an old Quickshell is the usual cause.

**Tapping Super does nothing.** Make sure the line with `SUPER_L` from the `hypr` file is loaded, and that no other bind of yours uses the bare Super key.

**Icons show as squares or words.** Install the Material Symbols Rounded font, then run `fc-cache -f` and restart the shell.

**Notifications go to another daemon.** Only one notification server can run. Stop `mako`, `dunst` or `swaync`.

**The side panels are on the wrong monitor.** Set `primaryName` in `Settings.qml`.

**OCR does not read my language.** Install the tesseract data for it, for example `tesseract-data-deu`. Every installed language is used.

**Google Lens.** `Super + Shift + A` uploads the selected picture to the temporary host uguu.se, because Lens needs a link. Do not use it on private content.

**A warning about the Qt version on start.** Quickshell was built against an older Qt than the one installed. Rebuild or reinstall the `quickshell` package.

## Uninstall

1. Remove the `dofile` or `source` line from your Hyprland config (below the comment `# Dotmatrix shell`).
2. Run:

```sh
rm -rf ~/.config/quickshell/dotmatrix ~/.local/state/dotmatrix ~/.local/share/fonts/dotmatrix
```

## Project layout

```
shell.qml          entry point
Settings.qml       everything you can change
Theme.qml          colors, fonts, motion
Tr.qml             interface texts in English and Russian
modules/           island, panels, control center, command bar, dock, lock, ...
services/          media, audio, network, weather, notifications, timers, ...
components/        dot clock, dot sliders, dot rings, live wallpaper, ...
shaders/           wallpaper and dot-matrix shaders (.frag source and compiled .qsb)
scripts/           screen recording, Google Lens, quitting tray apps, sound generator
assets/            sounds and the emoji list
hypr/              keybinds and autostart for Hyprland (Lua and classic)
```

## License

MIT
