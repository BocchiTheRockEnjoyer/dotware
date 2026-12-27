// From Smart Video Wallpaper Reborn (github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn), GPL-2.0-or-later:
//   Copyright 2018 Rog131 <samrog131@hotmail.com>
//   Copyright 2019 adhe <adhemarks2@gmail.com>
//   Copyright 2024 Luis Bocanegra <luisbocanegra17b@gmail.com>
// Shortened for Dotware (December 2026): one looping video that fills the screen; no blur, playlists or sound devices.
import QtQuick
import QtMultimedia

Item {
    id: root
    property url file
    property bool sound: false
    property real rate: 1
    property bool shouldPlay: false
    property bool firstFrame: true
    readonly property alias mediaStatus: player.mediaStatus
    readonly property bool failed: player.error !== MediaPlayer.NoError || player.mediaStatus === MediaPlayer.InvalidMedia
                                   || (player.mediaStatus >= MediaPlayer.LoadedMedia && !player.hasVideo)       // only sound
    // the sound comes in and goes out gently, at both ends of the video and with the fade between two videos
    readonly property int edge: Math.min(3000, player.duration / 3)
    readonly property real fade: {
        var near = Math.min(player.position, player.duration - player.position)
        if (edge <= 0 || near >= edge) return 1
        var t = Math.max(0, near / edge)
        return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2
    }

    function updatePlaybackState() { if (shouldPlay) player.play(); else player.pause() }
    onShouldPlayChanged: if (!firstFrame) updatePlaybackState()

    VideoOutput {
        id: videoOutput
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
    }
    AudioOutput { id: audioOutput; volume: root.opacity * root.fade }
    MediaPlayer {
        id: player
        videoOutput: videoOutput
        audioOutput: root.sound ? audioOutput : null
        source: root.file
        // Very small values make the video race, and then it stops listening to this
        playbackRate: Math.max(root.rate, 0.01)
        loops: MediaPlayer.Infinite
        autoPlay: true
        // without this the next video may still play when paused
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.BufferedMedia && root.firstFrame) play()
        // always show the first frame, even when it starts out paused
        onPositionChanged: at => { if (root.firstFrame && at > 0) { root.firstFrame = false; settle.start() } }
    }
    Timer { id: settle; interval: 200; onTriggered: root.updatePlaybackState() }
}
