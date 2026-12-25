import QtQuick
import "Cores.js" as Cores
// The processor from above: a block for each core, larger for the fast ones, that fills from the bottom as it works. A core
// with two threads has a side for each. Busy ones turn the accent colour.
DotCanvas {
    id: chip
    property var cores: []              // from Cores.parse
    property var loads: ({})            // cpu number: percent
    property int tick: 0                // counts up when the loads change
    readonly property real side: 132
    readonly property var plan: cores.length ? Cores.arrange(cores, side) : ({ cells: [], h: side })
    readonly property real boxW: side + 24
    readonly property real boxH: Math.max(72, plan.h) + 24
    implicitWidth: boxW + 38; implicitHeight: boxH + 38
    onTickChanged: requestPaint(); onPlanChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"), i, n, q; c.reset()
        var x0 = 19, y0 = 19, w = boxW, h = boxH
        // the legs, then the edge
        n = 10; for (i = 0; i < n; i++) { q = x0 + 14 + i * (w - 28) / (n - 1); [y0 - 9, y0 - 15, y0 + h + 9, y0 + h + 15].forEach(y => dot(c, q, y, 5.6, ink, 0.45)) }
        n = Math.max(3, Math.round(h / 15.6)); for (i = 0; i < n; i++) { q = y0 + 14 + i * (h - 28) / (n - 1); [x0 - 9, x0 - 15, x0 + w + 9, x0 + w + 15].forEach(x => dot(c, x, q, 5.6, ink, 0.45)) }
        n = Math.round(w / 6.5); for (i = 0; i <= n; i++) { dot(c, x0 + i * w / n, y0, 6, ink, 1); dot(c, x0 + i * w / n, y0 + h, 6, ink, 1) }
        n = Math.round(h / 6.5); for (i = 1; i < n; i++) { dot(c, x0, y0 + i * h / n, 6, ink, 1); dot(c, x0 + w, y0 + i * h / n, 6, ink, 1) }
        var top = y0 + (h - plan.h) / 2
        plan.cells.forEach(cell => {
            var t = cell.threads.length, inner = cell.size * 0.84, d = Math.max(2, Math.round(inner / 6.9)); d = Math.ceil(d / t) * t
            var gap = t > 1 ? inner * 0.08 : 0, p = (inner - gap * (t - 1)) / d, wide = d / t, tall = Math.max(2, Math.round(inner / p))
            var left = x0 + 12 + cell.x + (cell.size - inner) / 2, low = top + cell.y + (cell.size + p * tall) / 2
            cell.threads.forEach((cpu, s) => {
                var u = loads[cpu] || 0, all = wide * tall, m = u < 2 ? 0 : Math.max(1, Math.round(u / 100 * all))
                for (var j = 0; j < all; j++)
                    dot(c, left + s * (wide * p + gap) + (j % wide + 0.5) * p, low - (Math.floor(j / wide) + 0.5) * p, p, j < m && u >= 60 ? accent : ink, j < m ? 1 : 0.14)
            })
        })
    }
}
