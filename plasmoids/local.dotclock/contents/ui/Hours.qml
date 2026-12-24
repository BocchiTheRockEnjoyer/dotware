import QtQuick
import org.kde.kirigami as Kirigami

// The next 12 hours: the temperature as a dotted line, and the chance of rain as blue columns under it
Item {
    id: hours
    required property var r                 // the clock (main.qml)
    readonly property var list: r.hours
    readonly property real low: Math.min(...list.map(h => h.v))
    readonly property real high: Math.max(...list.map(h => h.v))
    implicitWidth: dots.width; implicitHeight: dots.height + 44
    // the line's row (of dots.rows) at a place along it, 0 to 1
    function row(at) {
        var p = at * (list.length - 1), a = Math.floor(p), b = Math.min(list.length - 1, a + 1), v = list[a].v + (list[b].v - list[a].v) * (p - a)
        return dots.rows - 5 - (v - low) / Math.max(4, high - low) * (dots.rows - 7)
    }
    DotFace {
        id: dots
        y: 20; cols: 90; rows: 14
        dep: [hours.list, hours.r.rainBlue, k]
        draw: put => {
            if (hours.list.length < 2) return
            for (var x = 0, n = cols * k, h = rows * k; x < n; x++) {
                var at = x / (n - 1), y = Math.round(hours.row(at) * k), now = x < 2 * k, j
                for (j = y + 2 * k; j < h; j++) put(x, j, ink, Math.max(0.12, 0.34 - (j - y) / k * 0.03))
                var wet = Math.round((hours.list[Math.round(at * (hours.list.length - 1))].p ?? 0) / 100 * 5 * k)
                for (j = 1; j <= wet; j++) put(x, h - j, hours.r.rainBlue)
                for (j = 0; j < 2 * k; j++) put(x, y + j, now ? accent : ink, now || j < k ? 1 : 0.6)
            }
        }
    }
    Repeater {
        model: hours.list.length > 1 ? 5 : 0
        Item {
            id: mark
            required property int index
            readonly property int n: Math.round(index / 4 * (hours.list.length - 1))
            readonly property real at: n / (hours.list.length - 1)
            component Mark: Text { x: Math.max(0, Math.min(hours.width - width, mark.at * hours.width - width / 2)); color: Kirigami.Theme.textColor; font: Kirigami.Theme.smallFont }
            Mark {
                id: temp
                text: hours.r.degrees(hours.list[mark.n].v)
                // clear of the highest dot under it
                y: { var top = 99; for (var i = 0; i <= 6; i++) top = Math.min(top, hours.row(Math.min(1, (x + width * i / 6) / hours.width))); return dots.y + Math.round(top) * dots.pitch - height - 1 }
            }
            Mark { y: dots.y + dots.height + 5; opacity: 0.6; text: mark.index ? hours.r.hourOf(hours.list[mark.n].t) : "now" }
        }
    }
}
