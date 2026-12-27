import QtQuick
import QtQuick.Window

// My video: a video file as the wallpaper, as it is or redrawn as dots (sources/wallpaper/film.frag)
Item {
    id: v
    property alias file: film.file
    property alias playing: film.shouldPlay
    property alias sound: film.sound
    property alias rate: film.rate
    readonly property alias failed: film.failed
    function retry() { film.retry() }
    property bool dotted: false
    property bool own: false             // the dots take the video's own colours, not the accent
    property color accent: "#f3531a"
    property color hotColor: "#ff8f57"
    property color background: "#090909"
    property real lightness: 0
    property real gain: 1                // brightness, 1 as it is
    property real pitch: 8               // pixels per dot
    property bool quiet: false           // lyrics are showing: a little darker, so they read clearly
    readonly property real dpr: Screen.devicePixelRatio || 1

    Rectangle { anchors.fill: parent; color: v.dotted ? v.background : "black" }
    FadePlayer { id: film; anchors.fill: parent }
    // four by four samples a dot, averaged on the graphics card (the third mipmap)
    ShaderEffectSource {
        id: small
        sourceItem: v.dotted ? film : null
        hideSource: v.dotted; live: true; visible: false; mipmap: true; smooth: true
        textureSize: Qt.size(Math.ceil(v.width * v.dpr / v.pitch) * 4, Math.ceil(v.height * v.dpr / v.pitch) * 4)
    }
    ShaderEffect {
        anchors.fill: parent
        visible: v.dotted
        property var film: small
        property size res: Qt.size(width * v.dpr, height * v.dpr)
        property real pitch: v.pitch
        property real gain: 2.6 * v.gain
        property real own: v.own ? 1 : 0
        property real lightness: v.lightness
        property color col: v.accent
        property color hot: v.hotColor
        property color bg: v.background
        fragmentShader: Qt.resolvedUrl("../shaders/film.frag.qsb")
    }
    Rectangle {
        anchors.fill: parent; color: v.dotted ? v.background : "black"; visible: opacity > 0
        opacity: 1 - (v.dotted ? 1 : Math.min(1, v.gain)) * (v.quiet ? v.dotted ? 0.8 : 0.65 : 1)
        Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutSine } }
    }
}
