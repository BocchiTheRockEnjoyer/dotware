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
// On Wi-Fi, the pop-up ends with the band: Auto, 2.4, 5 or 6 GHz (the ones this network is on), to pin it to one.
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
    PlasmaNM.AvailableDevices { id: devices }      // (wirelessHwEnabled is true without any Wi-Fi hardware too)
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

    // ---- the Wi-Fi band: NetworkManager's "band" setting on the connection in use (a, bg, 6GHz; empty = any) ----
    property var band: ({ uuid: "", pinned: "", now: "", have: [] })     // pinned/now/have: "2.4", "5", "6"
    property string bandBusy: ""                                            // the band being switched to
    function bandOf(mhz) { return mhz < 3000 ? "2.4" : mhz < 5925 ? "5" : "6" }
    P5Support.DataSource {
        id: bandProbe
        engine: "executable"
        interval: root.expanded ? 5000 : 0
        readonly property string cmd: "export LC_ALL=C; c=$(nmcli -t -f UUID,TYPE con show --active 2>/dev/null | grep -m1 ':802-11-wireless$' | cut -d: -f1); [ -n \"$c\" ] || exit 0; "
            + "echo \"U|$c\"; echo \"B|$(nmcli -g 802-11-wireless.band con show \"$c\")\"; echo \"S|$(nmcli -g 802-11-wireless.ssid con show \"$c\")\"; "
            + "nmcli -t -f ACTIVE,FREQ,SSID dev wifi list --rescan no 2>/dev/null | sed 's/^/W|/'"
        connectedSources: root.expanded && root.net.wifi && Plasmoid.configuration.showBand ? [cmd] : []
        onNewData: (src, d) => {
            var b = { uuid: "", pinned: "", now: "", have: [] }, ssid = "", seen = []
            String(d.stdout || "").split("\n").forEach(l => {
                var k = l.slice(0, 2), v = l.slice(2)
                if (k === "U|") b.uuid = v
                else if (k === "B|") b.pinned = v === "a" ? "5" : v === "bg" ? "2.4" : v === "6GHz" ? "6" : ""
                else if (k === "S|") ssid = v.replace(/\\:/g, ":")
                else if (k === "W|") { var m = /^(yes|no):(\d+) MHz:(.*)$/.exec(v); if (m) seen.push([m[1] === "yes", Number(m[2]), m[3].replace(/\\:/g, ":")]) }
            })
            seen.forEach(x => {
                if (x[2] !== ssid) return
                var bb = root.bandOf(x[1]); if (b.have.indexOf(bb) < 0) b.have.push(bb)
                if (x[0]) b.now = bb
            })
            b.have.sort((x, y) => Number(x) - Number(y))
            root.band = b
            if (root.bandBusy && b.now === root.bandBusy) root.bandBusy = ""
        }
    }
    // pin the band (or "" for any) and reconnect; if that band won't connect, it goes back to any band
    function setBand(want) {
        if (!band.uuid) return
        var v = want === "5" ? "a" : want === "2.4" ? "bg" : want === "6" ? "6GHz" : "", u = band.uuid.replace(/[^A-Za-z0-9-]/g, "")
        bandBusy = want || "any"; bandClear.restart()
        var b = band; b.pinned = want; band = b
        sh.run("nmcli connection modify " + u + " 802-11-wireless.band '" + v + "' && { nmcli -w 25 connection up " + u + " || { nmcli connection modify " + u + " 802-11-wireless.band ''; nmcli connection up " + u + "; }; } >/dev/null 2>&1; true")
    }
    Timer { id: bandClear; interval: 30000; onTriggered: root.bandBusy = "" }

    Plasmoid.icon: iconName
    Plasmoid.status: PlasmaCore.Types.ActiveStatus
    toolTipTextFormat: Text.PlainText          // a network can be called anything
    toolTipMainText: net.wired ? net.wired.name : net.wifi ? net.wifi.name : devices.wirelessDeviceAvailable && !radios.wirelessEnabled ? "Wi-Fi is off" : "Not connected"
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
                    visible: devices.wirelessDeviceAvailable && radios.wirelessHwEnabled
                    text: "Wi-Fi"
                    checked: radios.wirelessEnabled
                    onToggled: handler.enableWireless(checked)
                }
                PC.Label {
                    Layout.fillWidth: true; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight
                    opacity: 0.7                        // always there (empty without a VPN), so the settings button stays at the right edge
                    text: root.net.vpn !== "" && Plasmoid.configuration.showVpn ? "VPN · " + root.net.vpn : ""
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
            visible: Plasmoid.configuration.showBand && !!root.net.wifi && root.band.have.length > 1
            implicitHeight: visible ? bandRow.implicitHeight + Kirigami.Units.smallSpacing * 3 : 0
            Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 1; color: Kirigami.Theme.textColor; opacity: 0.12 }
            RowLayout {
                id: bandRow
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: Kirigami.Units.smallSpacing * 2; rightMargin: Kirigami.Units.smallSpacing * 2 }
                spacing: Kirigami.Units.smallSpacing
                PC.Label {
                    text: root.bandBusy ? "Switching\u2026" : root.band.now ? "Band \u00b7 on " + root.band.now + " GHz" : "Band"
                    opacity: 0.7; Layout.fillWidth: true; elide: Text.ElideRight
                }
                Repeater {
                    model: [""].concat(root.band.have)
                    PC.ToolButton {
                        required property string modelData
                        text: modelData === "" ? "Auto" : modelData + " GHz"
                        checkable: true
                        checked: root.band.pinned === modelData
                        enabled: !root.bandBusy
                        onClicked: { checked = Qt.binding(() => root.band.pinned === modelData); if (root.band.pinned !== modelData) root.setBand(modelData) }
                        PC.ToolTip.text: modelData === "" ? "Let the network pick" : modelData === "2.4" ? "Slower, reaches further" : modelData === "5" ? "Faster, shorter reach" : "Fastest, shortest reach"
                        PC.ToolTip.visible: hovered; PC.ToolTip.delay: Kirigami.Units.toolTipDelay
                    }
                }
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
                    iconName: !devices.wirelessDeviceAvailable ? "network-wired-disconnected" : radios.wirelessEnabled ? "network-wireless-acquiring" : "network-wireless-off"
                    text: !devices.wirelessDeviceAvailable ? "Not connected" : !radios.wirelessEnabled ? "Wi-Fi is off" : "Looking for networks…"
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
                    onAccepted: if (join.enabled) join.clicked()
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
