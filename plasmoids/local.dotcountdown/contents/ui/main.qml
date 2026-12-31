import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "DotFont.js" as DotFont

// Counts the days to a date, in the clock board's digits. On the last day before a set time it counts hours and
// minutes, on the day it says so, and afterwards it counts the days since. The track along the bottom fills up from the
// day the date was set.
PlasmoidItem {
    id: root
    readonly property string hm: ({ "12": "h:mm AP", "24": "HH:mm" })[Plasmoid.configuration.hours] || Qt.locale().timeFormat(Locale.ShortFormat)      // 12 or 24 hours (Dot Settings), or as KDE has it
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property bool dense: Plasmoid.configuration.dense
    readonly property int k: dense ? 2 : 1
    readonly property bool round: Plasmoid.configuration.boardStyle === "round"
    readonly property int cols: round ? 62 : 64 * k
    readonly property int rows: round ? 62 : 34 * k
    readonly property string settings: [Plasmoid.configuration.label, Plasmoid.configuration.date, Plasmoid.configuration.time, dense, round, hm].join("\n")
    onSettingsChanged: Qt.callLater(build)
    property var dots: []
    // on each minute, and at least every 10 s (a timer stands still while the laptop sleeps); it redraws only if something changed
    property string shown: ""
    Timer { interval: 10; running: true; onTriggered: { root.build(); root.cheer(); interval = Math.min(10000, 60000 - Date.now() % 60000 + 20); start() } }

    // Over: fireworks on the wallpaper, once, as soon as the desktop can be seen (for twelve hours; on a day without a time, all day)
    function cheer() {
        var c = Plasmoid.configuration, key = c.date + " " + c.time
        if (!c.date || c.cheered === key) return
        var late = Date.now() - say(new Date()).goal, set = Number(c.since) || 0
        if (late < 0 || late > (c.time ? 43200000 : 86400000) || set > Date.now() - late) return
        wall.active = true
        if (wall.item && wall.item.start()) c.cheered = key
    }
    // the wallpaper's own file: it knows the wallpapers on every screen. Without that wallpaper there are none
    Loader { id: wall; active: false; source: "../../../../wallpapers/framework.dots.wallpaper/contents/ui/shared/Party.qml" }

    // what to say at a moment: { big: "12" | "TODAY" | "4:05", unit: ["DAYS", "AGO"], part: how much of the wait is over }
    function say(now) {
        var c = Plasmoid.configuration, d = c.date.split("-").map(Number), h = c.time ? c.time.split(":").map(Number) : [0, 0]
        var goal = new Date(d[0], d[1] - 1, d[2], h[0], h[1]), left = goal - now, since = Number(c.since) || 0
        var days = Math.round((new Date(d[0], d[1] - 1, d[2]) - new Date(now.getFullYear(), now.getMonth(), now.getDate())) / 86400000)
        var part = left <= 0 ? 1 : since && since < now ? (now - since) / (goal - since) : 0
        if (c.time && left > 0 && left < 86400000) {
            var m = Math.ceil(left / 60000)
            return { big: Math.floor(m / 60) + ":" + String(m % 60).padStart(2, "0"), unit: [], part: part, goal: goal }
        }
        if (days === 0) return { big: "TODAY", unit: [], part: 1, goal: goal }
        var n = Math.abs(days), unit = n === 1 ? "DAY" : "DAYS"
        return { big: String(n), unit: days < 0 ? [unit, "AGO"] : ["", unit], part: part, goal: goal }
    }
    function build() {
        var c = Plasmoid.configuration, en = Qt.locale("en_US"), font = dense ? DotFont.fine : DotFont.small, k = root.k, step = font.A[0].length + 1
        var w = c.date ? say(new Date()) : null, track = w ? Math.round(w.part * 60 * k) : 0
        var key = settings + "\n" + (w ? w.big + w.unit + track : "")
        if (key === shown) return
        shown = key
        var t = new Array(cols * rows).fill(0)
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < cols && y < rows) t[y * cols + x] = s }
        function middle(str, y, s, size) { DotFont.write(put, font, str, Math.round((cols - DotFont.width(font, str, size)) / 2), y, s, size) }
        if (round) {
            var mid = function (str, y, s) { DotFont.middle(put, DotFont.fine, str, y, s) }
            if (!w) { mid("SET A", 22, 1); mid("DATE", 32, 1) }
            else {
                mid(c.label.normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[\u2018\u2019]/g, "'").toUpperCase(), 13, 1)
                if (w.big === "TODAY") DotFont.middle(put, DotFont.small, w.big, 26, 2, 2)
                else DotFont.number(put, w.big, 24, 1, w.big.length > 4 && w.big.indexOf(":") < 0 ? 1 : 2)
                mid(w.unit.join(" ").trim(), 43, 2)
            }
            DotFont.fill(put, w ? w.part : 0, 1); dots = t; return
        }
        if (!w) { middle("SET A DATE", 11 * k, 1); middle("RIGHT-CLICK", 19 * k, 3); dots = t; return }
        // the name, without accents (the dot letters have none), cut to fit
        middle(c.label.normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[\u2018\u2019]/g, "'").toUpperCase().slice(0, Math.floor((60 * k + 1) / step)).trim(), 2 * k, 1)
        if (w.big === "TODAY") middle(w.big, (dense ? 9 : 8) * k, 2, dense ? 4 : 3)
        else {
            // digits 10k dots wide with 2k between them, the colon 2k wide, and the unit beside them if there's room
            var px = 2 * k, unitW = w.unit.length ? DotFont.width(font, w.unit.join("").length > 4 ? "DAYS" : w.unit.join("")) + 3 * k : 0
            var wide = 0; for (var i = 0; i < w.big.length; i++) wide += (w.big[i] === ":" ? 4 : 12) * k
            wide -= 2 * k
            if (wide + unitW > 62 * k) unitW = 0
            var x = Math.round((cols - wide - unitW) / 2), y = 9 * k
            for (i = 0; i < w.big.length; i++) {
                if (w.big[i] === ":") { for (var q = 0; q < px * px; q++) for (var b of [2, 4]) put(x + q % px, y + b * px + Math.floor(q / px), 2); x += 4 * k; continue }
                var g = DotFont.big[Number(w.big[i])]
                for (var r = 0; r < 7; r++) for (var o = 0; o < 5; o++) if (g[r][o] === "#") for (q = 0; q < px * px; q++) put(x + o * px + q % px, y + r * px + Math.floor(q / px), 1)
                x += 12 * k
            }
            if (unitW) { DotFont.write(put, font, w.unit[0], x + k, y + k, 2); DotFont.write(put, font, w.unit[1], x + k, y + 14 * k - font.A.length, 2) }
        }
        var when = w.goal.toLocaleDateString(en, "ddd d MMM"), year = w.goal.getFullYear()
        when += c.time ? " " + Qt.formatTime(w.goal, root.hm) : year !== new Date().getFullYear() ? " " + year : ""
        when = when.replace(/[\u202f\u00a0]/g, " ").toUpperCase()
        if (DotFont.width(font, when) > 60 * k) when = when.slice(4)       // no room for the day of the week
        middle(when, 25 * k, 3)
        if (w.part < 1) for (i = 0; i < 60 * k * k; i++) {
            var n = i % (60 * k)
            put(2 * k + n, 31 * k + Math.floor(i / (60 * k)), n < track - k ? 1 : n < Math.max(track, k) ? 2 : 0)
        }
        dots = t
    }

    fullRepresentation: Item {
        Layout.preferredWidth: 416
        Layout.preferredHeight: 221
        Layout.minimumWidth: root.dense ? 260 : 200
        Layout.minimumHeight: root.dense ? 138 : 106
        BoardFace { anchors.fill: parent; cols: root.cols; rows: root.rows; dense: root.dense; dots: root.dots }
    }
}
