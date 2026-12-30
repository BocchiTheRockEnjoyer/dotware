import QtQuick

// Dot Search (the local.dotlauncher widget) loads this when it opens, to tell the wallpaper behind it: x and y are the screen's, box is where
// the search box is on it. Says whether there's a ripple: not on a plain wallpaper, say, or a paused one.
QtObject {
    function open(x, y, box) { return Screens.all.filter(w => w.ring(x, y, box)).length > 0 }
    function shut() { Screens.all.forEach(w => w.unring()) }
}
