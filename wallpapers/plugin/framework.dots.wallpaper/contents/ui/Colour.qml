import QtQuick

// Colour controls and blur for a live wallpaper shown as it is (Video.qml; drawn in dots, film.frag does it). Only there while
// something isn't as it was. Blurred, the picture is copied small first, so it costs little and looks the same at any scale.
Item {
    id: c
    property Item film
    property real dpr: 1
    property real gain: 1
    property real contrast: 1
    property real saturation: 1
    property real warmth: 0              // -1 cooler .. 1 warmer
    property real soft: 0                // the blur's sigma, of the height
    readonly property bool blurred: soft > 0
    // as many rows as make the blur two of them wide, a third of the screen's at most
    readonly property real rows: blurred ? Math.ceil(Math.min(height * dpr / 3, 2 / soft)) : height * dpr
    readonly property size small: Qt.size(Math.max(1, Math.ceil(rows * width / Math.max(1, height))), Math.max(1, Math.ceil(rows)))
    ShaderEffectSource {
        id: copy
        sourceItem: c.film; hideSource: true; visible: false; smooth: true; mipmap: c.blurred
        textureSize: c.blurred ? Qt.size(c.small.width * 2, c.small.height * 2) : Qt.size(Math.ceil(c.width * c.dpr), Math.ceil(c.height * c.dpr))
    }
    ShaderEffect {
        id: across
        anchors.fill: parent; visible: false
        property var source: copy
        property point way: Qt.point(1 / c.small.width, 0)
        property real sigma: c.soft * c.rows
        fragmentShader: Qt.resolvedUrl("../shaders/soften.frag.qsb")
    }
    ShaderEffectSource { id: half; sourceItem: c.blurred ? across : null; textureSize: c.small; visible: false; smooth: true }
    ShaderEffect {
        id: down
        anchors.fill: parent; visible: false
        property var source: half
        property point way: Qt.point(0, 1 / c.small.height)
        property real sigma: c.soft * c.rows
        fragmentShader: Qt.resolvedUrl("../shaders/soften.frag.qsb")
    }
    ShaderEffectSource { id: done; sourceItem: c.blurred ? down : null; textureSize: c.small; visible: false; smooth: true }
    ShaderEffect {
        anchors.fill: parent
        property var source: c.blurred ? done : copy
        property real gain: c.gain
        property real contrast: c.contrast
        property real saturation: c.saturation
        property real warmth: c.warmth
        fragmentShader: Qt.resolvedUrl("../shaders/colour.frag.qsb")
    }
}
