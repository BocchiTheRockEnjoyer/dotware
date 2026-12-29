import QtQuick
import QtMultimedia

// The silent picture in "Part to play". Main.qml loads it by itself, so that Dot Settings opens without Qt Multimedia too.
Item {
    id: pv
    property url file
    readonly property int duration: player.duration
    readonly property int position: player.position
    readonly property bool playing: player.playbackState === MediaPlayer.PlayingState
    readonly property bool broken: player.error !== MediaPlayer.NoError
    readonly property bool unknown: player.mediaStatus >= MediaPlayer.LoadedMedia && player.mediaStatus < MediaPlayer.InvalidMedia && player.duration <= 0
    function seek(ms) { player.position = ms }
    function toggle() { if (playing) player.pause(); else player.play() }
    VideoOutput { id: picture; anchors.fill: parent }
    MediaPlayer {
        id: player
        source: pv.file; videoOutput: picture; loops: MediaPlayer.Infinite      // no audio output: silent
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.LoadedMedia && !pv.playing) pause()       // shows the first picture
    }
}
