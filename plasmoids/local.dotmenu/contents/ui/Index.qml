import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC

// Every app from A to Z, with the letters down the side to jump to
Item {
    id: index
    required property var menu
    readonly property bool sub: menu.page === "all"          // opened from another layout, so there's a way back
    readonly property int at: { var y = page.contentY + 12, n = -1; spots.forEach((s, i) => { if (s.y <= y) n = i }); return page.atYEnd && page.contentY > 0 ? spots.length - 1 : Math.max(0, n) }
    property var spots: []              // [{ letter, y }]
    function home() { page.contentY = 0 }
    function find() {
        var l = []
        for (var i = 0; i < apps.items.count; i++) { var s = apps.items.itemAt(i); if (s && s.first && !l.some(x => x.letter === s.letter)) l.push({ letter: s.letter, y: s.y }) }
        spots = l
    }
    Scroll {
        id: page
        anchors { fill: parent; rightMargin: 24; bottomMargin: index.sub ? 44 : 0 }
        Apps { id: apps; menu: index.menu; source: index.menu.all; letters: true; columns: 1; cell: page.inner; onHeightChanged: Qt.callLater(index.find) }
    }
    Column {
        id: side
        anchors { right: parent.right; top: parent.top }
        readonly property real step: Math.min(20, page.height / Math.max(1, index.spots.length))
        Repeater {
            model: index.spots
            PC.Label {
                required property var modelData
                required property int index
                readonly property bool here: index === side.parent.at
                width: 20; height: side.step; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: modelData.letter; font.pixelSize: 11; color: here ? side.parent.menu.accent : Kirigami.Theme.textColor; opacity: here || over.containsMouse ? 1 : 0.55
                MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.contentY = Math.max(0, Math.min(parent.modelData.y, page.contentHeight - page.height)) }
            }
        }
    }
    AllApps { visible: index.sub; menu: index.menu; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
}
