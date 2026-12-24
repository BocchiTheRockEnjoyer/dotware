import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

// A picture in round dots for the pop-up. draw(put) calls put(x, y, colour, opacity) for each lit dot; it's drawn again when
// `dep` changes. "Dense dots" gives four finer dots for each, so draw() works in cols * k by rows * k.
// As on the boards, a small picture holds a square a dot and the graphics chip makes them round (sources/boards/face.frag);
// that shader leaves the outermost dots out, so the picture has a spare one all round.
Item {
    id: face
    property int cols: 10
    property int rows: 10
    property real pitch: 4
    readonly property int k: Plasmoid.configuration.dense === true ? 2 : 1
    property var draw: null
    property var dep: null
    readonly property color ink: Kirigami.Theme.textColor
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property int nx: cols * k + 2
    readonly property int ny: rows * k + 2
    implicitWidth: cols * pitch; implicitHeight: rows * pitch
    onDepChanged: small.requestPaint()
    onInkChanged: small.requestPaint()
    onAccentChanged: small.requestPaint()
    Canvas {
        id: small
        readonly property int u: 4
        width: face.nx * u; height: face.ny * u
        onAvailableChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"), w = face.cols * face.k, h = face.rows * face.k; c.reset()
            if (face.draw) face.draw(function (x, y, colour, a) {
                if (x < 0 || y < 0 || x >= w || y >= h) return
                c.clearRect((x + 1) * u, (y + 1) * u, u, u)
                c.globalAlpha = a === undefined ? 1 : a; c.fillStyle = colour; c.fillRect((x + 1) * u, (y + 1) * u, u, u)
            })
        }
    }
    ShaderEffectSource { id: picture; sourceItem: small; hideSource: true; smooth: false; visible: false }
    ShaderEffect {
        readonly property real step: face.pitch / face.k
        x: -step; y: -step; width: face.nx * step; height: face.ny * step
        property var face: picture
        property size grid: Qt.size(parent.nx, parent.ny)
        property real pitch: step * Screen.devicePixelRatio
        property real unlit: 1
        property color gridInk: Qt.rgba(parent.ink.r, parent.ink.g, parent.ink.b, 0.09)
        fragmentShader: Qt.resolvedUrl("../shaders/face.frag.qsb")
    }
}
