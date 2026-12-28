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
    property real volume: 1
    property bool level: false           // same loudness (Loudness.qml)
    // times the slider's volume, never past what keeps the video's loudest peak under full scale
    property real boost: {
        var g = level && loud.item ? loud.item.got : null
        return g && g.gain !== undefined && volume > 0 ? Math.min(Math.pow(10, g.gain / 20), 1 / volume, Math.pow(10, -(g.peak || 0) / 20) / volume) : 1
    }
    Behavior on boost { NumberAnimation { duration: 1200; easing.type: Easing.InOutSine } }
    Loader { id: loud; source: "Loudness.qml"; onLoaded: { item.file = Qt.binding(() => String(root.file)); item.wanted = Qt.binding(() => root.sound && root.level) } }
    property bool hushed: false
    property real open: hushed ? 0 : 1
    Behavior on open { NumberAnimation { duration: 300 } }
    property real rate: 1
    property bool shouldPlay: false
    property string fit: "fill"
    property string keep: "middle"
    property color bars: "black"
    property bool firstFrame: true
    readonly property alias mediaStatus: player.mediaStatus
    readonly property bool failed: player.error !== MediaPlayer.NoError || player.mediaStatus === MediaPlayer.InvalidMedia
                                   || (player.mediaStatus >= MediaPlayer.LoadedMedia && !player.hasVideo)       // only sound
    // the sound comes in and goes out gently, at both ends of the video and with the fade between two videos
    readonly property int edge: Math.min(3000, player.duration / 3)
    readonly property real fade: {
        if (!sound) return 1             // (not worked out for every frame when nobody hears it)
        var near = Math.min(player.position, player.duration - player.position)
        if (edge <= 0 || near >= edge) return 1
        var t = Math.max(0, near / edge)
        return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2
    }

    function updatePlaybackState() { if (shouldPlay) player.play(); else player.pause() }
    onShouldPlayChanged: if (!firstFrame) updatePlaybackState()

    clip: true
    Rectangle { anchors.fill: parent; color: root.bars; visible: root.fit === "fit" }
    VideoOutput {
        id: videoOutput
        fillMode: root.fit === "fit" ? VideoOutput.PreserveAspectFit : root.fit === "stretch" ? VideoOutput.Stretch : VideoOutput.PreserveAspectCrop
        // Filling and keeping a side: as big as the whole video at that scale, and moved so that side stays in view
        readonly property bool moved: root.fit === "fill" && root.keep !== "middle" && sourceRect.width > 0 && sourceRect.height > 0
        readonly property real scaled: moved ? Math.max(root.width / sourceRect.width, root.height / sourceRect.height) : 0
        width: moved ? sourceRect.width * scaled : root.width
        height: moved ? sourceRect.height * scaled : root.height
        x: (root.width - width) * (root.keep === "left" ? 0 : root.keep === "right" ? 1 : 0.5)
        y: (root.height - height) * (root.keep === "top" ? 0 : root.keep === "bottom" ? 1 : 0.5)
    }
    AudioOutput { id: audioOutput; volume: Math.min(1, root.opacity * root.fade * root.volume * root.boost * root.open) }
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
