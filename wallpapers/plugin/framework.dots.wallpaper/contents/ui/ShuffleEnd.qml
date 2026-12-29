import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Shuffle "when the video ends": counts how long this screen's wallpaper has played and, once it has had its minimum,
// tells framework-dots-settings at the next end. Pages and scenes have no end: theirs is a timer, of 30 minutes at least.
// However it goes, it tells at most once a minimum.
Item {
    id: se
    property string file                 // what's showing
    property bool playing: false
    property bool endless: false
    property int minimum: 5              // minutes
    property point screen
    property double played: 0            // ms, up to the last pause
    property double since: 0             // playing since then
    readonly property int need: minimum * 60000
    function restart() { played = 0; since = playing ? Date.now() : 0; if (playing && endless) timer.restart() }      // (its own running is already off when it has just gone off)
    onPlayingChanged: { if (playing) since = Date.now(); else if (since) { played += Date.now() - since; since = 0 } }
    onFileChanged: restart()
    Component.onCompleted: restart()
    // (an end is heard of a moment early, so that the change can begin before it)
    function ended() { if (!endless && playing && played + Date.now() - since >= need - 2000) tell() }
    function tell() {
        sh.connectSource("\"$HOME/.local/bin/framework-dots-settings\" --screen at:" + screen.x + "," + screen.y + " shuffle ended '" + file.replace(/'/g, "'\\''") + "' >/dev/null 2>&1 # " + Date.now())
        restart()
    }
    Timer { id: timer; running: se.playing && se.endless; interval: Math.max(1000, Math.max(se.need, 1800000) - se.played); onTriggered: se.tell() }
    P5Support.DataSource { id: sh; engine: "executable"; onNewData: source => disconnectSource(source) }
}
