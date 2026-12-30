import QtQuick

// My video or picture in letters (sources/wallpaper/letters.frag), from the same small picture as the dots (Video.qml)
ShaderEffect {
    required property Item look          // the dots: the colours are theirs
    Image { id: drawn; source: "../shaders/letters.png"; visible: false }
    property var shapes: drawn
    property var film: look.film
    property size res: look.res
    property size cell: look.cell
    property real gain: look.gain
    property real own: look.own
    property real lightness: look.lightness
    property color col: look.col
    property color hot: look.hot
    property color bg: look.bg
    property real contrast: look.contrast
    property real saturation: look.saturation
    property real warmth: look.warmth
    property real soft: look.soft
    // still: Alive.qml has these when it moves
    readonly property real turn: 0
    readonly property real waves: 0
    readonly property real swell: 0
    readonly property vector4d ringAge: Qt.vector4d(1, 1, 1, 1)
    readonly property vector4d ringPow: Qt.vector4d(0, 0, 0, 0)
    fragmentShader: Qt.resolvedUrl("../shaders/letters.frag.qsb")
}
