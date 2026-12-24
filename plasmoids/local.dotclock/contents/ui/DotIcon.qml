import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
// An 11x11 dot glyph from strings of "." and "#". Big ones get four finer dots for each with the widget's "Dense dots". One canvas, so changing colours is one quick repaint.
Canvas {
    id: ic
    property var rows: []
    property color color: Kirigami.Theme.textColor
    property real pitch: 2
    readonly property int k: pitch >= 4 && Plasmoid.configuration.dense === true ? 2 : 1
    implicitWidth: 11 * pitch; implicitHeight: 11 * pitch
    width: implicitWidth; height: implicitHeight
    onRowsChanged: requestPaint(); onColorChanged: requestPaint(); onPitchChanged: requestPaint(); onKChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"), p = pitch / k, r = p * 0.425; c.reset()
        if (rows.length !== 11) return
        c.fillStyle = ic.color
        for (var y = 0; y < 11 * k; y++) for (var x = 0; x < 11 * k; x++)
            if (rows[Math.floor(y / k)][Math.floor(x / k)] === "#") { c.beginPath(); c.arc((x + 0.5) * p, (y + 0.5) * p, r, 0, 6.2832); c.fill() }
    }
}
