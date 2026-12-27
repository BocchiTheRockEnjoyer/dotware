// From Smart Video Wallpaper Reborn (github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn), GPL-2.0-or-later:
//   Copyright 2018 Rog131 <samrog131@hotmail.com>
//   Copyright 2019 adhe <adhemarks2@gmail.com>
//   Copyright 2024 Luis Bocanegra <luisbocanegra17b@gmail.com>
// Shortened for Dotware (December 2026): only the fade from one video to the next.
// (which is itself based on Plasma's ImageStackView.qml)
import QtQuick
import QtQuick.Controls
import QtMultimedia

StackView {
    id: root
    property url file
    property bool sound: false
    property real rate: 1
    property bool shouldPlay: true
    readonly property bool failed: broken || !!(currentItem && currentItem.failed)
    property bool broken: false          // the new video couldn't be opened
    property var pending: null
    Component { id: maker; VideoPlayer { sound: root.sound; rate: root.rate; shouldPlay: root.shouldPlay } }

    onFileChanged: load()
    Component.onCompleted: load()
    function load() {
        if (pending) { pending.mediaStatusChanged.disconnect(whenLoaded); pending.destroy(); pending = null }
        broken = false
        if (String(file) === "" || (currentItem && currentItem.file === file)) return
        pending = maker.createObject(root, { file: file, visible: false, width: root.width, height: root.height })
        pending.mediaStatusChanged.connect(whenLoaded)
        whenLoaded()
    }
    function whenLoaded() {
        if (!pending || pending.mediaStatus === MediaPlayer.LoadingMedia || pending.mediaStatus === MediaPlayer.NoMedia) return
        var next = pending
        next.mediaStatusChanged.disconnect(whenLoaded)
        pending = null
        if (next.failed) { broken = true; next.destroy(); return }
        // a video is heavy: let the old one go as soon as it's out of sight
        next.StackView.onRemoved.connect(next.destroy)
        if (currentItem) replace(next, {}, StackView.Transition); else push(next, {}, StackView.Immediate)
    }

    replaceEnter: Transition { NumberAnimation { id: enter; property: "opacity"; from: 0; to: 1; duration: 900; easing.type: Easing.InOutCubic } }
    // Keep the old video till the new one is fully in; fading both would show the background through them
    replaceExit: Transition { PauseAnimation { duration: enter.duration + 500 } }
}
