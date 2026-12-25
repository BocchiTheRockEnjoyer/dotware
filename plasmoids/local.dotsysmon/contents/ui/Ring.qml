import QtQuick
// A ring of dots that fills clockwise, 0..1; the last ones in the accent colour, all of them while it's nearly full
DotCanvas {
    id: ring
    property real value: 0
    readonly property int count: 40 * k
    readonly property int lit: value <= 0 ? 0 : Math.max(k, Math.round(Math.min(1, value) * count))
    readonly property bool hot: value >= 0.85
    implicitWidth: 104; implicitHeight: 104
    onLitChanged: requestPaint(); onHotChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"), mid = width / 2; c.reset()
        for (var row = 0; row < 3 * k; row++) {
            var q = mid - 3 - row * 5.4 / k, r = 2.1 / k * Math.pow(q / (mid - 3), 0.8)
            for (var i = 0; i < count; i++) {
                var a = 2 * Math.PI * (i + 0.5) / count
                c.globalAlpha = i < lit ? 1 : 0.15; c.fillStyle = i < lit && (hot || i >= lit - k) ? accent : ink
                c.beginPath(); c.arc(mid + Math.sin(a) * q, mid - Math.cos(a) * q, r, 0, 6.2832); c.fill()
            }
        }
    }
}
