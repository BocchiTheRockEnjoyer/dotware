import QtQuick
import org.kde.kirigami as Kirigami
// An 11x11 dot glyph from strings of "." and "#". One canvas, so changing colours is one quick repaint.
Canvas {
    id: ic
    property var rows: []
    property color color: Kirigami.Theme.textColor
    property real pitch: 2
    implicitWidth: 11 * pitch; implicitHeight: 11 * pitch
    width: implicitWidth; height: implicitHeight
    onRowsChanged: requestPaint(); onColorChanged: requestPaint(); onPitchChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"), r = pitch * 0.425; c.reset()
        if (rows.length !== 11) return
        c.fillStyle = ic.color
        for (var y = 0; y < 11; y++) for (var x = 0; x < 11; x++)
            if (rows[y][x] === "#") { c.beginPath(); c.arc((x + 0.5) * pitch, (y + 0.5) * pitch, r, 0, 6.2832); c.fill() }
    }
}
