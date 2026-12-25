import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
// The charge as a picture in dots: a battery standing up ("cell") or a ring ("dial"). While it charges it turns green, with
// a slow swell running through it and, in the battery, a wave on top. One canvas; "Dense dots" gives four finer ones for each.
Canvas {
    id: g
    property string look: "cell"
    property real value: 0              // 0..1
    property bool charging: false
    property bool moving: false         // charging, and on screen
    property bool low: false
    property color green: "#5ec26a"
    property color warn: "#ff3d2e"
    property real phase: 0              // 0..1, once every four seconds
    readonly property int k: Plasmoid.configuration.dense === true ? 2 : 1
    readonly property real p: 6.6 / k
    readonly property color ink: Kirigami.Theme.textColor
    readonly property color accent: Kirigami.Theme.highlightColor
    implicitWidth: look === "dial" ? 186 : 15 * 6.6
    implicitHeight: look === "dial" ? 186 : 23 * 6.6
    onLookChanged: requestPaint(); onValueChanged: requestPaint(); onChargingChanged: requestPaint(); onLowChanged: requestPaint(); onPhaseChanged: requestPaint()
    onKChanged: requestPaint(); onInkChanged: requestPaint(); onAccentChanged: requestPaint(); onGreenChanged: requestPaint(); onMovingChanged: requestPaint()
    Timer { interval: 100; repeat: true; running: g.moving; onTriggered: g.phase = (Date.now() % 4000) / 4000 }
    // how bright a dot is at this point (0..1) of the way along the charge
    function swell(at) { return moving ? 0.72 + 0.28 * Math.cos(2 * Math.PI * (phase - at)) : 1 }
    onPaint: {
        var c = getContext("2d"); c.reset()
        var dot = (x, y, r, colour, alpha) => { c.globalAlpha = alpha; c.fillStyle = colour; c.beginPath(); c.arc(x, y, r, 0, 6.2832); c.fill() }
        if (look === "dial") ring(dot); else cell(dot)
    }

    function cell(dot) {
        var cols = 13 * k, rows = 19 * k, r = p * 0.39, x, y, i
        var at = (col, row) => [(col + 0.5) * p, (row + 0.5) * p]
        var put = (col, row, colour, alpha) => { var q = at(col, row); dot(q[0], q[1], r, colour, alpha) }
        // the cap, then the case (as thick as one ordinary dot)
        for (y = 0; y < 2 * k; y++) for (x = 5 * k; x < 10 * k; x++) put(x, y, ink, 1)
        for (y = 2 * k; y < 23 * k; y++) for (x = 0; x < 15 * k; x++) if (y < 3 * k || y >= 22 * k || x < k || x >= 14 * k) put(x, y, ink, 1)
        var full = Math.max(1, value * rows), bottom = 22 * k - 1
        for (x = 0; x < cols; x++) {
            var level = moving ? Math.min(rows, full + 0.9 * k * Math.sin(2 * Math.PI * (x / cols - phase)) * Math.min(1, (1 - value) * 12)) : Math.round(full)
            for (i = 0; i < rows; i++) {
                var part = Math.max(0, Math.min(1, level - i))          // the dot on top fades in and out, which keeps the wave smooth
                if (part < 1) put(x + k, bottom - i, ink, 0.1)
                if (part > 0) put(x + k, bottom - i, charging ? green : i >= level - k ? (low ? warn : accent) : ink, charging ? part * swell(i / rows) : 1)
            }
        }
    }
    function ring(dot) {
        var n = 60 * k, m = Math.max(k, Math.round(value * n)), mid = width / 2
        for (var i = 0; i < n; i++) {
            var a = 2 * Math.PI * (i + 0.5) / n, on = i < m, colour = !on ? ink : charging ? green : i >= m - k ? (low ? warn : accent) : ink, alpha = on ? (charging ? swell(i / n) : 1) : 0.13
            for (var row = 0; row < 4 * k; row++) {
                var q = mid - 3 - row * 7 / k
                dot(mid + Math.sin(a) * q, mid - Math.cos(a) * q, 2.7 / k * Math.pow(q / (mid - 3), 0.8), colour, alpha)
            }
        }
    }
}
