import QtQuick

// The countdown board loads this when a countdown has ended, to have fireworks on the wallpaper. Says whether there are any: not behind
// windows, on a plain wallpaper, or if they're switched off.
QtObject {
    function start() { return Screens.all.filter(w => w.cfg.Party && w.party(0, 14)).length > 0 }
}
