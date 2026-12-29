import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.taskmanager as TaskManager
import org.kde.kirigami as Kirigami
import org.kde.plasma.workspace.dbus as DBus

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.status: info.numberOfDesktops > 1 ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus
    toolTipMainText: info.desktopNames[Math.max(0, info.desktopIds.indexOf(info.currentDesktop))] || ""

    TaskManager.VirtualDesktopInfo { id: info }

    // Plasma can list the desktops out of order after they've been rearranged, while swipes follow KWin's order.
    // So take the order from KWin itself, and fall back to Plasma's if that fails.
    property var kwinOrder: []
    readonly property var ordered: {
        const known = info.desktopIds, out = kwinOrder.filter(id => known.indexOf(id) >= 0);
        for (const id of known) if (out.indexOf(id) < 0) out.push(id);
        return out;
    }
    function reorder() {
        // (handing asyncCall the functions is newer than Plasma 6.3)
        const reply = DBus.SessionBus.asyncCall({ service: "org.kde.KWin", path: "/VirtualDesktopManager", iface: "org.freedesktop.DBus.Properties", member: "Get",
                                    arguments: [new DBus.string("org.kde.KWin.VirtualDesktopManager"), new DBus.string("desktops")] })
        reply.finished.connect(() => {
            try {
                root.kwinOrder = reply.value.slice().sort((a, b) => a[0].value - b[0].value).map(d => String(d[1].value));
            } catch (e) { root.kwinOrder = [] }
            reply.destroy()
        })
    }
    // (Plasma's own requestActivate can't be called from a widget)
    function go(id) {
        DBus.SessionBus.asyncCall({ service: "org.kde.KWin", path: "/KWin", iface: "org.kde.KWin", member: "setCurrentDesktop", arguments: [new DBus.int32(ordered.indexOf(id) + 1)] })
    }
    Connections {
        target: info
        function onDesktopIdsChanged() { root.reorder() }
        function onDesktopNamesChanged() { root.reorder() }
        function onNumberOfDesktopsChanged() { root.reorder() }
        function onDesktopLayoutRowsChanged() { root.reorder() }
        function onCurrentDesktopChanged() { root.reorder() }
    }
    Component.onCompleted: reorder()

    fullRepresentation: Item {
        Layout.minimumWidth: row.implicitWidth + 4
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        Layout.fillHeight: true
        Row {
            id: row
            x: Plasmoid.formFactor === PlasmaCore.Types.Planar ? (parent.width - width) / 2 : parent.width - width      // on the desktop: in the middle
            height: parent.height
            Repeater {
                model: root.ordered
                MouseArea {
                    required property var modelData
                    readonly property bool current: modelData === info.currentDesktop
                    width: dot.width + 8; height: row.height
                    hoverEnabled: true
                    onClicked: root.go(modelData)
                    Rectangle {
                        id: dot
                        anchors.centerIn: parent
                        width: parent.current ? 18 : 7; height: 7; radius: 3.5
                        antialiasing: true
                        color: parent.current ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                        opacity: parent.current || parent.containsMouse ? 1 : 0.4
                        Behavior on width { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                    }
                }
            }
        }
    }
}
