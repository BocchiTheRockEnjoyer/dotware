import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC

// One app (or place, or search result): a row, or a tile with a big icon. `menu` is the Menu it's in, `source` its model.
Item {
    id: app
    required property var menu
    required property var source
    required property int row
    required property var entry             // the model's own row: display, decoration, favoriteId, ...
    property bool tile: false
    property bool big: false                // a roomier row
    property string note: ""                // small, at the right end of a row
    readonly property bool isApp: true      // how the arrow keys find these (Menu.qml)
    readonly property bool on: menu.at === app
    readonly property string label: String(entry.display || "")
    width: tile ? 104 : 200; height: tile ? 108 : big ? 46 : 36
    Accessible.role: Accessible.Button; Accessible.name: label; Accessible.onPressAction: app.run()
    function run() { if (source.trigger(row, "", null)) menu.done() }
    Rectangle {
        anchors { fill: parent; margins: 1 }
        radius: 7
        color: Qt.alpha(Kirigami.Theme.highlightColor, app.on ? 0.16 : 0)
        border.width: 1; border.color: app.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, mouse.containsMouse ? 0.22 : 0)
    }
    Item {
        id: pic
        readonly property int size: app.tile ? 48 : app.big ? 32 : 24
        width: size; height: size
        x: app.tile ? (app.width - size) / 2 : 9; y: app.tile ? 12 : (app.height - size) / 2
        scale: mouse.pressed ? 0.92 : 1
        // not rounded down to a standard size, which left the icons small in their tiles
        Kirigami.Icon { id: icon; anchors.fill: parent; source: app.entry.decoration; animated: false; roundToIconSize: false; visible: valid }
        // an app without an icon borrows the one of an app with the same name (browsers add such entries for themselves)
        Kirigami.Icon { id: twin; anchors.fill: parent; source: icon.valid ? "" : app.menu.iconOf(app.label); animated: false; roundToIconSize: false; visible: !icon.valid && valid }
        // or gets its first letter
        Rectangle {
            anchors.fill: parent; visible: !icon.valid && !twin.valid; radius: 6; color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
            Text { anchors.centerIn: parent; text: app.label.charAt(0); font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pixelSize: pic.size * 0.7; color: Kirigami.Theme.textColor }
        }
    }
    PC.Label {
        visible: app.tile
        anchors { left: parent.left; right: parent.right; top: pic.bottom; margins: 4; topMargin: 6 }
        text: app.label; textFormat: Text.PlainText; font.pixelSize: 12; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.9
    }
    PC.Label {
        visible: !app.tile
        anchors { left: pic.right; right: extra.left; leftMargin: 10; rightMargin: 8; verticalCenter: parent.verticalCenter }
        text: app.label; textFormat: Text.PlainText; font.pixelSize: 13; elide: Text.ElideRight; maximumLineCount: 1
    }
    PC.Label {
        id: extra
        visible: !app.tile
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        width: Math.min(implicitWidth, app.width * 0.4)
        text: app.note; textFormat: Text.PlainText; font.pixelSize: 11; elide: Text.ElideRight; maximumLineCount: 1; opacity: 0.55
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
        // only a real move picks this one, not the menu opening or scrolling under a still pointer
        property point was: Qt.point(-1, -1)
        onPositionChanged: m => { var p = mapToGlobal(m.x, m.y); if (was.x >= 0 && (p.x !== was.x || p.y !== was.y)) app.menu.at = app; was = p }
        onExited: was = Qt.point(-1, -1)
        onClicked: m => { if (m.button === Qt.LeftButton) app.run(); else { app.menu.at = app; app.menu.showOptions(app, m.x, m.y) } }
        PC.ToolTip.text: app.label; PC.ToolTip.visible: containsMouse && app.tile && app.label.length > 24; PC.ToolTip.delay: 600
    }
}
