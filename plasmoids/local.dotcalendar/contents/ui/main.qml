import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import "DotFont.js" as DotFont
import org.kde.plasma.core as PlasmaCore

// The month on an LED board, in the same dots as the clock board. Today is lit in the accent colour.
// "Dense dots" doubles the dots each way (as on the Dense Dot Clock) and uses its finer 5x7 lettering.
PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property bool dense: Plasmoid.configuration.dense
    readonly property bool round: Plasmoid.configuration.boardStyle === "round"
    readonly property int cols: round ? 62 : dense ? 148 : 74
    readonly property int rows: round ? 62 : dense ? 104 : 52
    readonly property bool monday: Plasmoid.configuration.mondayFirst
    property date today: new Date()
    property var dots: []          // what BoardFace draws: 0 off, 1 lit, 2 accent, 3 dim
    onMondayChanged: build()
    onRoundChanged: Qt.callLater(build)
    onDenseChanged: Qt.callLater(build)    // after the board has both its new width and height
    onTodayChanged: build()
    // checks once a minute whether the day has changed
    Timer { interval: 60000; repeat: true; running: true; onTriggered: { var d = new Date(); if (d.getDate() !== root.today.getDate()) root.today = d } }

    function build() {
        if (round) { buildRound(); return }
        if (dense) { buildDense(); return }
        var t = new Array(cols * rows).fill(0), d = today
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < cols && y < rows) t[y * cols + x] = s }
        function word(str, x, y, s) { DotFont.write(put, DotFont.small, str, x, y, s) }
        var names = ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]
        word(names[d.getMonth()], 2, 2, 1)
        var yr = String(d.getFullYear()); word(yr, cols - 2 - yr.length * 4 + 1, 2, 2)
        var heads = monday ? "MTWTFSS" : "SMTWTFS"
        for (var c = 0; c < 7; c++) word(heads[c], 2 + c * 10 + 3, 9, 3)
        var first = new Date(d.getFullYear(), d.getMonth(), 1), days = new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()
        var off = (first.getDay() + (monday ? 6 : 0)) % 7
        for (var n = 1; n <= days; n++) {
            var i = off + n - 1, col = i % 7, wk = Math.floor(i / 7), s = n === d.getDate() ? 2 : ((monday ? col >= 5 : (col === 0 || col === 6)) ? 3 : 1)
            var str = String(n), x = 2 + col * 10 + (str.length === 1 ? 3 : 1)
            word(str, x, 15 + wk * 6, s)
            if (n === d.getDate()) { put(1 + col * 10, 17 + wk * 6, 2); put(11 + col * 10, 17 + wk * 6, 2) }    // a dot each side of today (there's no room under it)
        }
        dots = t
    }
    // a circle: today's date, and how much of the month has gone along the edge
    function buildRound() {
        var t = new Array(cols * rows).fill(0), d = today, en = Qt.locale("en_US")
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < cols && y < rows) t[y * cols + x] = s }
        DotFont.middle(put, DotFont.fine, d.toLocaleDateString(en, "MMM").toUpperCase(), 10, 2)
        DotFont.number(put, String(d.getDate()), 21, 1, 3)
        DotFont.middle(put, DotFont.fine, d.toLocaleDateString(en, "ddd").toUpperCase(), 45, 3)
        DotFont.fill(put, d.getDate() / new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate(), 1)
        dots = t
    }
    function buildDense() {
        var t = new Array(cols * rows).fill(0), d = today
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < cols && y < rows) t[y * cols + x] = s }
        function word(str, x, y, s, k) { DotFont.write(put, DotFont.fine, str, x, y, s, k) }     // k: each letter pixel drawn k x k dots
        var names = ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]
        word(names[d.getMonth()], 5, 4, 1, 2)
        var yr = String(d.getFullYear()); word(yr, cols - 5 - yr.length * 6 + 1, 11, 2, 1)
        var heads = monday ? "MTWTFSS" : "SMTWTFS"
        for (var c = 0; c < 7; c++) word(heads[c], 4 + c * 20 + 7, 23, 3, 1)
        var first = new Date(d.getFullYear(), d.getMonth(), 1), days = new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()
        var off = (first.getDay() + (monday ? 6 : 0)) % 7
        for (var n = 1; n <= days; n++) {
            var i = off + n - 1, col = i % 7, wk = Math.floor(i / 7), s = n === d.getDate() ? 2 : ((monday ? col >= 5 : (col === 0 || col === 6)) ? 3 : 1)
            var str = String(n), w = str.length * 6 - 1, x = 4 + col * 20 + Math.floor((20 - w) / 2), y = 34 + wk * 11
            word(str, x, y, s, 1)
            if (n === d.getDate()) for (var u = -1; u <= w; u++) put(x + u, y + 8, 2)     // underline today
        }
        dots = t
    }
    Component.onCompleted: build()

    fullRepresentation: Item {
        Layout.preferredWidth: 481
        Layout.preferredHeight: 338
        Layout.minimumWidth: 200
        Layout.minimumHeight: 160
        BoardFace { anchors.fill: parent; cols: root.cols; rows: root.rows; dense: root.dense; dots: root.dots }
    }
}
