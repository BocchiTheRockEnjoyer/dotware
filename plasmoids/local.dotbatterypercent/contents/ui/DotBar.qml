import QtQuick
import org.kde.kirigami as Kirigami
// A bar of dots that fills from the left. One canvas, so changing colours (light/dark, accent) is one quick repaint.
Canvas {
    id: bar
    property real value: 0      // 0..1
    property int cols: 30
    property int rows: 3
    property real pitch: 9
    property bool hot: false
    property color hotColor: accent       // the whole bar's colour while hot (a warning)
    readonly property int lit: value <= 0 ? 0 : Math.max(1, Math.round(Math.min(1, value) * cols))
    readonly property color ink: Kirigami.Theme.textColor
    readonly property color accent: Kirigami.Theme.highlightColor
    implicitWidth: cols * pitch; implicitHeight: rows * pitch
    width: implicitWidth; height: implicitHeight
    onLitChanged: requestPaint(); onHotChanged: requestPaint(); onHotColorChanged: requestPaint(); onInkChanged: requestPaint(); onAccentChanged: requestPaint()
    onColsChanged: requestPaint(); onRowsChanged: requestPaint(); onPitchChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"), r = (pitch - 2) / 2; c.reset()
        for (var col = 0; col < cols; col++) {
            var on = col < lit
            c.globalAlpha = on ? 1 : 0.18
            c.fillStyle = on && hot ? hotColor : on && col === lit - 1 ? accent : ink
            for (var row = 0; row < rows; row++) { c.beginPath(); c.arc(col * pitch + 1 + r, row * pitch + 1 + r, r, 0, 6.2832); c.fill() }
        }
    }
}
