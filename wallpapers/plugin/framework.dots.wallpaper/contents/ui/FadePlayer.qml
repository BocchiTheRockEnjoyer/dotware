// From Smart Video Wallpaper Reborn (github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn), GPL-2.0-or-later:
//   Copyright 2018 Rog131 <samrog131@hotmail.com>
//   Copyright 2019 adhe <adhemarks2@gmail.com>
//   Copyright 2024 Luis Bocanegra <luisbocanegra17b@gmail.com>
// Shortened for Dotware (December 2026): only the fade from one video to the next, without a StackView.
// (which is itself based on Plasma's ImageStackView.qml)
import QtQuick
import QtMultimedia

Item {
    id: root
    property url file
    property bool sound: false
    property real volume: 1
    property bool level: false
    property bool hushed: false
    property real rate: 1
    property int from: 0                 // the part that plays, in ms (VideoPlayer.qml)
    property int to: 0
    property bool shouldPlay: true
    signal ending()                      // the video on top is about to end
    property string fit: "fill"
    property string keep: "middle"
    property color bars: "black"
    readonly property bool failed: broken || !!(current && current.failed)
    property bool broken: false          // the new video couldn't be opened
    readonly property bool ready: !!current && !current.firstFrame
    // A video is heavy, so there are never more than these three, however fast they're changed
    property var pending: null           // still loading
    property var current: null           // on top
    property var old: null               // under it, until the new one has faded in
    Component { id: maker; VideoPlayer { anchors.fill: parent; sound: root.sound; volume: root.volume; level: root.level; hushed: root.hushed; rate: root.rate; shouldPlay: root.shouldPlay
        fit: root.fit; keep: root.keep; bars: root.bars } }
    Component { id: maker; VideoPlayer { anchors.fill: parent; sound: root.sound; volume: root.volume; hushed: root.hushed; rate: root.rate; shouldPlay: root.shouldPlay
        fit: root.fit; keep: root.keep; bars: root.bars
        onEnding: if (this === root.current) root.ending() } }

    // once all of a change is in, so that a video never gets the next one's part
    onFileChanged: Qt.callLater(load)
    onFromChanged: Qt.callLater(part)
    onToChanged: Qt.callLater(part)
    function part() { [current, pending].forEach(p => { if (p && p.file === file) { p.from = from; p.to = to } }) }
    // the file may be back: a drive that wasn't ready at login, say
    function retry() { fade.stop(); dropOld(); if (current) { current.destroy(); current = null } load() }
    function dropOld() { if (old) old.destroy(); old = null }
    function load() {
        if (pending) { pending.mediaStatusChanged.disconnect(whenLoaded); pending.destroy(); pending = null }
        broken = false
        if (String(file) === "" || (current && current.file === file)) return
        pending = maker.createObject(root, { file: file, from: from, to: to, visible: false })
        pending.mediaStatusChanged.connect(whenLoaded)
        whenLoaded()
    }
    function whenLoaded() {
        if (!pending || pending.mediaStatus === MediaPlayer.LoadingMedia || pending.mediaStatus === MediaPlayer.NoMedia && !pending.failed) return
        var next = pending
        next.mediaStatusChanged.disconnect(whenLoaded)
        pending = null
        if (next.failed) { broken = true; next.destroy(); return }
        fade.stop(); dropOld()
        old = current; current = next
        if (old) { old.z = 0; old.opacity = 1; old.sound = false }
        next.z = 1; next.opacity = old ? 0 : 1; next.visible = true
        if (old) { fade.target = next; fade.start() }
    }
    // The old video stays till the new one is fully in; fading both would show the background through them
    NumberAnimation { id: fade; property: "opacity"; from: 0; to: 1; duration: 900; easing.type: Easing.InOutCubic; onFinished: root.dropOld() }
}
