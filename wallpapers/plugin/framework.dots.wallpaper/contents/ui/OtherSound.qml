import QtQuick

// Whether another program on this computer is playing sound, so a wallpaper with sound keeps quiet. It takes half a second
// of playing (a ding doesn't count), and stays for a while after, so the gap between two songs doesn't let the wallpaper in.
// Nothing is polled: the sound server says when something changes.
Item {
    id: os
    property bool playing: false
    readonly property bool heard: !!(find.item && find.item.heard)
    property bool settled: false        // no half second at the start: a wallpaper mustn't begin over the music
    onHeardChanged: if (heard !== playing) wait.restart(); else wait.stop()
    Timer { id: wait; interval: os.playing ? 2500 : os.settled ? 500 : 0; onTriggered: os.playing = os.heard }
    Timer { running: true; interval: 1500; onTriggered: os.settled = true }
    // The sound server's list of what plays comes from a module that is Plasma's own: if it's gone or has changed, only
    // media players are heard (not games or calls)
    Loader { id: find; source: "Streams.qml"; onStatusChanged: if (status === Loader.Error) source = "Players.qml" }
}
