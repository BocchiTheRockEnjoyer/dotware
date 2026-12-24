import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.ksysguard.sensors as Sensors
import "DotFont.js" as DotFont

// The last few minutes of the computer on an LED board: a strip each for the processor, memory, temperature, graphics
// and network. A new column of dots comes in on the right every few seconds. In the network's strip, downloads grow up
// and uploads down, against the busiest moment on show.
PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property var cfg: Plasmoid.configuration
    readonly property bool dense: cfg.dense
    readonly property int k: dense ? 2 : 1
    readonly property var strips: [["cpu", cfg.showCpu], ["mem", cfg.showMemory], ["temp", cfg.showTemp], ["gpu", cfg.showGpu], ["net", cfg.showNetwork]]
                                  .filter(s => s[1]).map(s => s[0])
    readonly property bool round: cfg.boardStyle === "round"
    onRoundChanged: Qt.callLater(build)
    readonly property int cols: round ? 62 : 74 * k
    readonly property int rows: round ? 62 : (13 * Math.max(1, strips.length) + 2) * k
    readonly property int columns: 48 * k          // how many readings a strip shows
    property var past: []                          // the readings, oldest first: { cpu, mem, temp, gpu, down, up }
    property var dots: []
    onStripsChanged: Qt.callLater(build)
    onDenseChanged: Qt.callLater(build)

    component S: Sensors.Sensor { updateRateLimit: Math.max(1, root.cfg.every) * 1000 }
    S { id: cpu; sensorId: "cpu/all/usage"; enabled: root.cfg.showCpu }
    S { id: mem; sensorId: "memory/physical/usedPercent"; enabled: root.cfg.showMemory }
    S { id: temp; sensorId: "cpu/all/averageTemperature"; enabled: root.cfg.showTemp }
    S { id: gpu; sensorId: "gpu/all/usage"; enabled: root.cfg.showGpu }
    S { id: down; sensorId: "network/all/download"; enabled: root.cfg.showNetwork }
    S { id: up; sensorId: "network/all/upload"; enabled: root.cfg.showNetwork }
    function value(s) { var v = s.value; return v === undefined || v === null || v === "" || isNaN(Number(v)) ? -1 : Number(v) }      // -1: no reading
    Timer {
        interval: Math.max(1, root.cfg.every) * 1000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: {
            root.past = root.past.concat([{ cpu: root.value(cpu), mem: root.value(mem), temp: root.value(temp), gpu: root.value(gpu), down: root.value(down), up: root.value(up) }]).slice(-96)
            root.build()
        }
    }

    // bytes a second in at most four letters: 0K, 640K, 1.2M, 24M
    function rate(v) {
        if (v < 0) return "-"
        var kb = v / 1024, mb = kb / 1024
        return kb < 1000 ? Math.round(kb) + "K" : mb < 9.95 ? mb.toFixed(1) + "M" : mb < 1000 ? Math.round(mb) + "M" : (mb / 1024).toFixed(1) + "G"
    }
    function build() {
        var t = new Array(cols * rows).fill(0), font = dense ? DotFont.fine : DotFont.small, k = root.k
        var show = past.slice(-columns), now = past.length ? past[past.length - 1] : null, x0 = 24 * k + (columns - show.length)
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < cols && y < rows) t[y * cols + x] = s }
        function word(str, x, y, s) { DotFont.write(put, font, str, x, y, s) }
        // a column of n dots from row y, upwards or (way = 1) downwards, with its tip in the accent colour
        function column(x, y, n, way, hot) { for (var i = 0; i < n; i++) put(x, y + i * way, hot ? 4 : i >= n - k ? 2 : 3) }
        if (round) {
            // a circle: the first reading big and as the ring, the next one under it
            var names = { cpu: "CPU", mem: "MEM", temp: "TEMP", gpu: "GPU", net: "NET" }, a = strips[0], b = strips[1]
            var say = function (s) { return s === "net" ? rate(now ? now.down : -1) : !now || now[s] < 0 ? "-" : Math.round(now[s]) + (s === "temp" ? "°" : "%") }
            var mid = function (str, y, s) { DotFont.middle(put, DotFont.fine, str, y, s) }, amount = now && a && a !== "net" ? Math.max(0, now[a]) : 0, hot = amount >= 85
            if (a) {
                mid(names[a], 13, 3)
                if (a === "net") mid(say(a), 27, 1); else DotFont.number(put, say(a), 24, hot ? 4 : 1, 2)
                if (b) mid((b === "temp" || b === "net" ? "" : names[b] + " ") + say(b), 43, 2)
            }
            DotFont.fill(put, Math.min(1, amount / 100), hot ? 4 : 1)
            dots = t; return
        }
        strips.forEach(function (s, i) {
            var y = (2 + 13 * i) * k, high = 11 * k, v = now ? now[s] : -1
            var text = s === "net" ? rate(now ? now.down : -1) : v < 0 ? "-" : Math.round(v) + (s === "temp" ? "°" : "%")
            word({ cpu: "CPU", mem: "MEM", temp: "TEMP", gpu: "GPU", net: "NET" }[s], 3 * k, y, 3)
            word(text, 3 * k, y + (dense ? 11 : 6), s !== "net" && v >= 85 ? 4 : 1)
            if (s === "net") {
                var most = 65536, base = y + 7 * k - 1       // a quiet line stays flat instead of showing its smallest blips
                show.forEach(function (p) { most = Math.max(most, p.down, p.up) })
                show.forEach(function (p, c) {
                    column(x0 + c, base, Math.max(p.down > 0 ? 1 : 0, Math.round(p.down / most * 7 * k)), -1, false)
                    column(x0 + c, base + 1, Math.round(Math.max(0, p.up) / most * 4 * k), 1, false)
                })
            } else show.forEach(function (p, c) {
                if (p[s] < 0) return
                var part = s === "temp" ? (p[s] - 25) / 75 : p[s] / 100        // the temperature's strip runs from 25 to 100 degrees
                column(x0 + c, y + high - 1, Math.max(1, Math.round(Math.min(1, part) * high)), -1, p[s] >= 85)
            })
        })
        dots = t
    }

    fullRepresentation: Item {
        Layout.preferredWidth: 481
        Layout.preferredHeight: 351
        Layout.minimumWidth: 200
        Layout.minimumHeight: 60
        BoardFace { anchors.fill: parent; cols: root.cols; rows: root.rows; dense: root.dense; dots: root.dots }
    }
}
