import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

// A board that shows whatever is in `dots`, one number per dot: 0 off, 1 lit, 2 accent, 3 dim, 4 red. Shared by the
// calendar, system, countdown and phone boards (the master is the calendar's; sources/check-copies.sh keeps the copies matched).
// The dots are put in a small picture, a square each, and the graphics chip draws the round ones from it
// (sources/boards/face.frag): drawing thousands of circles here took a fifth of a processor core on the system board.
Item {
    id: full
    required property int cols
    required property int rows
    property bool dense: false
    property var dots: []
    BoardLook { id: look }      // the scheme-following board colours (BoardLook.qml)
    readonly property bool dark: look.dark
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property real pitch: Math.min(width / cols, height / rows)
    Rectangle {
        anchors.centerIn: parent
        width: full.pitch * full.cols; height: full.pitch * full.rows
        radius: full.pitch * (full.dense ? 4.4 : 2.2)
        border.width: 1.5; border.color: look.edge
        color: look.boardColor(Plasmoid.configuration.backOpacity / 100)
        Canvas {
            id: small
            readonly property int u: 4          // each dot's square, big enough to stay clean at any screen scale
            width: full.cols * u; height: full.rows * u
            onAvailableChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"), d = full.dots, n = full.cols; c.reset()
                if (d.length !== n * full.rows) return       // between two sizes: the right dots are on their way
                var colours = [null, look.ink, full.accent, look.ink, "#ff3d2e"]
                for (var i = 0; i < d.length; i++) {
                    var s = d[i], from = i; if (!s) continue
                    while (d[i + 1] === s && (i + 1) % n) i++         // a run of the same dots in one go
                    c.globalAlpha = s === 3 ? 0.45 : 1; c.fillStyle = colours[s]
                    c.fillRect(from % n * u, Math.floor(from / n) * u, (i - from + 1) * u, u)
                }
            }
        }
        ShaderEffectSource { id: picture; sourceItem: small; hideSource: true; smooth: false; visible: false }
        ShaderEffect {
            anchors.fill: parent
            property var face: picture
            property size grid: Qt.size(full.cols, full.rows)
            property real pitch: full.pitch * Screen.devicePixelRatio
            property real unlit: Plasmoid.configuration.grid ? 1 : 0
            property color gridInk: look.gridInk
            fragmentShader: Qt.resolvedUrl("../shaders/face.frag.qsb")
        }
    }
    onDotsChanged: small.requestPaint()
    onAccentChanged: small.requestPaint()
    onDarkChanged: small.requestPaint()
}
