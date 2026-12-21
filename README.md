# GW2 Cursor

A YoloMouse-style cursor overlay for Guild Wars 2 on Linux.

Guild Wars 2 draws its own cursor, and YoloMouse replaces it by hooking
`SetCursor` inside the game. That needs DLL injection and does not work in a
Wine/Proton prefix that is already running. This project takes the route that
works there: a small, click-through, always-on-top X11 window that draws a
cursor image exactly at the pointer position. On KWin such windows sit in the
overlay layer, so the cursor shows above the fullscreen game.

Want to pick the art and size from a tray icon before you launch the game?
Use the companion project:
[gw2-cursor-tray](https://github.com/spacelord666/gw2-cursor-tray).

| File | What it is |
|---|---|
| `gw2-cursor` | The overlay: draws the image at the pointer, hides the game's own cursor, handles the hotkeys. |
| `gw2-cursor-launch.sh` | Optional launcher: reads the saved cursor and size, then starts the overlay. |
| `kwin/gw2cursor/` | Optional KWin script that gives you Ctrl+Alt+3 on KDE Plasma. |

## Requirements

- Linux with X11, or Wayland with XWayland (a Wine/Proton game always has one)
- Python 3 with `python-xlib`

```sh
# Arch / CachyOS
sudo pacman -S python-xlib

# Debian / Ubuntu
sudo apt install python3-xlib
```

Reading the keyboard directly (see *Hotkeys*) additionally needs your user to
be able to read `/dev/input/event*`, which on most distributions means the
`input` group:

```sh
sudo usermod -aG input "$USER"     # log out and back in afterwards
```

## Install

```sh
git clone https://github.com/spacelord666/gw2-cursor.git
cd gw2-cursor
chmod +x gw2-cursor gw2-cursor-launch.sh
ln -sf "$PWD/gw2-cursor" ~/.local/bin/gw2-cursor
ln -sf "$PWD/gw2-cursor-launch.sh" ~/.local/bin/gw2-cursor-launch.sh
```

For the Ctrl+Alt+3 shortcut on KDE Plasma, also install the KWin script:

```sh
mkdir -p ~/.local/share/kwin/scripts/gw2cursor/contents/code
cp kwin/gw2cursor/metadata.json ~/.local/share/kwin/scripts/gw2cursor/
cp kwin/gw2cursor/contents/code/main.js \
   ~/.local/share/kwin/scripts/gw2cursor/contents/code/
```

The launcher reloads the script on every start.

## Add cursor art

No cursor images are included. Point `--cursor` at any `.cur` (32-bit) or
`.png` file, for example a copy of YoloMouse's own set from
`.../drive_c/Program Files/YoloMouse/Cursors`.

Put your art in a folder, such as `./cursors/`, and pass the file:

```sh
gw2-cursor --cursor ./cursors/my-arrow.cur
```

The launcher looks for art in `./cursors` next to the script. These folder
layouts are understood:

| Layout | Style name shown |
|---|---|
| `cursors/<style>-arrow/arrow.cur` | `<style>` at 128 px |
| `cursors/small<NN>/<style>-arrow/arrow.cur` | `<style>` at `NN` px |

If you keep art in another folder, set `GW2_CURSOR_ART` or pass `--cursor`.
YoloMouse's images belong to YoloMouse, so keep them out of the repository.

## The overlay

Start it directly, or with the launcher that reads
`~/.config/gw2-cursor/config`:

```sh
gw2-cursor --cursor /path/to/arrow.cur
gw2-cursor-launch.sh            # uses the saved cursor and size
```

The overlay finds the game window by title (`Guild Wars 2`), draws the cursor
above it, and hides the game's own cursor so you do not see two arrows.

### Hotkeys

| Keys | Action |
|---|---|
| Alt+3 | next cursor style: the same file name in sibling folders, else the other `.cur`/`.png` files next to it |
| F9 | same as Alt+3 (for keyboards where Alt is swallowed) |
| Alt+= (or keypad `+`) | bigger |
| Alt+- (or keypad `-`) | smaller |
| Ctrl+Alt+3 | next style, via the KWin script (KDE Plasma) |
| `kill -USR1 <pid>` | next style, without touching the keyboard |

Ctrl+Alt+3 is the original YoloMouse combination. On some setups the modifier
presses never reach Xwayland or even the input devices, while the game still
gets the bare digit, so Alt+3 and F9 are there as well. Where Ctrl is visible
to the compositor, the KWin script binds Ctrl+Alt+3 and calls the overlay.

The size you set in game is saved to the config file, so the launcher and the
tray use it too.

## Configuration

`~/.config/gw2-cursor/config`, two `key=value` lines:

```ini
cursor=/path/to/cursors/my-arrow.cur
scale=1.2
```

`scale` is the multiple of the file's native size; `1` is 100 %. Delete the
file to start over.

## Command line

```
gw2-cursor --cursor FILE [options]
```

| Option | Meaning |
|---|---|
| `-c`, `--cursor FILE` | The `.cur` or `.png` to draw (required). |
| `-s`, `--scale N` | Draw at N× the native size (default 1.0). |
| `-w`, `--window TITLE` | Window to cover (default `Guild Wars 2`). |
| `--region X,Y,W,H` | Cover a fixed screen region instead, e.g. for testing. |
| `--keep-real-cursor` | Do not hide the game's own cursor. |
| `--center` | Centre the art on the pointer instead of using the file's hotspot. |
| `--fps N` | Pointer polling rate when no XInput event arrives (default 500). |
| `--stats` | Print the achieved update rate and CPU use. |
| `--quiet` | No status output. |

`gw2-cursor-launch.sh` passes any argument through and adds the saved cursor
and scale, so `gw2-cursor-launch.sh --scale 1.4 --stats` works as expected.

Environment variables:

| Variable | Default |
|---|---|
| `GW2_CURSOR_ART` | `./cursors` next to the scripts |
| `GW2_CURSOR_CONFIG` | `~/.config/gw2-cursor/config` |
| `GW2_CURSOR_LOG` | `~/.cache/gw2-cursor/launch.log` |
| `GW2_CURSOR_KEYS=1` | Log every key event the overlay reads |

## How it works

- The overlay creates an override-redirect 32-bit ARGB window and re-positions
  it on every pointer move. Pointer positions come from XInput2 raw motion, so
  following the cursor costs no round trip to the X server.
- It makes the window click-through with the X Shape extension and hides the
  game's cursor with `XFixesHideCursor` over the game window and its children,
  re-asserting it because Wine sets the cursor every frame.
- Hotkeys are read from `/dev/input/event*` directly: a passive X grab never
  sees keys that the compositor routes to Wine, and the device stream always
  does. X RECORD, a KWin global shortcut and the portal are used as extra
  sources when they are available.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `window 'Guild Wars 2' not found` | The game is not running, or its window has another title: `--window "…"`. |
| Hotkeys do nothing | Check `GW2_CURSOR_KEYS=1` output; usually the user cannot read `/dev/input` (add to the `input` group) or the keyboard device carries no modifier presses — use F9 or `kill -USR1`. |
| Two cursors on screen | The game's cursor is not being hidden: check the log for `hiding the game's own cursor`; Wayland-native windows cannot be covered. |
| Ctrl+Alt+3 does nothing on KDE | The KWin script must be installed and loaded; the launcher reloads it at start. Check *System Settings → Shortcuts → KWin* for *Guild Wars 2 cursor: next variation*. |
| `only 32-bit .cur supported` | That `.cur` variant is palette-based; use a 32-bit one or a `.png`. |
