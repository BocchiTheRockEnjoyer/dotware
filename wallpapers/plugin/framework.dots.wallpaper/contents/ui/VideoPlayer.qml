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
    readonly property bool loading: player.mediaStatus === MediaPlayer.LoadingMedia || player.mediaStatus === MediaPlayer.NoMedia && !failed
    property int from: 0                 // ms: the part that plays (0: the very start, the very end)
    property int to: 0
    signal ending()                      // once a round, a moment before the end (for shuffle)
    readonly property bool endless: !firstFrame && player.duration <= 0      // the file doesn't say how long it is
    // whatever makes no sense is left out: a start under a second before the end, or an end under a second after the start
    readonly property int begin: !afresh && from > 0 && player.seekable && from <= player.duration - 1000 ? from : 0
    readonly property int stop: !afresh && to >= begin + 1000 && to < player.duration ? to : player.duration
    readonly property bool trimmed: begin > 0 || stop < player.duration
    property bool nearing: false
    // also while paused, when no positions come in
    onBeginChanged: if (player.position < begin) player.position = begin
    onStopChanged: if (trimmed && player.position >= stop) player.position = begin
    // openSUSE's own H.264 decoder loses its way when a video jumps back: the picture stands still. So for a
    // moment after each jump back this looks whether a new picture comes. If none does, the video is played whole and started afresh
    // at every end, which that decoder can do. (One that also stood still at its very start is just a still picture there.)
    property bool afresh: false
    property bool stillStart: false
    property bool opening: true
    property bool moved: false
    property real lastAt: 0
    readonly property real slow: 1 / Math.max(0.25, Math.min(1, rate))
    onFromChanged: afresh = false        // another part may do
    onToChanged: afresh = false
    function watch() {
        look.stop()
        if (!afresh && shouldPlay && /^H\.?264/.test(player.metaData.stringValue(MediaMetaData.VideoCodec))) settled.restart()
    }
    Timer { id: settled; interval: 600 * root.slow; onTriggered: { root.moved = false; look.restart() } }       // (pictures from before the jump still come in)
    Timer {
        id: look
        interval: Math.min(2500, Math.max(500, (root.stop - root.begin) * 0.5)) * root.slow
        onTriggered: {
            var first = root.opening; root.opening = false
            if (root.moved || !root.shouldPlay) return
            if (first && root.begin === 0) { root.stillStart = true; return }
            if (root.stillStart && root.begin === 0) return
            if (videoOutput.endOfStreamPolicy !== undefined) videoOutput.endOfStreamPolicy = VideoOutput.KeepLastFrame     // (Qt 6.9) no blink between two rounds
            root.afresh = true
            player.stop(); player.play()
        }
    }
    Connections { target: videoOutput.videoSink; enabled: look.running && !root.moved; function onVideoFrameChanged() { root.moved = true } }
    readonly property bool failed: player.error !== MediaPlayer.NoError || player.mediaStatus === MediaPlayer.InvalidMedia
                                   || (player.mediaStatus >= MediaPlayer.LoadedMedia && !player.hasVideo)       // only sound
    // the sound comes in and goes out gently, at both ends of the part and with the fade between two videos
    readonly property int edge: Math.min(3000, (stop - begin) / 3)
    readonly property real fade: {
        if (!sound) return 1             // (not worked out for every frame when nobody hears it)
        var near = Math.min(player.position - begin, stop - player.position)
        if (edge <= 0 || near >= edge) return 1
        var t = Math.max(0, near / edge)
        return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2
    }

    function updatePlaybackState() { if (shouldPlay) player.play(); else player.pause() }
    onShouldPlayChanged: { if (!shouldPlay) { settled.stop(); look.stop() } if (!firstFrame) updatePlaybackState() }

    clip: true
    Rectangle { anchors.fill: parent; color: root.bars; visible: root.fit === "fit" }
    VideoOutput {
        id: videoOutput
        visible: !(root.from > 0 && root.firstFrame)     // the frames from before the start point aren't shown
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
        loops: root.afresh ? 1 : MediaPlayer.Infinite
        autoPlay: true
        // without this the next video may still play when paused
        onMediaStatusChanged: {
            if (mediaStatus === MediaPlayer.BufferedMedia && root.firstFrame) play()
            else if (mediaStatus === MediaPlayer.EndOfMedia && root.afresh && root.shouldPlay) play()
        }
        // always show the first frame, even when it starts out paused
        onPositionChanged: at => {
            if (root.firstFrame && at > root.begin) { root.firstFrame = false; settle.start(); root.watch() }
            if (at < root.lastAt - 300) root.watch()
            root.lastAt = at
            var rate = playbackRate
            // back to the part's start just before its end; before the file's own end, so that it never starts over from 0
            if (root.trimmed && (at >= root.stop - (root.stop < duration ? 25 * rate : 50 + 100 * rate) || at < root.begin - 500)) { player.position = root.begin; return }
            var near = root.stop > 0 && at >= root.stop - Math.min(1500 * rate, (root.stop - root.begin) / 2)
            if (near && !root.nearing) { root.nearing = true; root.ending() }
            else if (!near) root.nearing = false
        }
    }
    Timer { id: settle; interval: 200; onTriggered: root.updatePlaybackState() }
}
