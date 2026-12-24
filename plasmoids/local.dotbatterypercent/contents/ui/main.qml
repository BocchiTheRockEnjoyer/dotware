import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC

PlasmoidItem {
    id: root
    // warnings keep their own red whatever the accent colour (framework-dots-accent only rewrites the theme's orange shades)
    readonly property color warn: "#ff3d2e"

    // KDE underlines the whole tray while its hidden-icons popup is open; underline just the arrow
    property Item trayLine: null
    property Item trayArrow: null
    function findItem(item, test) {
        if (!item) return null
        if (test(item)) return item
        for (var i = 0; i < item.children.length; i++) { var r = findItem(item.children[i], test); if (r) return r }
        return null
    }
    function fixTrayLine() {
        if (trayLine && trayArrow && trayArrow.visible && trayLine.highlightedItem && trayLine.highlightedItem === trayLine.parent)
            trayLine.changeHighlightedItem(trayArrow, true)
    }
    Timer {
        property int tries: 0
        interval: 2000; repeat: true; running: !root.trayLine && tries < 30
        onTriggered: {
            tries++
            var w = root.Window.window; if (!w) return
            var line = root.findItem(w.contentItem, i => typeof i.changeHighlightedItem === "function" && i.highlightedItem !== undefined)
            if (!line) return
            var arrow = root.findItem(line.parent, i => i.arrowAnimationDuration !== undefined)
            if (arrow) { root.trayArrow = arrow; root.trayLine = line; root.fixTrayLine() }
        }
    }
    Connections { target: root.trayLine; function onHighlightedItemChanged() { root.fixTrayLine() } }
    readonly property var bat: source.data["Battery"]
    readonly property bool present: !!bat && bat["Has Battery"] !== false && bat["Percent"] !== undefined
    readonly property int percent: present ? bat["Percent"] : 0
    // Go by what the battery itself says. UPower's "plugged in" flag can get stuck on after a flaky
    // charger drops out (it then claims the adapter is online while the battery is discharging).
    // "NoCharge" = plugged in but held, e.g. at a charge limit, so that one still asks the adapter.
    readonly property string batState: { var b = (bat && bat["Sources"] || [])[0]; return b && batSource.data[b] ? batSource.data[b]["State"] || "" : "" }
    readonly property bool acPlugged: !!source.data["AC Adapter"] && source.data["AC Adapter"]["Plugged in"] === true
    readonly property bool charging: batState === "Charging" || batState === "FullyCharged" || (batState === "NoCharge" && acPlugged) || (batState === "" && acPlugged)
    readonly property bool low: percent <= 20 && !charging
    // 10%: tell the window glow once per discharge (it pulses red)
    readonly property bool veryLow: present && percent <= Math.max(1, Plasmoid.configuration.warnLevel) && !charging
    onVeryLowChanged: if (veryLow && Plasmoid.configuration.warnGlow) Plasmoid.configuration.warnAt = String(Date.now())
    // Dot Settings' Auto power mode: Laptop on battery, PC plugged in. A short wait rides out a wobbly plug.
    onChargingChanged: if (present) powerTick.restart()
    Timer { id: powerTick; interval: 3000; onTriggered: sh.run("\"$HOME/.local/bin/framework-dots-settings\" tick-power >/dev/null 2>&1; true") }
    // and when a screen is plugged in or out, for looks that switch by themselves
    readonly property int screens: Qt.application.screens.length
    onScreensChanged: powerTick.restart()
    Timer { interval: 8000; running: true; onTriggered: { powerTick.restart(); if (root.present) sh.run(root.tool + " charge-apply >/dev/null 2>&1; " + root.tool + " touchpad-apply >/dev/null 2>&1; true") } }     // and once after logging in (with your charge limit and touchpad feel)
    // After waking (the clock jumped while this timer slept): the haptic touchpad forgets its click force and haptic
    // strength without power, so set Dot Settings' ones again once it has settled
    Timer {
        property double last: Date.now()
        interval: 10000; running: root.present; repeat: true
        onTriggered: { var now = Date.now(); if (now - last > 40000) sh.run("sleep 5; " + root.tool + " touchpad-apply >/dev/null 2>&1; true"); last = now }
    }

    // 5x7 dot digits
    readonly property var digits: [
        [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
        ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
        [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
        [".###.", "#...#", "....#", "..##.", "....#", "#...#", ".###."],
        ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
        ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
        [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
        ["#####", "....#", "...#.", "..#..", "..#..", "..#..", "..#.."],
        [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
        [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."]
    ]
    readonly property string text: String(percent)
    readonly property int bodyCols: Math.max(2, text.length) * 6 - 1 + 6      // digits + gaps + padding and outline; one digit gets the room of two
    readonly property real pitch: 2

    // Outline dots light up left to right with the charge; digits stay bright.
    function buildDots() {
        var out = [], n = bodyCols, left = Math.round((n - (text.length * 6 - 1)) / 2)      // the number in the middle
        function outline(x, y) { out.push({ x: x, y: y, k: (x + 0.5) / n * 100 <= percent || x === 0 ? "on" : "dim" }) }
        for (var x = 1; x < n - 1; x++) { outline(x, 0); outline(x, 10) }
        for (var y = 1; y < 10; y++) { outline(0, y); outline(n - 1, y) }
        for (var t = 4; t <= 6; t++) out.push({ x: n, y: t, k: charging ? "red" : (percent >= 99 ? "on" : "dim") })
        for (var i = 0; i < text.length; i++) {
            var g = digits[Number(text[i])]
            for (var r = 0; r < 7; r++)
                for (var c = 0; c < 5; c++)
                    if (g[r][c] === "#") out.push({ x: left + i * 6 + c, y: 2 + r, k: low ? "warn" : "on" })
        }
        return out
    }
    readonly property var dots: present ? buildDots() : []

    // While charging, a green wave runs through the battery left to right every two seconds
    readonly property color waveColor: "#5ec26a"
    property real wave: -10            // column at the front of the wave
    property real waveT: 0
    readonly property bool waving: present && charging && percent < 100
    Timer {
        interval: 50; repeat: true; running: root.waving
        onTriggered: {
            root.waveT = (root.waveT + 0.05) % 2.0
            root.wave = root.waveT < 1.2 ? root.waveT / 1.2 * (root.bodyCols + 5) - 1 : -10
        }
        onRunningChanged: if (!running) { root.wave = -10; root.waveT = 0 }
    }
    // 1 at the front of the wave, fading over the three columns behind it
    function waveAt(x) { var d = root.wave - x; return root.waving && d >= 0 && d < 4 ? 1 - d / 4 : 0 }

    // ---- the pop-up: charge, power profile, brightness and keep awake, all in one place ----
    readonly property bool dark: { var b = Kirigami.Theme.backgroundColor; return 0.299 * b.r + 0.587 * b.g + 0.114 * b.b < 0.5 }
    readonly property color ink: Kirigami.Theme.textColor
    property var info: ({})          // from upower
    property string profile: ""      // power-saver, balanced, performance ("" if not available)
    property bool awake: false       // keep awake is on
    property bool canAwake: true
    // the battery charge limit: a percent (100 = none), "setup" (needs the password extra once) or "none" (can't here)
    property string charge: ""
    readonly property string tool: "\"$HOME/.local/bin/framework-dots-settings\""
    readonly property int chargeAt: { var n = Number(charge); return n > 0 && n < 100 ? n : 0 }
    // After you flip something, a check that was already running can come back with the old state and flip the switch
    // back until the next one. So for a few seconds a reading that disagrees with what you just chose is ignored.
    property double awakeHold: 0
    property double chargeHold: 0
    property double profileHold: 0
    // charging to full this time (the limit comes back once it's full; framework-dots-settings charge-once)
    property bool once: false
    property double onceHold: 0
    function setOnce(on) { once = on; onceHold = Date.now() + 8000; sh.run(tool + " charge-once " + (on ? "on" : "off") + " >/dev/null 2>&1; true"); later.restart() }
    function setCharge(on) {
        charge = on ? "80" : "100"; chargeHold = Date.now() + 8000
        sh.run(tool + " set charge " + (on ? 80 : "off") + " >/dev/null 2>&1; true"); later.restart()
    }
    readonly property string awakeCmd: "kde-inhibit --power --screenSaver sleep 99999998"   // how older versions ran it
    // Keep awake runs as its own little user service, so restarting the taskbar doesn't end it (as a child of plasmashell
    // it was stopped along with it). It ends at logout.
    readonly property string awakeUnit: "framework-dots-awake"
    readonly property var cup: ["...........", "..#..#..#..", ".#..#..#...", "...........", "#########..", "#.......###", "#.......#.#", "#.......#.#", "#.......###", ".#.....#...", "..#####...."]
    function setAwake(on) {
        awake = on; awakeHold = Date.now() + 8000
        sh.run(on ? "systemd-run --user --quiet --collect --unit=" + awakeUnit + " kde-inhibit --power --screenSaver sleep infinity >/dev/null 2>&1 || setsid -f " + awakeCmd + " >/dev/null 2>&1"
                  : "systemctl --user stop " + awakeUnit + " 2>/dev/null; pkill -fx '" + awakeCmd + "'; pkill -fx 'sleep 99999998'")
        later.restart()
    }
    function setProfile(p) { profile = p; profileHold = Date.now() + 8000; sh.run("powerprofilesctl set " + p); later.restart() }
    // "13.8 minutes" -> "14 min", "1.2 hours" -> "1 h 12 min"
    function fmtTime(t) {
        var m = /([\d.]+)\s*(\w+)/.exec(t || ""); if (!m) return ""
        var n = parseFloat(m[1]), mins = /^h/.test(m[2]) ? n * 60 : /^d/.test(m[2]) ? n * 1440 : /^s/.test(m[2]) ? n / 60 : n
        mins = Math.max(1, Math.round(mins))
        var h = Math.floor(mins / 60), r = mins % 60
        return h ? h + " h" + (r ? " " + r + " min" : "") : r + " min"
    }
    // charge or discharge speed, e.g. "31 W" or "7.6 W"
    readonly property string watts: { var w = parseFloat(info["energy-rate"]); return w > 0.05 ? (w >= 10 ? Math.round(w) : w.toFixed(1)) + " W" : "" }
    P5Support.DataSource { id: sh; engine: "executable"; onNewData: (s, d) => disconnectSource(s); function run(c) { connectSource(c) } }
    // reads battery details, the power profile and whether keep awake is on
    P5Support.DataSource {
        id: probe
        engine: "executable"
        readonly property string cmd: "LC_ALL=C; b=$(upower -e 2>/dev/null | grep -m1 BAT); [ -n \"$b\" ] && upower -i \"$b\" | sed -n 's/^ *\\(time to empty\\|time to full\\|energy-rate\\|capacity\\|charge-cycles\\|state\\): *\\(.*\\)$/U|\\1|\\2/p'; echo \"P|$(powerprofilesctl get 2>/dev/null)\"; command -v kde-inhibit >/dev/null && echo 'A|1' || echo 'A|0'; { systemctl --user is-active --quiet " + root.awakeUnit + " || pgrep -fx '" + root.awakeCmd + "' >/dev/null; } && echo 'K|1' || echo 'K|0'; echo \"C|$(" + root.tool + " charge 2>/dev/null)\"; echo \"O|$(" + root.tool + " charge-once status 2>/dev/null)\""
        interval: root.expanded ? 5000 : 60000
        connectedSources: [cmd]
        onNewData: (src, d) => {
            var i = {}, now = Date.now()
            d.stdout.split("\n").forEach(l => {
                var f = l.split("|")
                if (f[0] === "U") i[f[1]] = f[2]
                else if (f[0] === "P") { var p = f[1] || ""; if (p === root.profile || now > root.profileHold) { root.profile = p; root.profileHold = 0 } }
                else if (f[0] === "A") root.canAwake = f[1] === "1"
                else if (f[0] === "K") { var k = f[1] === "1"; if (k === root.awake || now > root.awakeHold) { root.awake = k; root.awakeHold = 0 } }
                else if (f[0] === "O") { var o = f[1] === "on"; if (o === root.once || now > root.onceHold) { root.once = o; root.onceHold = 0 } }
                else if (f[0] === "C") { var c = f[1] || "none"; if ((Number(c) > 0 && Number(c) < 100) === (root.chargeAt > 0) || now > root.chargeHold) { root.charge = c; root.chargeHold = 0 } }
            })
            root.info = i
            if (root.once && root.percent >= 99) sh.run(root.tool + " charge-once tick >/dev/null 2>&1; true")      // full: the limit comes back
        }
    }

    // ---- sleep: how much charge each sleep cost, and how much of it was real hardware sleep ----
    // Every 30 s it notes the battery's energy and the kernel's count of sleeps; when the count has gone up, the drop since
    // the last note is what that sleep cost. /sys/power/suspend_stats/last_hw_sleep says how long the chip was in its
    // deepest state, which is what keeps the drain low. Both on battery only.
    property var sleeps: { try { var l = JSON.parse(Plasmoid.configuration.sleepLog || "[]"); return Array.isArray(l) ? l : [] } catch (e) { return [] } }
    property var napLast: null
    P5Support.DataSource {
        id: nap
        engine: "executable"
        interval: 30000
        readonly property string cmd: "b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1); [ -n \"$b\" ] || exit 0; if [ -r \"$b/energy_now\" ]; then echo \"E|$(cat \"$b/energy_now\")|$(cat \"$b/energy_full\")\"; else v=$(cat \"$b/voltage_min_design\"); echo \"E|$(( $(cat \"$b/charge_now\") * v / 1000000 ))|$(( $(cat \"$b/charge_full\") * v / 1000000 ))\"; fi; echo \"S|$(cat /sys/power/suspend_stats/success 2>/dev/null)|$(cat /sys/power/suspend_stats/last_hw_sleep 2>/dev/null || echo -1)\""
        connectedSources: root.present && Plasmoid.configuration.trackSleep ? [cmd] : []
        onNewData: (src, d) => {
            var e = 0, full = 0, n = -1, hw = -1
            String(d.stdout || "").split("\n").forEach(l => {
                var f = l.split("|")
                if (f[0] === "E") { e = Number(f[1]) || 0; full = Number(f[2]) || 0 }
                else if (f[0] === "S") { n = f[1] === "" ? -1 : Number(f[1]); hw = f[2] === "" ? -1 : Number(f[2]) }
            })
            if (!e || n < 0) return
            var now = Date.now(), was = root.napLast
            root.napLast = { t: now, e: e, full: full, n: n, plugged: root.charging }
            if (!was || n <= was.n || was.plugged || root.charging || e > was.e) return
            var hours = (now - was.t) / 3600000
            if (hours < 0.25) return                                   // a short nap says little
            var lost = was.e - e
            var row = [now, Math.round(hours * 100) / 100, Math.round(lost / 1e6 / hours * 100) / 100, Math.round(lost / Math.max(1, full) * 1000) / 10,
                       hw >= 0 ? Math.round(Math.min(1, hw / 1e6 / (hours * 3600)) * 100) / 100 : -1]
            var l = root.sleeps.concat([row]).slice(-20)
            root.sleeps = l; Plasmoid.configuration.sleepLog = JSON.stringify(l)
        }
    }
    readonly property var lastSleep: sleeps.length && Date.now() - sleeps[sleeps.length - 1][0] < 3 * 86400000 ? sleeps[sleeps.length - 1] : null
    // charge history from UPower, read only while the pop-up is open
    property var history: []
    readonly property bool dense: Plasmoid.configuration.dense
    readonly property int histCols: dense ? 144 : 72      // 10 or 20 minutes each
    property string histOut: ""
    onHistColsChanged: history = buildHistory(histOut)
    property real histStart: 0
    P5Support.DataSource {
        id: hist
        engine: "executable"
        readonly property string cmd: "b=$(upower -e 2>/dev/null | grep -m1 BAT); [ -n \"$b\" ] && gdbus call --system --dest org.freedesktop.UPower --object-path \"$b\" --method org.freedesktop.UPower.Device.GetHistory charge 90000 500 2>/dev/null"
        interval: 60000
        connectedSources: root.expanded ? [cmd] : []
        onNewData: (src, d) => { root.histOut = d.stdout; root.history = root.buildHistory(d.stdout) }
    }
    function buildHistory(out) {
        var pts = [], re = /\((?:uint32 )?(\d+), ([\d.]+), (?:uint32 )?(\d+)\)/g, m
        while ((m = re.exec(out)) !== null) pts.push({ t: +m[1], v: +m[2], s: +m[3] })
        pts.sort((a, b) => a.t - b.t)
        var now = Date.now() / 1000, span = 86400, step = span / histCols, cols = [], i = -1, first = 0, prev = null
        histStart = now - span
        for (var x = 0; x < histCols; x++) {
            var end = now - span + (x + 1) * step
            while (i + 1 < pts.length && pts[i + 1].t <= end) i++
            var p = i >= 0 ? pts[i] : null
            // the newest column follows the live reading
            if (x === histCols - 1 && present) p = { v: percent, s: charging ? 1 : 2 }
            var ch = false
            for (var k = first; k <= i; k++) if (pts[k].s === 1 || pts[k].s === 4 || pts[k].s === 5) ch = true
            if (p && prev && p.v > prev.v) ch = true                   // the charge went up, even if the charger kept dropping out
            if (x === histCols - 1 && charging) ch = true
            cols.push(p && p.v > 0 ? { level: p.v, charging: ch } : null)
            prev = p && p.v > 0 ? p : null
            first = i + 1
        }
        return cols
    }
    // the report under the graph: the week's average draw on battery, and what's busiest now (framework-dots-battery-report)
    property var report: ({})
    P5Support.DataSource {
        id: reportSource
        engine: "executable"
        readonly property string cmd: "python3 \"$HOME/.local/bin/framework-dots-battery-report\" --top " + Math.max(1, Math.min(10, Plasmoid.configuration.busiestCount)) + " 2>/dev/null"
        interval: 30000
        connectedSources: root.expanded ? [cmd] : []
        onNewData: (src, d) => { try { root.report = JSON.parse(d.stdout || "{}") } catch (e) {} }
    }
    Timer { id: later; interval: 1500; onTriggered: { probe.disconnectSource(probe.cmd); probe.connectSource(probe.cmd) } }
    onExpandedChanged: if (root.expanded) later.restart()
    Plasmoid.status: present ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus
    toolTipMainText: i18n("Battery: %1%", percent)
    toolTipSubText: charging ? i18n("Plugged in") : i18n("On battery")

    P5Support.DataSource {
        id: source
        engine: "powermanagement"
        connectedSources: ["Battery", "AC Adapter"]
    }
    // the battery's own source (Battery0 …), on its own so connecting it doesn't loop back into the list above
    P5Support.DataSource {
        id: batSource
        engine: "powermanagement"
        connectedSources: root.bat && root.bat["Sources"] || []
    }

    compactRepresentation: MouseArea {
        onClicked: root.expanded = !root.expanded
        Layout.minimumWidth: grid.width + (cupIcon.visible ? cupIcon.width + 9 : 0) + Kirigami.Units.smallSpacing * 2      // the cup sits a little closer to the battery than tray icons are to each other, as one pair
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        Layout.fillHeight: true
        // keep awake: click the cup to switch it; it lights up while it's on
        DotIcon {
            id: cupIcon
            visible: root.canAwake
            anchors { left: parent.left; leftMargin: Kirigami.Units.smallSpacing; verticalCenter: parent.verticalCenter }
            rows: root.cup; pitch: 2           // the battery's own dot spacing and height
            color: root.awake ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
            opacity: root.awake ? 1 : 0.45
            MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: root.setAwake(!root.awake) }
        }
        Item {
            id: grid
            anchors { right: parent.right; rightMargin: Kirigami.Units.smallSpacing; verticalCenter: parent.verticalCenter }
            width: (root.bodyCols + 1) * root.pitch
            height: 11 * root.pitch
            Repeater {
                model: root.dots
                Rectangle {
                    required property var modelData
                    readonly property real w: root.waveAt(modelData.x)
                    x: modelData.x * root.pitch + (root.pitch - width) / 2
                    y: modelData.y * root.pitch + (root.pitch - height) / 2
                    width: 1.7; height: 1.7; radius: 0.85
                    antialiasing: true
                    color: w > 0 ? Qt.tint(modelData.k === "red" ? Kirigami.Theme.highlightColor : modelData.k === "warn" ? root.warn : Kirigami.Theme.textColor, Qt.rgba(root.waveColor.r, root.waveColor.g, root.waveColor.b, Math.min(1, w * 1.4)))
                         : modelData.k === "red" ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                    opacity: modelData.k === "dim" ? 0.3 + 0.7 * w : 1
                }
            }
        }
    }
    fullRepresentation: Item {
        // In the tray the pop-up is the tray's size, wider than this asks for, so the column fills it, keeping the same
        // margin all round, instead of sitting in the middle with wide sides.
        readonly property real pad: 26
        Layout.preferredWidth: 300 + 2 * pad
        Layout.preferredHeight: col.implicitHeight + 2 * pad
        Layout.minimumWidth: Layout.preferredWidth
        Layout.minimumHeight: Layout.preferredHeight
        Layout.maximumWidth: Layout.preferredWidth
        Layout.maximumHeight: Layout.preferredHeight
        ColumnLayout {
            id: col
            anchors.centerIn: parent
            width: Math.max(300, parent.width - 2 * parent.pad)
            spacing: 12
            RowLayout {
                spacing: 12
                Text { text: root.percent + "%"; font.family: "FD Dots"; font.pointSize: 26; color: root.low ? root.warn : root.ink; Layout.alignment: Qt.AlignVCenter }
                ColumnLayout {
                    spacing: 2; Layout.fillWidth: true; Layout.alignment: Qt.AlignVCenter
                    PC.Label {
                        Layout.fillWidth: true; horizontalAlignment: Text.AlignRight
                        text: (root.charging ? (root.percent >= 99 ? "Charged" : "Charging") : "On battery") + (root.watts && !(root.charging && root.percent >= 99) ? " · " + root.watts : "")
                    }
                    PC.Label {
                        Layout.fillWidth: true; horizontalAlignment: Text.AlignRight; opacity: 0.6; font: Kirigami.Theme.smallFont
                        text: root.charging ? (root.info["time to full"] && root.percent < 99 ? root.fmtTime(root.info["time to full"]) + " to full" : "")
                                            : (root.info["time to empty"] ? root.fmtTime(root.info["time to empty"]) + " to empty" : "")
                    }
                }
            }
            History {
                visible: Plasmoid.configuration.showGraph
                opacity: root.history.length > 0 ? 1 : 0       // keeps its space while loading, so the popup doesn't change size
                Layout.alignment: Qt.AlignHCenter
                columns: root.history; start: root.histStart; rows: root.dense ? 40 : 20; pitch: (col.width - axisW) / root.histCols
                ink: root.ink; accent: Kirigami.Theme.highlightColor
            }
            // the week in one short line, and what's busiest now: the top one, click for the top five as dot bars
            ColumnLayout {
                visible: Plasmoid.configuration.showWeek || (Plasmoid.configuration.showSleep && !!root.lastSleep) || Plasmoid.configuration.showBusiest
                spacing: 2; Layout.fillWidth: true
                PC.Label {
                    visible: Plasmoid.configuration.showWeek
                    Layout.fillWidth: true; elide: Text.ElideRight; font: Kirigami.Theme.smallFont; opacity: 0.7
                    text: "This week: " + (root.report.watts ? root.report.watts + " W" + (root.report.hours ? " \u00b7 ~" + Math.round(root.report.hours) + " h a charge" : "")
                                                            : root.report.busiest ? "not enough yet" : "\u2026")
                }
                PC.Label {
                    visible: !!root.lastSleep && Plasmoid.configuration.showSleep
                    Layout.fillWidth: true; elide: Text.ElideRight; font: Kirigami.Theme.smallFont; opacity: 0.7
                    text: !root.lastSleep ? "" : "Last sleep: " + root.fmtTime(root.lastSleep[1] + " hours") + " \u00b7 \u2212" + root.lastSleep[3] + "% \u00b7 " + root.lastSleep[2] + " W"
                          + (root.lastSleep[4] >= 0 && root.lastSleep[4] < 0.5 ? " \u00b7 light" : "")
                }
                MouseArea {
                    id: busy
                    visible: Plasmoid.configuration.showBusiest
                    property bool open: false
                    readonly property var list: root.report.busiest || []
                    Layout.fillWidth: true; implicitHeight: busyRow.implicitHeight
                    enabled: list.length > 1; hoverEnabled: true; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: open = !open
                    Connections { target: root; function onExpandedChanged() { busy.open = false } }
                    Accessible.role: Accessible.Button; Accessible.name: "Busiest now"
                    RowLayout {
                        id: busyRow; anchors { left: parent.left; right: parent.right }
                        spacing: 6
                        PC.Label {
                            Layout.fillWidth: true; elide: Text.ElideRight; font: Kirigami.Theme.smallFont
                            opacity: busy.containsMouse ? 0.9 : 0.55
                            text: busy.open ? "Busiest now" : "Busiest now: " + (!root.report.busiest ? "\u2026" : busy.list.length ? busy.list[0][0] + " " + busy.list[0][1] + "%" : "nothing much")
                        }
                        Kirigami.Icon {
                            visible: busy.enabled; source: "go-down-symbolic"; opacity: busy.containsMouse ? 0.9 : 0.55
                            Layout.preferredWidth: Kirigami.Units.iconSizes.small; Layout.preferredHeight: Kirigami.Units.iconSizes.small
                            rotation: busy.open ? 180 : 0
                            Behavior on rotation { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                        }
                    }
                }
                Repeater {
                    model: busy.open && busy.visible ? busy.list : []
                    RowLayout {
                        required property var modelData
                        Layout.fillWidth: true; Layout.topMargin: 3; spacing: 10
                        PC.Label { text: modelData[0]; elide: Text.ElideRight; Layout.fillWidth: true; font: Kirigami.Theme.smallFont; opacity: 0.75 }
                        DotBar { cols: 14; rows: 1; pitch: 8; value: modelData[1] / Math.max(1, busy.list[0][1]); Layout.alignment: Qt.AlignVCenter }
                        PC.Label { text: modelData[1] + "%"; Layout.preferredWidth: 40; horizontalAlignment: Text.AlignRight; font: Kirigami.Theme.smallFont; opacity: 0.6 }
                    }
                }
            }
            RowLayout {
                visible: root.profile !== ""
                spacing: 8; Layout.fillWidth: true
                Repeater {
                    model: [["power-saver", "Saver", [".....#.....", "....###....", "...#####...", "..#######..", "..#######..", ".#########.", ".#########.", ".#########.", "..#######..", "...#####...", "..........."]],
                            ["balanced", "Balanced", ["...........", ".####.####.", ".#.......#.", ".#.......#.", ".####.####.", "...........", ".####.####.", ".#.......#.", ".#.......#.", ".####.####.", "..........."]],
                            ["performance", "Fast", ["......##...", ".....##....", "....##.....", "...######..", "......##...", ".....##....", "....##.....", "...##......", "..##.......", ".##........", "..........."]]]
                    Tile { required property var modelData; Layout.fillWidth: true; Layout.preferredWidth: 1; ink: root.ink; label: modelData[1]; glyph: modelData[2]; active: root.profile === modelData[0]; onClicked: root.setProfile(modelData[0]) }
                }
                Tile { visible: root.canAwake; Layout.fillWidth: true; Layout.preferredWidth: 1; ink: root.ink; label: "Awake"; glyph: root.cup; active: root.awake; onClicked: root.setAwake(!root.awake) }
            }
            // the charge limit: stop at 80% (or what Dot Settings set), so a laptop that's mostly plugged in lasts longer
            RowLayout {
                visible: root.charge !== "" && root.charge !== "none" && root.charge !== "firmware"     // (a Framework: the firmware setup has it)
                spacing: 12; Layout.fillWidth: true
                ColumnLayout {
                    spacing: 2; Layout.fillWidth: true; Layout.alignment: Qt.AlignVCenter
                    PC.Label { text: "Stop charging at " + (root.chargeAt || 80) + "%"; Layout.fillWidth: true }
                    PC.Label {
                        Layout.fillWidth: true; opacity: 0.55; font: Kirigami.Theme.smallFont; wrapMode: Text.Wrap
                        text: root.charge === "setup" ? "Needs your password once" : root.once ? "Charging to full this time, then back to " + root.chargeAt + "%" : "Keeps the battery healthier"
                    }
                    PC.Label {
                        visible: root.chargeAt > 0 && root.charge !== "setup"
                        text: root.once ? "Cancel" : "Charge to full this time"
                        font.pointSize: Kirigami.Theme.smallFont.pointSize; color: Kirigami.Theme.highlightColor; opacity: fullTap.containsMouse ? 1 : 0.85
                        font.underline: fullTap.containsMouse
                        MouseArea { id: fullTap; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.setOnce(!root.once) }
                        Accessible.role: Accessible.Button; Accessible.name: text
                    }
                }
                PC.Button {
                    visible: root.charge === "setup"
                    text: "Set up"
                    onClicked: { sh.run(root.tool + " extras install charge >/dev/null 2>&1; true"); setupCheck.restart() }
                }
                PC.Switch {
                    Layout.alignment: Qt.AlignVCenter | Qt.AlignRight; Layout.rightMargin: -4      // its knob lines up with the graph's edge
                    visible: root.charge !== "setup"
                    checked: root.chargeAt > 0
                    onToggled: root.setCharge(checked)
                }
            }
            // after the password prompt: look again a few times
            Timer { id: setupCheck; interval: 4000; repeat: true; property int n: 0; onTriggered: { if (++n > 8 || root.charge !== "setup") { stop(); n = 0 } later.restart() } }
            PC.Label {
                visible: Plasmoid.configuration.showHealth
                Layout.fillWidth: true; opacity: 0.55; font: Kirigami.Theme.smallFont; wrapMode: Text.Wrap
                text: [root.info["capacity"] ? "health " + Math.round(parseFloat(root.info["capacity"])) + "%" : "",
                       root.info["charge-cycles"] && root.info["charge-cycles"] !== "N/A" ? root.info["charge-cycles"] + " cycles" : ""].filter(x => x).join(" · ")
            }
        }
    }
}
