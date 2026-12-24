import QtQuick
import org.kde.kirigami as Kirigami

// The city's day from midnight to midnight: the sun's path over the horizon, filled up to now
Item {
    id: sky
    required property var r                 // the clock (main.qml)
    readonly property var t: r.today
    // minutes after midnight; a sunset past midnight counts on
    readonly property real up: t ? r.minutes(t.rise) : 0
    readonly property real down: t ? r.minutes(t.set) + (t.set.slice(0, 10) > t.rise.slice(0, 10) ? 1440 : 0) : 0
    // a day the sun never rises comes as 00:00 to 00:00, and one it never sets as 00:00 to the next 00:00
    readonly property bool rises: down - up > 1 && down - up < 1439
    readonly property real mid: rises ? (up + down) / 2 : 720
    // how high the horizon cuts the sun's daily curve: over the top when it never rises, under it all when it never sets
    readonly property real cut: rises ? Math.cos((up - mid) / 720 * Math.PI) : down > up ? -1 : 1
    readonly property int at: r.cityMinutes
    implicitHeight: dots.height + label.height + 6
    // -1 (deepest) to 0 (the horizon) to 1 (noon)
    function height_(m) { var e = Math.cos((m - mid) / 720 * Math.PI) - cut; return e > 0 ? e / (1 - cut) : e < 0 ? e / (1 + cut) : 0 }
    DotFace {
        id: dots
        cols: 188; rows: 29
        dep: [sky.t, sky.at, k]
        draw: put => {
            if (!sky.t) return
            var n = cols * k, line = 18 * k, yAt = m => { var e = sky.height_(m); return Math.round(line - e * (e > 0 ? 14 : 6) * k) }
            for (var x = 0; x < n; x++) {
                var m = x / (n - 1) * 1440, y = yAt(m), past = m <= sky.at, colour = past ? accent : ink, j
                if (x % (2 * k) === 0) put(x, line, ink, 0.4)
                for (j = y + k; j < line; j++) put(x, j, colour, past ? 0.4 : 0.16)
                for (j = 0; j < k; j++) put(x, y + j, colour, y > line ? 0.35 : 1)
            }
            // the sun now, or the moon's grey once it has set
            // on a whole dot, so it's round, inside the strip even around midnight, with a dark ring so it stands clear of its path
            var size = 3.3 * k, ring = size + k, edge = Math.ceil(size), cy = yAt(sky.at), low = cy > line
            var cx = Math.max(edge, Math.min(n - 1 - edge, Math.round(sky.at / 1440 * (n - 1))))
            for (var a = -Math.ceil(ring); a <= ring; a++) for (var b = -Math.ceil(ring); b <= ring; b++) {
                var d = a * a + b * b
                if (d <= ring * ring) put(cx + a, cy + b, low ? ink : accent, d <= size * size ? 1 : 0)
            }
        }
    }
    // each stays on its own side of midday, so they don't meet on a short winter day
    readonly property real noon: mid / 1440 * dots.width
    component Time: Text { visible: sky.rises; y: dots.height + 6; color: Kirigami.Theme.textColor; opacity: 0.6; font: Kirigami.Theme.smallFont }
    Time { id: label; text: sky.t ? "Sunrise " + sky.r.clockOf(sky.t.rise) : ""; x: Math.max(0, Math.min(sky.up / 1440 * dots.width - width / 2, sky.noon - 8 - width)) }
    Time { text: sky.t ? "Sunset " + sky.r.clockOf(sky.t.set) : ""; x: Math.min(dots.width - width, Math.max(sky.down / 1440 * dots.width - width / 2, sky.noon + 8)) }
}
