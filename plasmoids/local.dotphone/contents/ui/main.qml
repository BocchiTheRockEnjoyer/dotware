import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import "DotFont.js" as DotFont
import "Layouts.js" as Layouts

// Your phone's battery and signal, through KDE Connect, and a button that rings it. It only asks KDE Connect what it
// already knows (every half minute while the board can be seen), and never touches the phone's media or notifications.
PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property bool dense: Plasmoid.configuration.dense
    // "classic", or one of Layouts.js' (always in fine dots): "phone", "dial", "list" or "split"; a round board has its own
    readonly property string layout: ["phone", "dial", "list", "split"].indexOf(Plasmoid.configuration.layout) >= 0 && !round ? Plasmoid.configuration.layout : "classic"
    readonly property bool fine: dense || layout !== "classic"
    readonly property int k: fine ? 2 : 1
    readonly property bool round: Plasmoid.configuration.boardStyle === "round"
    readonly property int cols: round ? 62 : 64 * k
    readonly property int rows: round ? 62 : 34 * k
    property var dots: []
    property var button: null           // where the ring button is, in dots: [x, y, width, height]
    property var waves: []              // what the charging wave runs through, in up to 60 steps: [how far along, its boxes]
    // Layouts.js' list as those steps, so the wave changes a few things at a time and not every dot
    function steps(list) {
        var by = {}
        list.forEach(b => { var n = Math.floor(b[4] * 60); (by[n] = by[n] || []).push(b) })
        return Object.keys(by).map(n => [n / 60, by[n]])
    }

    // ---- KDE Connect ----
    property string link: "wait"        // "wait", "off" (it isn't running), "none" (no phone paired), "ok"
    property var phone: null            // { id, name, type, near, charge (-1: unknown), charging, bars (-1: unknown) }
    property double rungAt: 0
    property bool ringFailed: false
    // KDE Connect can get stuck on an old battery reading. Bluetooth gives one too, in coarse steps and without saying
    // whether the phone is charging: the board takes that one when they're linked over Bluetooth only, or when the two are
    // too far apart for the steps to explain
    readonly property string bus: "busctl --user --auto-start=no --json=short --timeout=3 "
    // one line per paired device: its id, then what each part of it says (a part that's switched off says nothing)
    readonly property string ask: "a=$(" + bus + "call org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon devices bb false true 2>/dev/null) || { echo off; exit; }; "
        + "for i in $(printf %s \"$a\" | grep -oE '[0-9A-Za-z_]{16,}'); do p=/modules/kdeconnect/devices/$i; echo \"id $i\"; "
        + bus + "get-property org.kde.kdeconnect $p org.kde.kdeconnect.device name type isReachable 2>/dev/null; echo battery; "
        + bus + "get-property org.kde.kdeconnect $p/battery org.kde.kdeconnect.device.battery charge isCharging 2>/dev/null; echo signal; "
        + bus + "get-property org.kde.kdeconnect $p/connectivity_report org.kde.kdeconnect.device.connectivity_report cellularNetworkStrength 2>/dev/null; echo way; "
        + "w=$(" + bus + "get-property org.kde.kdeconnect $p org.kde.kdeconnect.device activeProviderNames reachableAddresses 2>/dev/null); printf '%s\\n' \"$w\"; echo blue; "
        + "m=$(printf %s \"$w\" | grep -oE '([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}' | head -1 | tr a-f: A-F_); "
        + "[ -z \"$m\" ] || for h in hci0 hci1; do busctl --system --auto-start=no --json=short --timeout=3 get-property org.bluez /org/bluez/$h/dev_$m org.bluez.Battery1 Percentage 2>/dev/null && break; done; done; true"
    P5Support.DataSource {
        id: sh; engine: "executable"
        onNewData: (src, d) => {
            disconnectSource(src)
            if (src === root.ask) root.heard(String(d.stdout || ""))
            else if (d["exit code"] !== 0) { root.ringFailed = true; root.build() }
        }
    }
    function heard(text) {
        if (text.trim() === "off") { link = "off"; phone = null; build(); return }
        var all = [], part = "", d = null
        text.split("\n").forEach(l => {
            if (l.indexOf("id ") === 0) { d = { id: l.slice(3), said: { device: [], battery: [], signal: [], way: [], blue: [] } }; all.push(d); part = "device" }
            else if (["battery", "signal", "way", "blue"].indexOf(l) >= 0) part = l
            else if (d && l) try { d.said[part].push(JSON.parse(l).data) } catch (e) {}
        })
        all = all.filter(d => d.said.device.length === 3).map(d => {
            var s = d.said, b = s.battery.length === 2 ? s.battery : [-1, false]
            var ways = s.way[0] || [], blue = ways.length > 0 && ways.every(w => /bluetooth/i.test(w)), far = s.blue.length > 0 && b[0] >= 0 && Math.abs(s.blue[0] - b[0]) > 25, own = far || (blue && s.blue.length > 0)
            return { id: d.id, name: String(s.device[0]), type: s.device[1], near: s.device[2] === true, blue: blue, rough: far && !blue,
                     charge: own ? s.blue[0] : b[0], charging: !own && b[1] === true, bars: s.signal.length ? s.signal[0] : -1 }
        })
        var want = Plasmoid.configuration.device.trim().toLowerCase()
        if (want) all = all.filter(d => d.name.toLowerCase() === want)
        // in reach first, then phones before tablets and computers
        var rank = d => (d.near ? 0 : 10) + (["phone", "smartphone"].indexOf(d.type) >= 0 ? 0 : d.type === "tablet" ? 1 : 2)
        all.sort((a, b) => rank(a) - rank(b))
        phone = all[0] || null; link = phone ? "ok" : "none"; build()
    }
    function look() { sh.connectSource(ask) }
    function ring() {
        if (!phone || !phone.near || !/^[0-9A-Za-z_]+$/.test(phone.id)) return
        sh.connectSource(bus + "call org.kde.kdeconnect /modules/kdeconnect/devices/" + phone.id + "/findmyphone org.kde.kdeconnect.device.findmyphone ring # " + Date.now())
        rungAt = Date.now(); ringFailed = false; build(); calm.restart()
    }
    Timer { id: calm; interval: 4000; onTriggered: { root.rungAt = 0; root.build() } }
    readonly property string settings: [Plasmoid.configuration.device, Plasmoid.configuration.showRing, dense, round, layout].join("\n")
    onSettingsChanged: Qt.callLater(() => { root.build(); root.look() })

    // ---- the board ----
    readonly property bool canRing: Plasmoid.configuration.showRing && !!phone && phone.near
    property real wave: -1              // how far the charging wave has got, -1 when there's none
    property bool over: false           // the pointer is on the button
    onOverChanged: build()
    function build() {
        var font = fine ? DotFont.fine : DotFont.small, k = root.k, step = font.A[0].length + 1, p = phone
        var t = new Array(cols * rows).fill(0)
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < cols && y < rows) t[y * cols + x] = s }
        function text(str, x, y, s) { DotFont.write(put, font, str, x, y, s) }
        function middle(str, y, s) { text(str, Math.round((cols - DotFont.width(font, str)) / 2), y, s) }
        function box(x, y, w, h, s) { for (var a = 0; a < h * k; a++) for (var b = 0; b < w * k; b++) put(x * k + b, y * k + a, s) }
        button = null; waves = []
        if (link === "wait") { dots = t; return }
        if (round) {
            // a circle: the name, the battery (the ring too, green while it charges) and the button
            var mid = function (str, y, s) { DotFont.middle(put, DotFont.fine, str, y, s) }, there = !!p && p.near && p.charge >= 0, red = there && p.charge <= 20 && !p.charging
            mid(p ? p.name.normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[\u2018\u2019]/g, "'").toUpperCase() : link === "off" ? "KDE" : "NO", p ? 13 : 18, 1)
            if (there) DotFont.number(put, p.charge + (p.charge < 100 ? "%" : ""), 24, red ? 4 : 1, 2)
            else if (p) { mid(p.near ? "NO INFO" : "OUT OF", 23, 3); if (!p.near) mid("REACH", 32, 3) }
            else { mid(link === "off" ? "CONNECT" : "PHONE", 27, 1); mid(link === "off" ? "IS OFF" : "PAIRED", 36, 3) }
            if (canRing) button = [16, 41, 30, 11]
            if (canRing) mid(rungAt ? (ringFailed ? "ERROR" : "SENT") : "RING", 43, over ? 1 : 2)
            DotFont.fill(put, there ? Math.max(0.02, p.charge / 100) : 0, red ? 4 : there && p.charging ? 7 : 1)
            if (there && p.charging) waves = steps(DotFont.ring.filter(d => d[2] < p.charge / 100).map(d => [d[0], d[1], 1, 1, d[2] * 100 / p.charge]))
            dots = t; return
        }
        if (!p) {
            middle(link === "off" ? "KDE CONNECT" : "NO PHONE", 11 * k, 1); middle(link === "off" ? "ISN'T RUNNING" : "PAIRED YET", 19 * k, 3)
            dots = t; return
        }
        var tag = p.near && p.charge >= 0 ? (p.charge <= 20 && !p.charging ? "LOW" : p.charging ? "CHARGING" : p.blue ? "BLUETOOTH" : p.rough ? "ROUGHLY" : "BATTERY") : ""
        if (layout !== "classic") {
            var made = Layouts.draw(layout, put, { name: p.name.normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[\u2018\u2019]/g, "'").toUpperCase(), bars: p.near ? p.bars : -1,
                known: tag !== "", charge: p.charge, low: tag === "LOW", charging: p.charging, label: tag, near: p.near, ring: !canRing ? "" : !rungAt ? "RING" : ringFailed ? "ERROR" : "SENT" })
            button = made.button; waves = steps(made.wave); dots = t; return
        }
        // the name, without accents (the dot letters have none), cut to leave room for the signal
        var bars = p.near && p.bars >= 0
        text(p.name.normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[\u2018\u2019]/g, "'").toUpperCase().slice(0, Math.floor(((bars ? 48 : 60) * k + 1) / step)).trim(), 2 * k, 2 * k, 1)
        if (bars) for (var i = 0; i < 4; i++) box(51 + i * 3, 6 - i, 2, i + 1, i < p.bars ? 1 : 3)
        var known = p.near && p.charge >= 0, low = known && p.charge <= 20 && !p.charging
        if (known) {
            // digits 10k dots wide with 2k between them, like the clock's
            var str = String(p.charge), x = 2 * k, px = 2 * k
            for (i = 0; i < str.length; i++, x += 12 * k) {
                var g = DotFont.big[Number(str[i])]
                for (var r = 0; r < 7; r++) for (var o = 0; o < 5; o++) if (g[r][o] === "#")
                    for (var q = 0; q < px * px; q++) put(x + o * px + q % px, 9 * k + r * px + Math.floor(q / px), low ? 4 : 1)
            }
            text("%", x + k, 9 * k, low ? 4 : 2)
            if (p.charging) ["..##", ".##.", "##..", "####", "..##", ".##.", "##.."].forEach((l, y) => { for (var c = 0; c < 4; c++) if (l[c] === "#") box(50 + c * 2, 9 + y * 2, 2, 2, 2) })
            var lit = Math.max(1, Math.round(p.charge / 100 * 60 * k))
            for (i = 0; i < 60 * k * k; i++) { var n = i % (60 * k); if (n < lit) put(2 * k + n, 31 * k + Math.floor(i / (60 * k)), low ? 4 : n < lit - k ? 1 : 2) }
        } else middle(p.near ? "NO BATTERY INFO" : "OUT OF REACH", 14 * k, 3)
        if (known) text(tag, 2 * k, 25 * k, low ? 4 : 3)
        if (canRing) button = [41 * k, 23 * k, 23 * k, 8 * k]
        if (canRing) { var word = rungAt ? (ringFailed ? "ERROR" : "SENT") : "RING"; text(word, 62 * k - DotFont.width(font, word), 25 * k, over ? 1 : 2) }
        dots = t
    }

    fullRepresentation: Item {
        LayoutMirroring.enabled: false; LayoutMirroring.childrenInherit: true      // the same way round in every language: only some of it would flip
        id: full
        Layout.preferredWidth: 416
        Layout.preferredHeight: 221
        Layout.minimumWidth: root.fine ? 260 : 200
        Layout.minimumHeight: root.fine ? 138 : 106
        Timer { interval: 30000; repeat: true; triggeredOnStart: true; running: full.visible; onTriggered: root.look() }
        BoardFace { id: face; anchors.fill: parent; cols: root.cols; rows: root.rows; dense: root.fine; dots: root.dots
            Repeater {
                model: root.waves
                Item {
                    id: step
                    required property var modelData
                    readonly property real off: Math.abs(root.wave - modelData[0]) / 0.4        // from the middle of the wave, 1 at its edge
                    visible: off < 1; opacity: off < 1 ? 0.45 + 0.45 * Math.cos(Math.PI * off) : 0
                    Repeater {
                        model: step.modelData[1]
                        Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]; color: "#a5f5ae" }
                    }
                }
            }
        }
        // While the phone charges, a soft wave runs through its battery every four seconds
        Timer {
            property real t: 0
            interval: 50; repeat: true; running: full.visible && root.waves.length > 0 && !!root.phone && root.phone.charge < 100
            onTriggered: { t = (t + 0.05) % 4; root.wave = t / 4 * 1.8 - 0.4 }
            onRunningChanged: if (!running) { t = 0; root.wave = -1 }
        }
        // the button (RING, with some room around it for the pointer)
        MouseArea {
            readonly property var at: root.button || [0, 0, 0, 0]
            visible: root.canRing && !!root.button
            x: full.width / 2 + (at[0] - root.cols / 2) * face.pitch; y: full.height / 2 + (at[1] - root.rows / 2) * face.pitch
            width: at[2] * face.pitch; height: at[3] * face.pitch
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button; Accessible.name: "Ring " + (root.phone ? root.phone.name : "your phone")
            onContainsMouseChanged: root.over = containsMouse
            onClicked: if (!root.rungAt) root.ring()
        }
    }
}
