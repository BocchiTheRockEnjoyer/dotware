import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC

// The row that opens the A to Z, or goes back from it
Item {
    id: all
    required property var menu
    readonly property bool isApp: true          // the arrow keys stop here too
    readonly property bool on: menu.at === all
    readonly property bool back: menu.page === "all"
    function run() { menu.page = back ? "" : "all" }
    height: 40
    Accessible.role: Accessible.Button; Accessible.name: back ? "Back" : "All apps"; Accessible.onPressAction: run()
    Rectangle { width: parent.width; height: 1; color: Kirigami.Theme.textColor; opacity: 0.15 }
    Rectangle { anchors { fill: parent; topMargin: 4 } radius: 7; color: Qt.alpha(Kirigami.Theme.highlightColor, all.on ? 0.16 : 0); border.width: 1; border.color: all.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, over.containsMouse ? 0.22 : 0) }
    Kirigami.Icon { id: ic; x: 10; anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 2 } width: 22; height: 22; source: all.back ? "go-previous-symbolic" : "applications-all-symbolic"; isMask: true; color: Kirigami.Theme.textColor }
    PC.Label { anchors { left: ic.right; leftMargin: 12; verticalCenter: ic.verticalCenter } text: all.back ? "Back" : "All apps"; font.pixelSize: 13 }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: all.run() }
}
