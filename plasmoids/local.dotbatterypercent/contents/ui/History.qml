import QtQuick
import org.kde.plasma.components as PC
import org.kde.kirigami as Kirigami

// Battery level over the last 24 hours as a dot graph: one column per time slice, lit up to the charge
// at that time. Charging columns use the accent; slices without data (asleep, off) stay empty.
// Percent labels on the left, clock times underneath.
Item {
    id: g
    property var columns: []        // [{ level: 0-100, charging: bool }] or null for no data, oldest first
    property real start: 0          // unix time of the left edge
    property real span: 86400
    property int rows: 20
    property real pitch: 4
    property color ink: "white"
    property color accent: "orange"
    readonly property real axisW: 34
    readonly property bool twelve: /a/i.test(Qt.locale().timeFormat(Locale.ShortFormat))
    implicitWidth: axisW + dots.width
    implicitHeight: dots.height + stamp.implicitHeight + 4

    function hourLabel(d) {
        var h = d.getHours()
        if (!twelve) return (h < 10 ? "0" : "") + h + ":00"
        return (h % 12 === 0 ? 12 : h % 12) + (h < 12 ? " AM" : " PM")
    }
    // every 6 hours on the clock, left out when too close to an edge for its label
    readonly property var marks: {
        var out = [], d = new Date(start * 1000)
        d.setMinutes(0, 0, 0)
        while (d.getTime() / 1000 < start || d.getHours() % 6 !== 0) d.setHours(d.getHours() + 1)
        for (; d.getTime() / 1000 < start + span; d.setHours(d.getHours() + 6)) {
            var f = (d.getTime() / 1000 - start) / span
            if (f > 0.07 && f < 0.8) out.push({ f: f, label: hourLabel(d) })
        }
        return out
    }

    Repeater {
        model: [[100, 0], [50, 0.5], [0, 1]]
        PC.Label {
            required property var modelData
            text: modelData[0] + "%"
            font: Kirigami.Theme.smallFont; opacity: 0.55
            width: g.axisW - 6; horizontalAlignment: Text.AlignRight
            y: Math.max(0, Math.min(dots.height - height, modelData[1] * dots.height - height / 2))
        }
    }
    Canvas {
        id: dots
        x: g.axisW
        width: Math.max(1, g.columns.length) * g.pitch
        height: g.rows * g.pitch
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections { target: g; function onColumnsChanged() { dots.requestPaint() } function onInkChanged() { dots.requestPaint() } function onAccentChanged() { dots.requestPaint() } }
        onPaint: {
            var c = getContext("2d"); c.reset()
            var p = g.pitch, r = p * 0.38, half = Math.round(g.rows / 2)
            for (var x = 0; x < g.columns.length; x++) {
                var col = g.columns[x]
                var lit = col ? Math.max(1, Math.round(col.level / 100 * g.rows)) : 0
                for (var y = 0; y < g.rows; y++) {
                    var on = g.rows - y <= lit
                    var guide = y === half
                    c.globalAlpha = on ? 1 : guide ? 0.3 : (col ? 0.13 : 0.06)
                    c.fillStyle = on && col.charging ? g.accent : g.ink
                    c.beginPath(); c.arc(x * p + p / 2, y * p + p / 2, r, 0, 2 * Math.PI); c.fill()
                }
            }
        }
    }
    // time stamps under the graph
    Repeater {
        model: g.marks
        Item {
            required property var modelData
            x: g.axisW + modelData.f * dots.width; y: dots.height
            Rectangle { x: -0.5; width: 1; height: 3; color: g.ink; opacity: 0.4 }
            PC.Label { anchors.horizontalCenter: parent.left; y: 3; text: modelData.label; font: Kirigami.Theme.smallFont; opacity: 0.55 }
        }
    }
    PC.Label { id: stamp; x: g.axisW + dots.width - width; y: dots.height + 3; text: "now"; font: Kirigami.Theme.smallFont; opacity: 0.55 }
}
