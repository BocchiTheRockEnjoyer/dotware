import QtQuick
import org.kde.kirigami as Kirigami

// What a search found, the best first
Item {
    id: results
    required property var menu
    readonly property var found: menu.owner.runner.count > 0 ? menu.owner.runner.modelForRow(0) : null
    readonly property alias list: apps
    Scroll {
        id: page
        anchors.fill: parent
        Apps { id: apps; menu: results.menu; source: results.found; notes: results.width > 400; columns: 1; cell: page.inner }
    }
    Column {
        anchors.centerIn: parent; spacing: 14
        visible: apps.count === 0 && !results.menu.owner.runner.querying
        DotIcon { anchors.horizontalCenter: parent.horizontalCenter; pitch: 5; opacity: 0.3
            rows: ["..#####....", ".#.....#...", "#.......#..", "#.......#..", "#.......#..", "#.......#..", ".#.....#...", "..#####.#..", "........##.", ".........##", "..........#"] }
        Text { text: "NOTHING FOUND"; font.family: "FD Dots"; font.pointSize: 13; color: Kirigami.Theme.textColor; opacity: 0.5 }
    }
}
