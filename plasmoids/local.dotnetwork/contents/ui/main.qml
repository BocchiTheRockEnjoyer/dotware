import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels

// KDE's network icon follows NetworkManager's "primary" connection. A VPN kill switch (Proton's adds a dummy adapter
// with the best route) becomes that primary connection, and KDE then shows "no network" while you're online.
// This icon looks at the real Wi-Fi or wired connection instead, and uses the theme's locked icons while a VPN is up.
// The pop-up ends with the last hour as dots: Wi-Fi signal a minute a column (red where it dropped), and how much moved
// through it. Kept in memory only, so it starts afresh when Plasma does.
PlasmoidItem {
    id: root

    PlasmaNM.NetworkModel { id: everything }
    PlasmaNM.AppletProxyModel { id: sorted; sourceModel: everything }
    // the list, minus a kill switch's dummy adapter (it passes as "wired"), so it can't be switched off by accident
    KItemModels.KSortFilterProxyModel {
        id: shown
        sourceModel: sorted
        filterRowCallback: (row, parent) => {
            var i = sorted.index(row, 0, parent)
            return !(sorted.data(i, KItemModels.KRoleNames.role("Type")) === root.tWired && !/^(en|eth)/.test(sorted.data(i, KItemModels.KRoleNames.role("DeviceName")) || ""))
        }
    }
    PlasmaNM.Handler { id: handler }
    PlasmaNM.EnabledConnections { id: radios }
    PlasmaNM.ConnectionIcon { id: stock }          // KDE's own icon, used only while nothing is connected
    P5Support.DataSource { id: sh; engine: "executable"; onNewData: (s, d) => disconnectSource(s); function run(c) { connectSource(c) } }

    // NetworkManager's connection types (Type role); WireGuard isn't in PlasmaNM.Enums. A kill switch's dummy adapter
    // also shows up as "wired", so wired only counts on a real Ethernet port (en…, eth…).
    readonly property int tVpn: 11
    readonly property int tWired: 13
    readonly property int tWifi: 14
    readonly property int tWireGuard: 19

    // every connection, watched for changes
    property int changes: 0
    Instantiator {
        id: rows
        model: everything
        delegate: QtObject {
            readonly property int type: model.Type
            readonly property int connState: model.ConnectionState
            readonly property int signal: model.Signal
            readonly property string name: model.ItemUniqueName
            readonly property string device: model.DeviceName || ""
            onConnStateChanged: root.changes++
            onSignalChanged: root.changes++
            onNameChanged: root.changes++
        }
        onObjectAdded: root.changes++
        onObjectRemoved: root.changes++
    }
    readonly property var net: {
        changes
        var s = { wifi: null, wired: null, vpn: "", busy: false }
        for (var i = 0; i < rows.count; i++) {
            var r = rows.objectAt(i); if (!r) continue
            if (r.connState === PlasmaNM.Enums.Activating) s.busy = true
            if (r.connState !== PlasmaNM.Enums.Activated) continue
            if (r.type === tWifi && !s.wifi) s.wifi = { name: r.name, signal: r.signal, device: r.device }
            else if (r.type === tWired && /^(en|eth)/.test(r.device) && !s.wired) s.wired = { name: r.name, device: r.device }
            else if ((r.type === tVpn || r.type === tWireGuard) && !s.vpn) s.vpn = r.name
        }
        return s
    }
    readonly property bool limited: stock.connectivity === 2 || stock.connectivity === 3     // behind a sign-in page, or no internet
    readonly property string iconName: {
        var s = net, end = s.vpn ? "-locked" : limited ? "-limited" : ""
        if (s.wired) return "network-wired-activated" + end
        if (s.wifi) return "network-wireless-" + Math.min(100, Math.max(0, Math.round(s.wifi.signal / 20) * 20)) + end
        return stock.connectionIcon || "network-wireless-disconnected"
    }

    // ---- the last hour, a minute a column ----
    readonly property int cols: 60
    property var hour: []                       // [{ sig: 0-100 or -1 (not on Wi-Fi), down, up: bytes a second, drop }] oldest first
    property bool dropped: false                // the connection went away during this minute
    property var last: null                     // the previous byte counts: { t, rx, tx, dev }
    onNetChanged: if (radios.wirelessEnabled && !net.wifi && !net.wired && hour.length) dropped = true
    readonly property string device: net.wired ? net.wired.device : net.wifi ? net.wifi.device : ""
    function sample(rx, tx) {
        var t = Date.now(), down = 0, up = 0
        if (last && last.dev === device && rx >= last.rx && t > last.t) { down = (rx - last.rx) / (t - last.t) * 1000; up = (tx - last.tx) / (t - last.t) * 1000 }
        last = device ? { t: t, rx: rx, tx: tx, dev: device } : null
        var h = hour.slice(-(cols - 1))
        h.push({ sig: net.wifi ? net.wifi.signal : -1, down: down, up: up, drop: dropped || (radios.wirelessEnabled && !net.wifi && !net.wired) })
        hour = h; dropped = false
    }
    P5Support.DataSource {
        id: bytes
        engine: "executable"
        interval: 60000
        readonly property string cmd: root.device ? "cat /sys/class/net/" + root.device.replace(/[^A-Za-z0-9_.-]/g, "") + "/statistics/rx_bytes /sys/class/net/" + root.device.replace(/[^A-Za-z0-9_.-]/g, "") + "/statistics/tx_bytes 2>/dev/null" : "true"
        connectedSources: [cmd]
        onNewData: (src, d) => { var n = String(d.stdout || "").trim().split(/\s+/).map(Number); root.sample(n[0] || 0, n[1] || 0) }
    }
    function rate(b) { return b >= 1048576 ? (b / 1048576).toFixed(1) + " MB/s" : b >= 1024 ? Math.round(b / 1024) + " KB/s" : Math.round(b) + " B/s" }
    readonly property int drops: hour.filter(c => c.drop).length

    Plasmoid.icon: iconName
    Plasmoid.status: PlasmaCore.Types.ActiveStatus
    toolTipMainText: net.wired ? net.wired.name : net.wifi ? net.wifi.name : !radios.wirelessEnabled ? "Wi-Fi is off" : "Not connected"
    toolTipSubText: [net.wifi ? "Signal " + net.wifi.signal + "%" : "", net.vpn ? "VPN: " + net.vpn : "", limited ? "No internet" : ""].filter(x => x).join("\n")
    onExpandedChanged: if (root.expanded && radios.wirelessEnabled) handler.requestScan()

    fullRepresentation: PlasmaExtras.Representation {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 20
        Layout.preferredHeight: Kirigami.Units.gridUnit * 24
        Layout.minimumWidth: Kirigami.Units.gridUnit * 16
        Layout.minimumHeight: Kirigami.Units.gridUnit * 12
        collapseMarginsHint: true

        header: PlasmaExtras.PlasmoidHeading {
            RowLayout {
                anchors.fill: parent
                PC.Switch {
                    visible: radios.wirelessHwEnabled
                    text: "Wi-Fi"
                    checked: radios.wirelessEnabled
                    onToggled: handler.enableWireless(checked)
                }
                PC.Label {
                    Layout.fillWidth: true; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight
                    visible: root.net.vpn !== ""; opacity: 0.7
                    text: "VPN · " + root.net.vpn
                }
                PC.ToolButton {
                    icon.name: "configure"
                    display: PC.AbstractButton.IconOnly; text: "Network settings"
                    PC.ToolTip.text: text; PC.ToolTip.visible: hovered; PC.ToolTip.delay: Kirigami.Units.toolTipDelay
                    onClicked: { root.expanded = false; sh.run("kcmshell6 kcm_networkmanagement") }
                }
            }
        }

        footer: Item {
            visible: root.hour.length > 1
            implicitHeight: visible ? graph.height + info.implicitHeight + Kirigami.Units.smallSpacing * 5 : 0
            readonly property real pitch: (width - Kirigami.Units.smallSpacing * 4) / root.cols
            // signal: dots lit up to the strength (red if it dropped); traffic: the accent row underneath, scaled to the hour's busiest minute
            Canvas {
                id: graph
                x: Kirigami.Units.smallSpacing * 2; y: Kirigami.Units.smallSpacing * 2
                width: parent.pitch * root.cols; height: parent.pitch * 11
                readonly property color ink: Kirigami.Theme.textColor
                readonly property color accent: Kirigami.Theme.highlightColor
                onWidthChanged: requestPaint()
                Connections { target: root; function onHourChanged() { graph.requestPaint() } }
                onPaint: {
                    var c = getContext("2d"); c.reset()
                    var p = parent.pitch, r = p * 0.36, h = root.hour, off = root.cols - h.length
                    var most = Math.max(1, Math.max.apply(null, h.map(x => x.down + x.up)))
                    for (var x = 0; x < root.cols; x++) {
                        var col = x >= off ? h[x - off] : null
                        var lit = col && col.sig >= 0 ? Math.max(1, Math.round(col.sig / 100 * 8)) : 0
                        for (var y = 0; y < 8; y++) {
                            c.globalAlpha = col && 8 - y <= lit ? 1 : col && col.drop ? 0.9 : 0.12
                            c.fillStyle = col && col.drop && !(8 - y <= lit) ? "#ff3d2e" : ink
                            c.beginPath(); c.arc(x * p + p / 2, y * p + p / 2, r, 0, 2 * Math.PI); c.fill()
                        }
                        var busy = col ? (col.down + col.up) / most : 0
                        for (var z = 0; z < 2; z++) {
                            c.globalAlpha = col && busy > 0.02 && (z === 1 || busy > 0.5) ? 0.35 + 0.65 * busy : 0.12
                            c.fillStyle = col && busy > 0.02 ? accent : ink
                            c.beginPath(); c.arc(x * p + p / 2, (9 + z) * p + p / 2, r, 0, 2 * Math.PI); c.fill()
                        }
                    }
                }
            }
            PC.Label {
                id: info
                anchors { left: graph.left; right: graph.right; top: graph.bottom; topMargin: Kirigami.Units.smallSpacing }
                font: Kirigami.Theme.smallFont; opacity: 0.65; elide: Text.ElideRight
                readonly property var now: root.hour.length ? root.hour[root.hour.length - 1] : null
                text: "Last hour" + (root.net.wifi ? " \u00b7 signal " + root.net.wifi.signal + "%" : "")
                      + (now ? " \u00b7 \u2193 " + root.rate(now.down) + " \u2191 " + root.rate(now.up) : "")
                      + (root.drops ? " \u00b7 " + (root.drops === 1 ? "dropped once" : "dropped in " + root.drops + " minutes") : "")
            }
        }

        PC.ScrollView {
            anchors.fill: parent
            PC.ScrollBar.horizontal.policy: PC.ScrollBar.AlwaysOff
            ListView {
                id: view
                model: radios.networkingEnabled ? shown : null
                clip: true
                spacing: 0
                topMargin: Kirigami.Units.smallSpacing * 2; bottomMargin: topMargin; leftMargin: topMargin; rightMargin: topMargin
                currentIndex: -1
                highlight: PlasmaExtras.Highlight {}
                highlightMoveDuration: 0
                delegate: NetRow { width: view.width - view.leftMargin - view.rightMargin }
                PlasmaExtras.PlaceholderMessage {
                    anchors.centerIn: parent; width: parent.width - Kirigami.Units.gridUnit * 4
                    visible: view.count === 0
                    iconName: radios.wirelessEnabled ? "network-wireless-acquiring" : "network-wireless-off"
                    text: !radios.wirelessEnabled ? "Wi-Fi is off" : "Looking for networks…"
                }
            }
        }
    }

    component NetRow: PlasmaExtras.ExpandableListItem {
        id: row
        required property var model
        required property int index
        readonly property bool on: model.ConnectionState === PlasmaNM.Enums.Activated
        readonly property bool busy: model.ConnectionState === PlasmaNM.Enums.Activating
        readonly property bool saved: model.Uuid !== ""
        // a new network that only needs a password; enterprise ones open KDE's editor instead
        readonly property bool wantsPassword: !saved && model.Type === root.tWifi && [PlasmaNM.Enums.StaticWep, PlasmaNM.Enums.WpaPsk, PlasmaNM.Enums.Wpa2Psk, PlasmaNM.Enums.SAE].indexOf(model.SecurityType) >= 0
        icon: model.ConnectionIcon
        title: model.ItemUniqueName
        subtitle: on ? "Connected" : busy ? "Connecting…" : saved ? (model.SecurityTypeString ? "Saved · " + model.SecurityTypeString : "Saved") : model.SecurityTypeString || ""
        isBusy: busy
        isDefault: on
        defaultActionButtonAction: QQC2.Action {
            text: row.on ? "Disconnect" : "Connect"
            icon.name: row.on ? "network-disconnect" : "network-connect"
            onTriggered: {
                if (row.on) handler.deactivateConnection(row.model.ConnectionPath, row.model.DevicePath)
                else if (row.saved) handler.activateConnection(row.model.ConnectionPath, row.model.DevicePath, row.model.SpecificPath)
                else if (row.wantsPassword) { row.expand(); }
                else handler.addAndActivateConnection(row.model.DevicePath, row.model.SpecificPath)
            }
        }
        customExpandedViewContent: row.wantsPassword ? passwordBox : null
        Component {
            id: passwordBox
            RowLayout {
                PC.TextField {
                    id: pass
                    Layout.fillWidth: true
                    echoMode: TextInput.Password
                    placeholderText: "Password"
                    Component.onCompleted: forceActiveFocus()
                    onAccepted: join.clicked()
                }
                PC.Button {
                    id: join
                    text: "Join"
                    enabled: pass.text.length >= 8 || (row.model.SecurityType === PlasmaNM.Enums.StaticWep && pass.text.length >= 5)
                    onClicked: { handler.addAndActivateConnection(row.model.DevicePath, row.model.SpecificPath, pass.text); row.collapse() }
                }
            }
        }
    }
}
