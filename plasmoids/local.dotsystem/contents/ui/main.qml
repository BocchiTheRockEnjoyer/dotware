import QtQuick
import QtQuick.Layouts
import QtQml
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.plasma5support as P5Support
import "DotFont.js" as DotFont
import "Cores.js" as Cores
import "Layouts.js" as Layouts

// How the computer is doing, on an LED board: the processor, memory, temperature, graphics and network, in one of five
// layouts (Layouts.js): a city whose windows light up as the cores work, big numbers, dials, the chip itself, or one line.
PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property var cfg: Plasmoid.configuration
    readonly property var show: [["cpu", cfg.showCpu], ["mem", cfg.showMemory], ["temp", cfg.showTemp], ["gpu", cfg.showGpu], ["net", cfg.showNetwork]]
                                .filter(s => s[1]).map(s => s[0])
    readonly property bool round: cfg.boardStyle === "round"
    readonly property string layout: ["numbers", "dials", "chip", "small"].indexOf(cfg.layout) >= 0 ? cfg.layout : "city"
    readonly property int cols: round ? 62 : Layouts.W
    readonly property int rows: round ? 62 : Layouts.height(layout)
    property var now: ({ cpu: -1, mem: -1, temp: -1, gpu: -1, down: -1, up: -1 })
    property int tick: 0
    property var dots: []
    onRoundChanged: Qt.callLater(build)
    onLayoutChanged: Qt.callLater(build)
    onShowChanged: Qt.callLater(build)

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
            root.now = { cpu: root.value(cpu), mem: root.value(mem), temp: root.value(temp) || -1, gpu: root.value(gpu), down: root.value(down), up: root.value(up) }
            root.tick = (root.tick + 1) % 148
            root.build()
        }
    }

    // The cores, for the city and the chip: which threads share a core and which cores are the efficient ones, asked once.
    // Then a load for each thread.
    readonly property bool wantCores: !round && (layout === "city" || layout === "chip")
    property var cores: []
    property var loads: ({})
    P5Support.DataSource {
        engine: "executable"
        connectedSources: root.wantCores && !root.cores.length ? [Cores.ask] : []
        onNewData: (src, d) => { var l = Cores.parse(d.stdout); if (l.length) { root.cores = l; Qt.callLater(root.build) } }
    }
    Instantiator {
        model: root.wantCores ? root.cores.reduce((all, c) => all.concat(c.threads), []) : []
        S { required property int modelData; sensorId: "cpu/cpu" + modelData + "/usage"; onValueChanged: root.loads[modelData] = Math.max(0, root.value(this)) }
    }

    // bytes a second in at most four letters: 0K, 640K, 1.2M, 24M
    function rate(v) {
        if (v < 0) return "-"
        var kb = v / 1024, mb = kb / 1024
        return kb < 1000 ? Math.round(kb) + "K" : mb < 9.95 ? mb.toFixed(1) + "M" : mb < 1000 ? Math.round(mb) + "M" : (mb / 1024).toFixed(1) + "G"
    }
    function build() {
        var t = new Array(cols * rows).fill(0), now = root.now
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < cols && y < rows) t[y * cols + x] = s }
        if (round) {
            // a circle: the first reading big and as the ring, the next one under it
            var names = { cpu: "CPU", mem: "MEM", temp: "TEMP", gpu: "GPU", net: "NET" }, a = show[0], b = show[1]
            var say = function (s) { return s === "net" ? rate(now.down) : now[s] < 0 ? "-" : Math.round(now[s]) + (s === "temp" ? "°" : "%") }
            var mid = function (str, y, s) { DotFont.middle(put, DotFont.fine, str, y, s) }, amount = a && a !== "net" ? Math.max(0, now[a]) : 0, hot = amount >= 85
            if (a) {
                mid(names[a], 13, 3)
                if (a === "net") mid(say(a), 27, 1); else DotFont.number(put, say(a), 24, hot ? 4 : 1, 2)
                if (b) mid((b === "temp" || b === "net" ? "" : names[b] + " ") + say(b), 43, 2)
            }
            DotFont.fill(put, Math.min(1, amount / 100), hot ? 4 : 1)
        } else Layouts.draw(layout, put, { show: show, now: now, cores: cores, loads: loads, tick: tick, rate: rate })
        dots = t
    }

    fullRepresentation: Item {
        Layout.preferredWidth: 481
        Layout.preferredHeight: 351
        Layout.minimumWidth: 200
        Layout.minimumHeight: 60
        BoardFace { anchors.fill: parent; cols: root.cols; rows: root.rows; dense: true; dots: root.dots }
    }
}
