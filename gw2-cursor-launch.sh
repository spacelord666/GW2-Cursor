#!/bin/sh
# Start the gw2-cursor overlay for Guild Wars 2.
#
# Everything is found relative to this script: the overlay next to it and the
# art folder in ./cursors.  The cursor and size the tray saved are read from
# ~/.config/gw2-cursor/config.  Arguments are passed through to the overlay,
# e.g. --stats or --scale 1.4.
set -u

SELF=$(readlink -f "$0" 2>/dev/null || echo "$0")
DIR=$(dirname "$SELF")
ART=${GW2_CURSOR_ART:-$DIR/cursors}
CONF=${GW2_CURSOR_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/gw2-cursor/config}
LOG=${GW2_CURSOR_LOG:-${XDG_CACHE_HOME:-$HOME/.cache}/gw2-cursor/launch.log}
OVERLAY="$DIR/gw2-cursor"
[ -f "$OVERLAY" ] || OVERLAY="$HOME/.local/bin/gw2-cursor"
KWIN_JS="$HOME/.local/share/kwin/scripts/gw2cursor/contents/code/main.js"

PY=$(command -v python3 || echo /usr/bin/python3)

# One overlay at a time: a second instance would just draw a second arrow.
if pgrep -u "$(id -u)" -f "^$PY .*/gw2-cursor( |$)" >/dev/null 2>&1; then
    notify-send -a "GW2 Cursor" "gw2-cursor is already running" 2>/dev/null
    exit 0
fi

# The tray's pick wins; otherwise take the first art that exists.
CURSOR=${CURSOR:-}
if [ -z "$CURSOR" ] && [ -r "$CONF" ]; then
    CURSOR=$(sed -n 's/^cursor=//p' "$CONF" | head -n 1)
fi
if [ -z "$CURSOR" ] || [ ! -f "$CURSOR" ]; then
    CURSOR=""
    for candidate in "$ART/small90/azure-arrow/arrow.cur" "$ART/azure-arrow/arrow.cur"; do
        if [ -f "$candidate" ]; then CURSOR=$candidate; break; fi
    done
fi
if [ -z "$CURSOR" ]; then
    CURSOR=$(find "$ART" -maxdepth 3 -type f \( -name '*.cur' -o -name '*.png' \) 2>/dev/null |
             sort | head -n 1)
fi
if [ -z "$CURSOR" ]; then
    echo "gw2-cursor: no .cur or .png art in $ART" >&2
    notify-send -a "GW2 Cursor" "No cursor art in $ART" 2>/dev/null
    exit 1
fi

# Size: the tray's - and + entries write scale= here, and alt+= / alt+- in game
# save it back.  An explicit --scale on the command line still wins.
SCALE=$(sed -n 's/^scale=//p' "$CONF" 2>/dev/null | head -n 1)
case " $* " in
    *" --scale "*|*" -s "*) SCALE="" ;;
esac

mkdir -p "$(dirname "$LOG")"

# Ctrl+Alt+3 is taken by KWin: XWayland and the input devices see only the bare
# digit, so a small KWin script binds the combination and invokes the overlay's
# own action.  Reload it on every start; a KWin restart forgets it.
if [ -f "$KWIN_JS" ] && command -v qdbus6 >/dev/null 2>&1; then
    qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript gw2cursor >/dev/null 2>&1
    qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "$KWIN_JS" gw2cursor >/dev/null 2>&1
    qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start >/dev/null 2>&1
fi

if [ -n "$SCALE" ]; then
    set -- --scale "$SCALE" "$@"
fi

exec "$PY" -u "$OVERLAY" --cursor "$CURSOR" "$@" >>"$LOG" 2>&1
