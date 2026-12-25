import QtQuick
import org.kde.plasma.components as PC

// The favorites in one column, with every app a click away
Item {
    id: small
    required property var menu
    function home() { page.contentY = 0 }
    Scroll {
        id: page
        anchors { fill: parent; bottomMargin: 44 }
        PC.Label { visible: !favs.count; width: page.inner; wrapMode: Text.Wrap; opacity: 0.6; leftPadding: 6; text: "Right-click any app to add it here." }
        Apps { id: favs; menu: small.menu; source: small.menu.favs; columns: 1; cell: page.contentHeight > page.height ? page.inner : page.width }
    }
    AllApps { menu: small.menu; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
}
