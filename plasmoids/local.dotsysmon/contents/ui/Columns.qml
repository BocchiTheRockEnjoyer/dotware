import QtQuick
// A column of dots for each value (percent), the top one in the accent colour; a whole column turns red when it's flat out
DotCanvas {
    id: cols
    property var values: []
    property int rows: 5
    property real pitch: 6
    property color warn: "#ff3d2e"
    implicitWidth: 244; implicitHeight: rows * pitch
    onValuesChanged: requestPaint(); onRowsChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"), n = values.length, step = width / Math.max(1, n), size = Math.min(pitch, step); c.reset()
        for (var i = 0; i < n; i++) {
            var u = values[i], m = u < 3 ? 0 : Math.max(1, Math.round(u / 100 * rows))
            for (var j = 0; j < rows; j++) dot(c, (i + 0.5) * step, height - (j + 0.5) * pitch, size, j < m && u >= 85 ? warn : j === m - 1 ? accent : ink, j < m ? 1 : 0.15)
        }
    }
}
