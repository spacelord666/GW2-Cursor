// Ctrl+Alt+3 cycles the gw2-cursor overlay's art.
//
// KWin is the compositor: it is the only process here that sees the real
// Ctrl and Alt presses.  Xwayland and the evdev stream both receive the bare
// digit (checked with a RECORD probe and /dev/input), so no listener below
// the compositor can tell Ctrl+Alt+3 from 3.  The overlay registers
// "next-variation" with kglobalaccel through the GlobalShortcuts portal, and
// invoking that runs exactly the path a bound portal shortcut would.
function cycleCursor() {
    callDBus("org.kde.kglobalaccel",
             "/component/freebuff",
             "org.kde.kglobalaccel.Component",
             "invokeShortcut",
             "next-variation");
}

registerShortcut("gw2cursor_next_variation",
                 "Guild Wars 2 cursor: next variation",
                 "Ctrl+Alt+3",
                 cycleCursor);
