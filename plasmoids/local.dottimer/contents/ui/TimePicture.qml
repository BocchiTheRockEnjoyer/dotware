import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
// The time left as a picture in dots: a candle that burns down, an hourglass or a ring. One canvas; with "Dense dots",
// four finer ones for each.
Canvas {
    id: pic
    property string look: "candle"      // candle, hourglass or dial
    property real share: 1               // 1 full .. 0 used up
    property bool running: false        // lit, or the sand falling
    property bool moving: false         // running, and on screen
    property int frame: 0
    readonly property int k: Plasmoid.configuration.dense === true ? 2 : 1
    readonly property real p: 6.2
    readonly property color ink: Kirigami.Theme.textColor
    readonly property color accent: Kirigami.Theme.highlightColor
    implicitWidth: look === "dial" ? 160 : p * (look === "candle" ? 17 : 21)
    implicitHeight: look === "dial" ? 160 : p * 26
    onLookChanged: requestPaint(); onShareChanged: requestPaint(); onRunningChanged: requestPaint(); onFrameChanged: requestPaint()
    onKChanged: requestPaint(); onInkChanged: requestPaint(); onAccentChanged: requestPaint()
    Timer { interval: 280; repeat: true; running: pic.moving && pic.look !== "dial"; onTriggered: pic.frame = (pic.frame + 1) % 12 }

    readonly property var flames: [
        ["..#..", "..#..", ".###.", ".###.", "#####", "#####", ".###."],
        [".....", "..#..", ".##..", ".###.", "#####", "#####", ".###."],
        ["...#.", "..#..", ".###.", ".####", "#####", "#####", ".###."]]

    onPaint: {
        var c = getContext("2d"), l = Math.max(0, Math.min(1, share)); c.reset()
        var disc = function (x, y, r) { c.beginPath(); c.arc(x, y, r, 0, 6.2832); c.fill() }
        // a dot at column, row of the grid (or four small ones)
        var dot = function (col, row, colour, alpha) {
            c.fillStyle = colour; c.globalAlpha = alpha
            for (var a = 0; a < k; a++) for (var b = 0; b < k; b++) disc((col + (a + 0.5) / k) * p, (row + (b + 0.5) / k) * p, 2.45 / k)
        }
        if (look === "dial") ring(c, disc, l); else if (look === "hourglass") glass(dot, l); else candle(dot, l)
    }

    function ring(c, disc, l) {
        var n = 60 * k, m = Math.round(l * n), mid = width / 2
        for (var row = 0; row < 3 * k; row++) {
            var q = 76 - row * 7 / k, r = 2.6 / k * Math.pow(q / 76, 0.8)
            for (var i = 0; i < n; i++) {
                var a = 2 * Math.PI * (i + 0.5) / n, tip = l < 1 && i < m && i >= m - k
                c.globalAlpha = i < m ? 1 : 0.15; c.fillStyle = tip ? accent : ink
                disc(mid + Math.sin(a) * q, mid - Math.cos(a) * q, r)
            }
        }
    }

    // 9 dots wide and 18 tall, burning a dot at a time; the flame is only there while it runs
    function candle(dot, l) {
        var tall = 18, m = Math.max(9, Math.round(l * 9 * tall)), rows = Math.ceil(m / 9), last = m - (rows - 1) * 9, x, y
        for (y = 0; y < tall; y++) for (x = 0; x < 9; x++) {
            var lit = y < rows - 1 || (y === rows - 1 && Math.abs(x - 4) <= (last - 1) / 2)
            dot(4 + x, 24 - y, ink, lit ? 1 : 0.08)
        }
        for (x = 0; x < 17; x++) dot(x, 25, ink, 0.5)
        var top = 24 - rows
        if (!running) { dot(8, top, ink, 0.6); return }
        var f = flames[[0, 1, 0, 2, 0, 0, 1, 2, 0, 1, 0, 2][frame]]
        for (y = 0; y < 7; y++) for (x = 0; x < 5; x++) if (f[y][x] === "#") dot(6 + x, top - 6 + y, accent, 1)
    }

    // half-widths from the rim (row 0) to the neck (row 11); the lower half is the upper one turned over
    function glass(dot, l) {
        var n = 11, r, i, s, up = [], low = []
        var half = function (r) { return Math.max(1, Math.round(9 * (1 - Math.pow(Math.min(r, n - 1) / n, 1.5)))) }
        for (r = 1; r < n; r++) for (i = 1 - half(r); i < half(r); i++) { if (r > 1) up.push([r, i]); low.push([r, i]) }
        up.sort((a, b) => b[0] - a[0] || Math.abs(b[1]) - Math.abs(a[1]))                                   // from the neck up; the middle goes first
        low.sort((a, b) => a[0] + Math.abs(a[1]) * 0.45 - b[0] - Math.abs(b[1]) * 0.45)                     // a heap on the floor
        var m = Math.round(l * up.length)
        for (i = 1 - half(1); i < half(1); i++) dot(10 + i, 2, ink, 0.12)
        up.forEach((q, at) => dot(10 + q[1], 1 + q[0], at < m ? accent : ink, at < m ? 1 : 0.12))
        low.forEach((q, at) => dot(10 + q[1], 24 - q[0], at < up.length - m ? accent : ink, at < up.length - m ? 1 : 0.12))
        for (r = 0; r <= n; r++) for (s = -1; s <= 1; s += 2) { dot(10 + s * half(r), 1 + r, ink, 1); dot(10 + s * half(r), 24 - r, ink, 1) }
        for (i = -10; i <= 10; i++) { dot(10 + i, 0, ink, 1); dot(10 + i, 25, ink, 1) }
        if (running) for (r = 11; r < 21; r++) if ((r + 12 - frame) % 3 === 0) dot(10, r, accent, 1)
    }
}
