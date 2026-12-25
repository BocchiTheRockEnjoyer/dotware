import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC
import org.kde.plasma.extras as PlasmaExtras

// The pop-up: search on top, one of the layouts (or what the search found), and who's logged in with the power buttons below.
// Typing always searches; the arrow keys move between the apps on show, whichever layout they're in.
Item {
    id: menu
    required property var owner
    readonly property var cfg: owner.cfg
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property string layout: ["search", "index", "lists", "small"].indexOf(cfg.layout) >= 0 ? cfg.layout : "rail"
    readonly property var size: ({ rail: [600, favs && favs.count > 5 ? 604 : 560], search: [560, 610], index: [440, 600], lists: [620, 560], small: [330, Math.max(420, Math.min(600, 166 + 36 * (favs ? favs.count : 0)))] })[layout]
    readonly property var favs: owner.apps.favoritesModel
    property var all: null                  // every app
    property var groups: []                 // [{ name, icon, model }]: favorites, all apps, the categories, places
    property string page: ""                // "all": the A to Z, opened from Search first or Small
    property Item at: null                  // the app the arrow keys or the pointer are on
    readonly property bool searching: field.text.trim() !== ""
    Layout.minimumWidth: size[0]; Layout.preferredWidth: size[0]; Layout.maximumWidth: size[0]
    Layout.minimumHeight: size[1]; Layout.preferredHeight: size[1]; Layout.maximumHeight: size[1]

    function build() {
        var m = owner.apps, g = [{ name: "Favorites", icon: "bookmarks-symbolic", model: favs }]
        all = m.count > 0 ? m.modelForRow(0) : null
        for (var i = 0; i < m.count; i++) {
            var sub = m.modelForRow(i)
            if (sub && sub.count > 0) g.push({ name: i ? m.labelForRow(i) : "All apps", icon: i ? m.data(m.index(i, 0), Qt.DecorationRole) : "applications-all-symbolic", model: sub })
        }
        g.push({ name: "Places", icon: "compass-symbolic", model: owner.places })
        groups = g
    }
    // the icon of an app with this name that has one
    function iconOf(name) {
        for (var i = 0; all && i < all.count; i++) { var x = all.index(i, 0); if (all.data(x, Qt.DisplayRole) === name) { var d = all.data(x, Qt.DecorationRole); if (d && String(d) !== "") return d } }
        return ""
    }
    function done() { owner.expanded = false }
    function open() {
        field.clear(); page = ""; at = null
        if (stage.item && stage.item.home) stage.item.home()
        field.forceActiveFocus(Qt.OtherFocusReason)
    }
    Component.onCompleted: { build(); open() }
    Connections { target: menu.owner; function onRefreshed() { Qt.callLater(menu.build) } function onExpandedChanged() { if (menu.owner.expanded) menu.open() } }
    onSearchingChanged: at = null
    onPageChanged: at = null

    // ---- the arrow keys ----
    function gather(item, list) {
        for (var i = 0; i < item.children.length; i++) { var c = item.children[i]; if (!c.visible) continue; if (c.isApp === true) list.push(c); else gather(c, list) }
        return list
    }
    // the nearest app that way: the next row (or column) first, then the one most in line
    function move(dx, dy) {
        var list = gather(stage, []), best = null, least = Infinity
        if (!at) best = list[0] || null
        else {
            var p = at.mapToItem(stage, at.width / 2, at.height / 2)
            list.forEach(a => {
                var q = a.mapToItem(stage, a.width / 2, a.height / 2), ahead = dx ? (q.x - p.x) * dx : (q.y - p.y) * dy, aside = Math.abs(dx ? q.y - p.y : q.x - p.x)
                if (a === at || ahead < 4 || (dx && aside > (at.height + a.height) / 2)) return
                var cost = ahead + aside * 0.5; if (cost < least) { least = cost; best = a }
            })
        }
        if (!best) return false
        at = best
        for (var f = best.parent; f && f !== stage; f = f.parent) if (f.show) { f.show(best); break }
        return true
    }
    function enter() {
        if (at) at.run()
        else if (searching && stage.item && stage.item.list && stage.item.list.count > 0) { var first = gather(stage, [])[0]; if (first) first.run() }
    }

    // ---- an app's right-click menu: favorites, then what Plasma offers for it (its own actions, pin it, edit it, ...) ----
    Component { id: entry; PlasmaExtras.MenuItem {} }
    PlasmaExtras.Menu { id: options; property var made: [] }
    function options_add(text, icon, run) {
        var i = entry.createObject(options, { text: text }); if (icon) i.icon = icon
        if (run) i.clicked.connect(run); else i.section = true
        options.addMenuItem(i); options.made.push(i)
    }
    function options_for(app) {
        options.clearMenuItems(); options.made = []         // (this deletes the old ones too)
        var id = String(app.entry.favoriteId || ""), f = favs, src = app.source, row = app.row
        if (id && f) {
            var mine = f.isFavorite(id)
            options_add(mine ? "Remove from Favorites" : "Add to Favorites", mine ? "bookmark-remove-symbolic" : "bookmark-new-symbolic", () => mine ? f.removeFavorite(id) : f.addFavorite(id))
            if (src === f && row > 0) options_add("Move Earlier", "go-previous-symbolic", () => f.moveRow(row, row - 1))
            if (src === f && row < f.count - 1) options_add("Move Later", "go-next-symbolic", () => f.moveRow(row, row + 1))
        }
        ;(app.entry.actionList || []).forEach(a => {
            if (a.type === "separator" || !a.text || a.subActions) return
            if (a.type === "title") options_add(a.text, "", null)
            else options_add(a.text, a.icon || "", () => { if (src.trigger(row, a.actionId, a.actionArgument === undefined ? null : a.actionArgument)) done() })
        })
        return options.made.length
    }
    function showOptions(app, x, y) { if (options_for(app)) { options.visualParent = app; options.open(x, y) } }

    Item {
        id: box
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        height: menu.layout === "search" ? 46 : 38
        Rectangle { anchors.fill: parent; radius: 7; color: Qt.alpha(Kirigami.Theme.textColor, 0.05); border.width: 1; border.color: menu.searching ? menu.accent : Qt.alpha(Kirigami.Theme.textColor, 0.3) }
        DotIcon { id: lens; x: 12; anchors.verticalCenter: parent.verticalCenter; pitch: 1.7; rows: ["..#####....", ".#.....#...", "#.......#..", "#.......#..", "#.......#..", "#.......#..", ".#.....#...", "..#####.#..", "........##.", ".........##", "..........#"] }
        PC.Label { anchors { left: field.left; verticalCenter: parent.verticalCenter } visible: field.text === ""; text: menu.layout === "search" ? "Type to search apps, files and settings" : "Search"; opacity: 0.55; font.pixelSize: 13 }
        TextInput {
            id: field
            anchors { left: lens.right; leftMargin: 12; right: clear.left; rightMargin: 6; top: parent.top; bottom: parent.bottom }
            verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 120; focus: true
            font.family: Kirigami.Theme.defaultFont.family; font.pixelSize: 14
            color: Kirigami.Theme.textColor; selectionColor: menu.accent; selectedTextColor: "#141414"
            Accessible.role: Accessible.EditableText; Accessible.name: "Search"
            onTextChanged: menu.owner.runner.query = text.trim()
            Keys.onPressed: e => {
                e.accepted = true
                if (e.key === Qt.Key_Down) menu.move(0, 1)
                else if (e.key === Qt.Key_Up) { if (!menu.move(0, -1)) menu.at = null }
                else if (e.key === Qt.Key_Left && (menu.at || !text)) menu.move(-1, 0)
                else if (e.key === Qt.Key_Right && (menu.at || !text)) menu.move(1, 0)
                else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) { var by = e.key === Qt.Key_Tab ? 1 : -1; if (stage.item && stage.item.next) stage.item.next(by); else menu.move(0, by) }
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) menu.enter()
                else if (e.key === Qt.Key_Menu && menu.at && menu.at.entry) menu.showOptions(menu.at, 20, 20)
                else if (e.key === Qt.Key_Escape) { if (text) field.clear(); else if (menu.page) menu.page = ""; else menu.done() }
                else e.accepted = false
            }
        }
        MouseArea { id: clear; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } width: 28; height: 28; visible: field.text !== ""; cursorShape: Qt.PointingHandCursor; onClicked: field.clear()
            Kirigami.Icon { anchors.centerIn: parent; width: 16; height: 16; source: "edit-clear-symbolic" } }
    }
    Loader {
        id: stage
        anchors { left: box.left; right: box.right; top: box.bottom; topMargin: 14; bottom: foot.top; bottomMargin: 10 }
        function pick() { setSource(menu.searching ? "Results.qml" : menu.page === "all" ? "Index.qml" : ({ rail: "Rail.qml", search: "SearchFirst.qml", index: "Index.qml", lists: "TwoLists.qml", small: "Small.qml" })[menu.layout], { menu: menu }) }
        readonly property string want: (menu.searching ? "s" : menu.page || menu.layout)
        onWantChanged: pick()
        Component.onCompleted: pick()
    }
    Foot { id: foot; menu: menu; anchors { left: box.left; right: box.right; bottom: parent.bottom; bottomMargin: 10 } }
}
