import QtQuick
import org.kde.plasma.components as PC

// Favorites and recent apps, with every app a click away
Item {
    id: first
    required property var menu
    function home() { page.contentY = 0 }
    Scroll {
        id: page
        anchors { fill: parent; bottomMargin: 44 }
        PC.Label { visible: !favs.count; width: page.inner; wrapMode: Text.Wrap; opacity: 0.6; leftPadding: 6; text: "Right-click any app to add it here." }
        Apps { id: favs; menu: first.menu; source: first.menu.favs; tile: true; columns: 5; limit: recent.visible ? 10 : 0; cell: Math.floor(page.inner / 5) }
        Item { width: 1; height: 2 }
        Title { menu: first.menu; text: "Recent"; visible: recent.visible }
        Apps { id: recent; visible: first.menu.cfg.showRecent && count > 0; menu: first.menu; source: first.menu.owner.recent; limit: 8; notes: true; cell: page.inner; columns: 1 }
    }
    AllApps { menu: first.menu; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
}
