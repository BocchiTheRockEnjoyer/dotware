import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC

// Favorites and recent apps, or one of the categories down the side (Tab goes through them)
Item {
    id: rail
    required property var menu
    property int group: 0
    readonly property var on: menu.groups[Math.min(group, menu.groups.length - 1)] || null
    readonly property real step: Math.max(32, Math.min(42, (height + 4) / Math.max(1, menu.groups.length)))     // they all fit, if they can
    function next(by) { var n = menu.groups.length; if (n) group = (group + by + n) % n }
    function home() { group = 0; page.contentY = 0; side.contentY = 0 }
    onGroupChanged: { menu.at = null; page.contentY = 0; var b = buttons.itemAt(group); if (b) side.show(b) }
    Scroll {
        id: side
        width: 46; height: parent.height; bar: false; gap: 4
        Repeater {
            id: buttons
            model: rail.menu.groups
            Rectangle {
                id: b
                required property var modelData
                required property int index
                readonly property bool here: index === rail.group
                width: 38; height: rail.step - 4; radius: 7
                color: Qt.alpha(here ? rail.menu.accent : Kirigami.Theme.textColor, here ? 0.16 : over.containsMouse ? 0.08 : 0)
                border.width: 1; border.color: here ? rail.menu.accent : "transparent"
                Accessible.role: Accessible.PageTab; Accessible.name: modelData.name; Accessible.onPressAction: rail.group = index
                Kirigami.Icon { anchors.centerIn: parent; width: 22; height: 22; source: b.modelData.icon; isMask: true; color: b.here ? rail.menu.accent : Kirigami.Theme.textColor }
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: rail.group = b.index
                    PC.ToolTip.text: b.modelData.name; PC.ToolTip.visible: containsMouse; PC.ToolTip.delay: 400 }
            }
        }
    }
    Rectangle { x: 50; width: 1; height: parent.height; color: Kirigami.Theme.textColor; opacity: 0.15 }
    Scroll {
        id: page
        anchors { left: parent.left; leftMargin: 62; right: parent.right; top: parent.top; bottom: parent.bottom }
        Title { menu: rail.menu; text: rail.on ? rail.on.name : "" }
        PC.Label { visible: rail.group === 0 && !!rail.on && rail.on.model.count === 0; width: page.inner; wrapMode: Text.Wrap; opacity: 0.6; leftPadding: 6; text: "Right-click any app to add it here." }
        Apps { menu: rail.menu; source: rail.on ? rail.on.model : null; tile: true; columns: 5; cell: Math.floor(page.inner / 5) }
        Item { width: 1; height: 4; visible: recent.visible }
        Title { menu: rail.menu; text: "Recent"; visible: recent.visible }
        Apps { id: recent; visible: rail.group === 0 && rail.menu.cfg.showRecent && count > 0; menu: rail.menu; source: rail.menu.owner.recent; limit: 8; big: true; columns: 2; cell: Math.floor(page.inner / 2) }
    }
}
