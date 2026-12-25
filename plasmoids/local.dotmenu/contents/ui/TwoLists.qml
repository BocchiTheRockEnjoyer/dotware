import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC

// The favorites beside every app
Item {
    id: two
    required property var menu
    function home() { left.contentY = 0; right.contentY = 0 }
    Title { id: a; menu: two.menu; text: "Favorites" }
    Scroll {
        id: left
        anchors { left: parent.left; top: a.bottom; topMargin: 6; bottom: parent.bottom } width: parent.width / 2 - 8
        PC.Label { visible: !favs.count; width: left.inner; wrapMode: Text.Wrap; opacity: 0.6; leftPadding: 6; text: "Right-click any app to add it here." }
        Apps { id: favs; menu: two.menu; source: two.menu.favs; columns: 1; cell: left.inner }
    }
    Rectangle { anchors { top: parent.top; bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } width: 1; color: Kirigami.Theme.textColor; opacity: 0.15 }
    Title { x: right.x; menu: two.menu; text: "All apps" }
    Scroll {
        id: right
        anchors { right: parent.right; top: a.bottom; topMargin: 6; bottom: parent.bottom } width: parent.width / 2 - 8
        Apps { menu: two.menu; source: two.menu.all; columns: 1; cell: right.inner }
    }
}
