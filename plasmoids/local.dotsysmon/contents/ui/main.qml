import QtQuick
import QtQuick.Layouts
import QtQml
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC
import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.plasma5support as P5Support
import "Cores.js" as Cores

PlasmoidItem {
    id: root
    // warnings keep their own red whatever the accent colour (framework-dots-accent only rewrites the theme's orange shades)
    readonly property color warn: "#ff3d2e"
    function n(s) { var v = Number(s.value); return isNaN(v) ? 0 : v }
    Sensors.Sensor { id: cpu; sensorId: "cpu/all/usage"; updateRateLimit: 3000 }
    Sensors.Sensor { id: mem; sensorId: "memory/physical/usedPercent"; updateRateLimit: 4000 }
    Sensors.Sensor { id: temp; sensorId: "cpu/all/averageTemperature"; updateRateLimit: 4000 }
    readonly property bool warmth: n(temp) > 0      // (0 is what comes back where there's no sensor)
    toolTipMainText: "System"
    toolTipSubText: "CPU " + Math.round(n(cpu)) + "%  Memory " + Math.round(n(mem)) + "%" + (warmth ? "  " + Math.round(n(temp)) + "°C" : "")

    compactRepresentation: MouseArea {
        // in a bar on the side of the screen things go under each other, shrunk if they're still too wide
        readonly property bool upright: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property real fit: upright ? Math.max(0.2, Math.min(1, (width - 4) / Math.max(1, row.width))) : 1
        readonly property real tall: row.implicitHeight * fit + Kirigami.Units.smallSpacing * 2
        Layout.minimumHeight: upright ? tall : 0; Layout.preferredHeight: upright ? tall : -1; Layout.maximumHeight: upright ? tall : Infinity
        Layout.minimumWidth: upright ? 0 : row.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: upright ? -1 : Layout.minimumWidth
        Layout.maximumWidth: upright ? Infinity : Layout.minimumWidth
        onClicked: root.expanded = !root.expanded
        Grid {
            id: row
            columns: parent.upright ? 1 : 3; horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter; scale: parent.fit
            anchors.centerIn: parent
            spacing: 10
            Repeater {
                // A fixed list, so a new reading only repaints the meters. (A list holding the readings rebuilt both
                // meters on every update, and a fresh canvas is blank for a frame: the bar flashed.)
                model: ["C", "M"]
                Row {
                    required property string modelData
                    readonly property real v: modelData === "C" ? root.n(cpu) : root.n(mem)
                    spacing: 5
                    Text { text: modelData; font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pointSize: 12; color: Kirigami.Theme.textColor; opacity: 0.6; anchors.verticalCenter: parent.verticalCenter }
                    DotBar { cols: 6; rows: 3; pitch: 5; value: parent.v / 100; hot: parent.v >= 85; anchors.verticalCenter: parent.verticalCenter }
                }
            }
            Text { visible: root.warmth; text: Math.round(root.n(temp)) + "°"; font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pointSize: 13; color: root.n(temp) >= 85 ? root.warn : Kirigami.Theme.textColor }
        }
    }
    fullRepresentation: Item {
        LayoutMirroring.enabled: false; LayoutMirroring.childrenInherit: true      // the same way round in every language: only some of it would flip
        id: view
        Layout.preferredWidth: wide + 32
        Layout.preferredHeight: col.implicitHeight + 32
        Layout.minimumWidth: Layout.preferredWidth
        Layout.minimumHeight: Layout.preferredHeight
        Layout.maximumWidth: Layout.preferredWidth
        Layout.maximumHeight: Layout.preferredHeight
        // Everything below is measured only while the pop-up is open
        readonly property bool live: root.expanded || Plasmoid.formFactor === PlasmaCore.Types.Planar
        readonly property var conf: Plasmoid.configuration
        // the layout, from Dot Settings
        readonly property string look: ["dials", "skyline", "chip", "small"].indexOf(conf.layout) >= 0 ? conf.layout : "tiles"
        readonly property real wide: 268
        function has(q) { return q.value !== undefined && q.value !== null && q.value !== "" && !isNaN(Number(q.value)) }
        function gb(v) { return (v / 1073741824).toFixed(v > 107374182400 ? 0 : 1) }
        function rate(v) { return v >= 1048576 ? (v / 1048576).toFixed(1) + " MB/s" : Math.round(v / 1024) + " KB/s" }
        function dur(v) { var d = Math.floor(v / 86400), h = Math.floor(v / 3600) % 24, m = Math.floor(v / 60) % 60; return d ? d + "d " + h + "h" : h ? h + "h " + m + "m" : m + "m" }
        component S: Sensors.Sensor { enabled: view.live; updateRateLimit: 2000 }
        S { id: gpu; sensorId: "gpu/all/usage" }
        S { id: freq; sensorId: "cpu/all/averageFrequency" }
        S { id: memUsed; sensorId: "memory/physical/used" }
        S { id: memTotal; sensorId: "memory/physical/total" }
        S { id: diskPct; sensorId: "disk/all/usedPercent"; updateRateLimit: 10000 }
        S { id: diskUsed; sensorId: "disk/all/used"; updateRateLimit: 10000 }
        S { id: diskTotal; sensorId: "disk/all/total"; updateRateLimit: 10000 }
        S { id: down; sensorId: "network/all/download" }
        S { id: up; sensorId: "network/all/upload" }
        S { id: upt; sensorId: "os/system/uptime"; updateRateLimit: 30000 }
        S { id: fan; sensorId: "lmsensors/cros_ec-isa-000c/fan1" }

        property string watts: ""
        property var apps: []
        // The pop-up opens at its final size: rows keep their space while their numbers arrive
        property bool gpuGone: false
        Timer { interval: 3000; running: view.live && !view.has(gpu); onTriggered: view.gpuGone = true }
        P5Support.DataSource {
            engine: "executable"
            interval: 5000
            connectedSources: view.live ? ["export LC_ALL=C; for b in /sys/class/power_supply/BAT*; do [ -e $b/power_now ] && awk '{printf \"W %.1f\\n\", $1/1e6}' $b/power_now || { [ -e $b/current_now ] && paste $b/current_now $b/voltage_now | awk '{printf \"W %.1f\\n\", $1*$2/1e12}'; }; echo \"S $(cat $b/status)\"; break; done; top -b -n 2 -d 0.6 -w 120 | awk '/^top/{n++} n==2 && $1 ~ /^[0-9]+$/ && $12 != \"top\" {n12=$12; for (i=13; i<=NF; i++) n12=n12 \" \" $i; c[n12]+=$9} END{for(k in c) if(c[k]>=1) print \"P\", c[k], k}' | sort -k2 -rn | head -4"] : []
            onNewData: (src, d) => {
                var w = "", st = "", list = []
                d.stdout.split("\n").forEach(l => {
                    var f = l.split(" ")
                    if (f[0] === "W") w = f[1]; else if (f[0] === "S") st = f.slice(1).join(" ")
                    else if (f[0] === "P" && Number(f[1]) > 0) list.push({ c: Math.round(Number(f[1])), n: f.slice(2).join(" ").replace(/^\.(.+?)(-(w|wr|wra|wrap|wrapp|wrappe|wrapped)?)?$/, "$1") })      // (NixOS runs ".plasmashell-wrapped")
                })
                view.watts = w ? w + " W " + (st === "Charging" ? "in" : st === "Discharging" ? "out" : "") : ""
                view.apps = list
            }
        }

        // The cores, asked once: which threads share a core, and which cores are the efficient ones. Then a load for each thread.
        property var cores: []
        property bool coresGone: false      // they keep their place until it's known that there are none: Plasma may not let an open pop-up grow
        property var loads: ({})
        property int tick: 0
        P5Support.DataSource {
            engine: "executable"
            connectedSources: view.live && !view.cores.length ? [Cores.ask] : []
            onNewData: (src, d) => { var l = Cores.parse(d.stdout); if (l.length) view.cores = l; view.coresGone = !l.length }
        }
        Instantiator {
            model: view.cores.reduce((all, c) => all.concat(c.threads), [])
            Sensors.Sensor {
                required property int modelData
                sensorId: "cpu/cpu" + modelData + "/usage"; enabled: view.live && view.conf.showCores; updateRateLimit: 2000
                onValueChanged: { view.loads[modelData] = root.n(this); gather.start() }
            }
        }
        Timer { id: gather; interval: 60; onTriggered: view.tick++ }       // they arrive one by one: draw them together
        readonly property var columns: { tick; return Cores.columns(cores, loads, 48) }

        // The four meters and the small numbers, by name, so the lists stay the same while the readings change
        readonly property var meters: ["cpu", "memory", "gpu", "disk"].filter(m => m === "cpu" ? conf.showCpu : m === "memory" ? conf.showMemory
            : m === "gpu" ? conf.showGpu && (!gpuGone || has(gpu)) : conf.showDisk && has(diskPct))
        readonly property var stats: !conf.showStats ? [] : ["down", "up", "power", "fan", "uptime"].filter(q => q === "power" ? watts !== "" : q === "fan" ? has(fan) : q === "uptime" ? has(upt) : true)
        readonly property var names: ({ cpu: "CPU", memory: "Memory", gpu: "GPU", disk: "Disk", down: "Down", up: "Up", power: "Power", fan: "Fan", uptime: "Uptime" })
        function pct(m) { return root.n(m === "cpu" ? cpu : m === "memory" ? mem : m === "gpu" ? gpu : diskPct) }
        function more(m) { return m === "cpu" ? degrees : m === "memory" && has(memUsed) ? gb(root.n(memUsed)) + " GB" : m === "disk" && has(diskUsed) ? gb(root.n(diskUsed)) + " GB" : "" }
        function whole(m) { return m === "memory" && has(memTotal) ? gb(root.n(memUsed)) + " of " + gb(root.n(memTotal)) + " GB" : m === "disk" && has(diskTotal) ? gb(root.n(diskUsed)) + " of " + gb(root.n(diskTotal)) + " GB" : "" }
        function stat(q) { return q === "down" ? rate(root.n(down)) : q === "up" ? rate(root.n(up)) : q === "power" ? watts : q === "fan" ? Math.round(root.n(fan)) + " rpm" : dur(root.n(upt)) }
        readonly property string ghz: has(freq) ? (root.n(freq) / 1000).toFixed(1) + " GHz" : ""
        readonly property string degrees: root.warmth ? Math.round(root.n(temp)) + "\u00b0C" : ""
        readonly property string mood: root.n(temp) >= 85 ? "Running hot" : root.n(mem) >= 90 ? "Memory nearly full" : root.n(diskPct) >= 95 ? "Disk nearly full"
            : root.n(cpu) >= 70 ? "Very busy" : root.n(cpu) >= 35 ? "Working" : "All calm"

        component Small: PC.Label { opacity: 0.6; font: Kirigami.Theme.smallFont; elide: Text.ElideRight; textFormat: Text.PlainText }
        component Big: Text { font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pointSize: 13; color: Kirigami.Theme.textColor }
        component Box: Rectangle { radius: 10; color: Qt.alpha(Kirigami.Theme.textColor, 0.06) }
        component Line: Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Kirigami.Theme.textColor; opacity: 0.12 }
        // a meter on one line: its name, a thin bar and the percent
        component Thin: RowLayout {
            required property string modelData
            spacing: 8; width: view.wide
            HoverHandler { id: over }
            PC.ToolTip.text: view.whole(modelData); PC.ToolTip.visible: over.hovered && PC.ToolTip.text !== ""; PC.ToolTip.delay: 600
            PC.Label { text: view.names[modelData]; Layout.preferredWidth: 54 }
            DotBar { cols: 22; rows: 1; pitch: 7; value: view.pct(modelData) / 100; hot: view.pct(modelData) >= 85 }
            Big { text: Math.round(view.pct(modelData)) + "%"; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight }
        }
        // the small numbers, a tile each: up to three in a row
        component Stats: Flow {
            id: flow
            readonly property int count: view.stats.length
            visible: count > 0
            Layout.preferredWidth: view.wide; spacing: 6
            Repeater {
                model: view.stats
                Box {
                    required property string modelData
                    required property int index
                    readonly property int inRow: flow.count === 4 ? 2 : flow.count === 5 ? (index < 3 ? 3 : 2) : flow.count
                    width: Math.floor((view.wide - 6 * (inRow - 1)) / inRow); height: 42
                    Small { text: view.names[modelData]; anchors.horizontalCenter: parent.horizontalCenter; y: 4 }
                    PC.Label { text: view.stat(modelData); y: 19; width: parent.width - 8; x: 4; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPointSize: 6 }
                }
            }
        }
        // the busiest programs, always four lines, so nothing moves when the list arrives
        component Busiest: Column {
            id: busy
            property bool bars: false
            property real room: view.wide
            Layout.preferredWidth: room; spacing: 2
            Item { width: busy.room; height: head.height + 2; Small { id: head; text: "Busiest" } Small { text: "% of one core"; anchors.right: parent.right; opacity: 0.4 } }
            Repeater {
                model: 4
                RowLayout {
                    required property int index
                    readonly property var app: view.apps[index]
                    width: busy.room; spacing: 6
                    PC.Label { text: app ? app.n : index === 0 && view.apps.length === 0 ? "Measuring\u2026" : " "; opacity: app ? 1 : 0.4; textFormat: Text.PlainText; elide: Text.ElideRight; Layout.fillWidth: true; Layout.preferredWidth: 60 }
                    DotBar { visible: busy.bars; opacity: app ? 1 : 0; cols: 15; rows: 1; pitch: 7; value: app ? app.c / Math.max(1, view.apps[0].c) : 0 }
                    PC.Label { text: app ? app.c + "%" : ""; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 42 }
                }
            }
        }

        Loader { id: col; anchors.centerIn: parent; sourceComponent: ({ tiles: tiles, dials: dials, skyline: skyline, chip: chipView, small: small })[view.look] }

        // Tiles: everything in its own box
        Component {
            id: tiles
            ColumnLayout {
                spacing: 6
                Flow {
                    visible: view.meters.length > 0
                    Layout.preferredWidth: view.wide; spacing: 6
                    Repeater {
                        model: view.meters
                        Box {
                            required property string modelData
                            required property int index
                            // an odd one at the end gets the whole row
                            readonly property bool full: index === view.meters.length - 1 && index % 2 === 0
                            readonly property real v: view.pct(modelData)
                            width: full ? view.wide : (view.wide - 6) / 2; height: 80
                            HoverHandler { id: over }
                            PC.ToolTip.text: view.whole(modelData); PC.ToolTip.visible: over.hovered && PC.ToolTip.text !== ""; PC.ToolTip.delay: 600
                            Small { text: view.names[modelData]; x: 12; y: 8 }
                            Small { text: view.more(modelData); anchors { right: parent.right; rightMargin: 12 } y: 8 }
                            Big { text: Math.round(parent.v) + "%"; font.pointSize: 22; x: 12; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 3 }
                            DotBar { x: 12; y: 65; cols: Math.floor((parent.width - 24) / 6); rows: 1; pitch: 6; value: parent.v / 100; hot: parent.v >= 85 }
                        }
                    }
                }
                Box {
                    visible: view.conf.showCores && !view.coresGone
                    Layout.preferredWidth: view.wide; implicitHeight: 66
                    Small { text: "Cores"; x: 12; y: 8 }
                    Small { text: view.ghz; anchors { right: parent.right; rightMargin: 12 } y: 8 }
                    Columns { x: 8; y: 28; width: parent.width - 16; values: view.columns; warn: root.warn }
                }
                Stats {}
                Box {
                    visible: view.conf.showBusiest
                    Layout.preferredWidth: view.wide; implicitHeight: list.implicitHeight + 18
                    Busiest { id: list; x: 12; y: 8; bars: true; room: view.wide - 24 }
                }
            }
        }

        // Dials: a ring for each
        Component {
            id: dials
            ColumnLayout {
                spacing: 12
                Grid {
                    visible: view.meters.length > 0
                    Layout.alignment: Qt.AlignHCenter
                    columns: 2; rowSpacing: 10
                    Repeater {
                        model: view.meters
                        Column {
                            required property string modelData
                            width: view.wide / 2; spacing: 4
                            Ring {
                                anchors.horizontalCenter: parent.horizontalCenter
                                value: view.pct(modelData) / 100
                                Big { anchors.centerIn: parent; text: Math.round(view.pct(modelData)); font.pointSize: 19 }
                            }
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
                                PC.Label { id: dialName; text: view.names[modelData] }
                                Small { text: view.more(modelData); visible: text !== ""; anchors.baseline: dialName.baseline }
                            }
                        }
                    }
                }
                Stats {}
                Busiest { visible: view.conf.showBusiest }
            }
        }

        // Skyline: how it's doing in words, and tall cores
        Component {
            id: skyline
            ColumnLayout {
                spacing: 12
                RowLayout {
                    Layout.preferredWidth: view.wide
                    Big { text: root.warmth ? Math.round(root.n(temp)) + "\u00b0" : ""; visible: text !== ""; font.pointSize: 40; color: root.n(temp) >= 85 ? root.warn : Kirigami.Theme.textColor }
                    ColumnLayout {
                        spacing: 1; Layout.fillWidth: true
                        PC.Label { text: view.mood; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight }
                        Small { text: view.apps.length ? view.apps[0].n + " is busiest" : " "; visible: view.conf.showBusiest; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight }
                        Small { text: view.ghz; visible: text !== ""; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight }
                    }
                }
                Columns { visible: view.conf.showCores && !view.coresGone; rows: 14; pitch: 7.4; Layout.preferredWidth: view.wide; values: view.columns; warn: root.warn }
                Row {
                    visible: view.meters.length > 0
                    spacing: 6
                    Repeater {
                        model: view.meters
                        Box {
                            required property string modelData
                            width: (view.wide - 6 * (view.meters.length - 1)) / view.meters.length; height: 56
                            Big { text: Math.round(view.pct(modelData)); font.pointSize: 17; anchors.horizontalCenter: parent.horizontalCenter; y: 5; color: view.pct(modelData) >= 85 ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor }
                            Small { text: view.names[modelData]; anchors.horizontalCenter: parent.horizontalCenter; y: 36 }
                        }
                    }
                }
                Stats {}
                Busiest { visible: view.conf.showBusiest }
            }
        }

        // Chip: the processor from above
        Component {
            id: chipView
            ColumnLayout {
                spacing: 10
                Chip { visible: view.conf.showCores; Layout.alignment: Qt.AlignHCenter; cores: view.cores; loads: view.loads; tick: view.tick }
                RowLayout {
                    visible: view.conf.showCpu
                    Layout.preferredWidth: view.wide; spacing: 12
                    Big { text: Math.round(root.n(cpu)) + "%"; font.pointSize: 22 }
                    ColumnLayout {
                        spacing: 0; Layout.fillWidth: true
                        Small { text: "Processor"; Layout.fillWidth: true }
                        PC.Label { text: view.ghz; visible: text !== "" }
                    }
                    Big { text: Math.round(root.n(temp)) + "\u00b0"; visible: root.warmth; font.pointSize: 22; color: root.n(temp) >= 85 ? root.warn : Kirigami.Theme.textColor }
                }
                Column {
                    visible: view.meters.some(m => m !== "cpu")
                    spacing: 3
                    Repeater { model: view.meters.filter(m => m !== "cpu"); Thin {} }
                }
                Stats {}
                Busiest { visible: view.conf.showBusiest }
            }
        }

        // Small: only what you need
        Component {
            id: small
            ColumnLayout {
                spacing: 8
                Column { visible: view.meters.length > 0; spacing: 3; Repeater { model: view.meters; Thin {} } }
                Line { visible: view.meters.length > 0 && (view.conf.showStats || view.conf.showBusiest) }
                RowLayout {
                    visible: view.conf.showStats
                    Layout.preferredWidth: view.wide
                    PC.Label { text: [view.degrees, view.watts.replace(/ (in|out)$/, "")].filter(t => t).join(" \u00b7 "); Layout.fillWidth: true }
                    PC.Label { text: "\u2193 " + view.rate(root.n(down)) }
                }
                RowLayout {
                    visible: view.conf.showBusiest
                    Layout.preferredWidth: view.wide
                    Small { text: "Busiest"; Layout.fillWidth: true }
                    PC.Label { text: view.apps.length ? view.apps[0].n + " " + view.apps[0].c + "%" : "Measuring\u2026"; textFormat: Text.PlainText; elide: Text.ElideRight; Layout.maximumWidth: 190 }
                }
            }
        }
    }
}
