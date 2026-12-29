// From Smart Video Wallpaper Reborn (github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn), GPL-2.0-or-later:
//   Copyright 2018 Rog131 <samrog131@hotmail.com>
//   Copyright 2019 adhe <adhemarks2@gmail.com>
//   Copyright 2024 Luis Bocanegra <luisbocanegra17b@gmail.com>
// Shortened for Dotware (December 2026): only the fade from one video to the next, without a StackView.
// (which is itself based on Plasma's ImageStackView.qml)
import QtQuick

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
    property url frozen                  // one that opened but stood still (VideoPlayer.qml): not tried again and again
    readonly property bool ready: !!current && !current.firstFrame
    // A video is heavy, so there are never more than these three, however fast they're changed
    property var pending: null           // still loading
    property var current: null           // on top
    property var old: null               // under it, until the new one has faded in
    // A video (VideoPlayer.qml) or a moving picture (AnimPlayer.qml). Made by name, so that without Qt Multimedia only videos fail
    function make() {
        var c = Qt.createComponent(/\.(gif|webp)$/i.test(String(file)) ? "AnimPlayer.qml" : "VideoPlayer.qml")
        var p = c.status === Component.Ready ? c.createObject(root, { file: file, from: from, to: to, visible: false }) : null
        if (!p) { console.warn(c.errorString()); return null }
        p.anchors.fill = root
        p.sound = Qt.binding(() => root.sound); p.volume = Qt.binding(() => root.volume); p.level = Qt.binding(() => root.level); p.hushed = Qt.binding(() => root.hushed)
        p.rate = Qt.binding(() => root.rate); p.shouldPlay = Qt.binding(() => root.shouldPlay)
        p.fit = Qt.binding(() => root.fit); p.keep = Qt.binding(() => root.keep); p.bars = Qt.binding(() => root.bars)
        if (p.stuckChanged) p.stuckChanged.connect(() => root.frozen = p.file)
        p.ending.connect(() => { if (p === root.current) root.ending() })
        return p
    }

    // once all of a change is in, so that a video never gets the next one's part
    onFileChanged: Qt.callLater(load)
    onFromChanged: Qt.callLater(part)
    onToChanged: Qt.callLater(part)
    function part() {
        if (String(frozen) !== "" && frozen === file) { frozen = ""; retry(); return }       // another part may play
        [current, pending].forEach(p => { if (p && p.file === file) { p.from = from; p.to = to } })
    }
    // the file may be back: a drive that wasn't ready at login, say
    function retry() { fade.stop(); dropOld(); if (current) { current.destroy(); current = null } load() }
    function dropOld() { if (old) old.destroy(); old = null }
    function load() {
        if (pending) { pending.loadingChanged.disconnect(whenLoaded); pending.destroy(); pending = null }
        broken = false
        if (String(file) === "" || (current && current.file === file)) return
        if (file === frozen) { broken = true; return }
        pending = make()
        if (!pending) { broken = true; return }
        pending.loadingChanged.connect(whenLoaded)
        whenLoaded()
    }
    function whenLoaded() {
        if (!pending || pending.loading) return
        var next = pending
        next.loadingChanged.disconnect(whenLoaded)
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
