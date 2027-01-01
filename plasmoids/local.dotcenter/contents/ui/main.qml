import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    readonly property color ink: Kirigami.Theme.textColor
    // The mode apps are in. (Not by the theme's colours: in light mode the bar and pop-ups stay dark.)
    readonly property bool dark: Application.styleHints.colorScheme !== Qt.ColorScheme.Light
    property string wanted: ""           // "dark" or "light" from a press until the switch is done
    property string going: ""            // the one being switched to now
    readonly property bool showDark: wanted ? wanted === "dark" : dark
    readonly property var notifs: notifLoader.item
    readonly property int count: notifs ? notifs.count : 0
    readonly property bool dnd: !!notifs && notifs.dnd
    property int seen: 0
    readonly property int fresh: Math.max(0, count - seen)
    readonly property var bell: [".....#.....", "....###....", "...#...#...", "..#.....#..", "..#.....#..", "..#.....#..", "..#.....#..", ".#.......#.", "###########", "...........", "....###...."]
    readonly property var bellOff: ["#....#.....", ".#..###....", "..#....#...", "..##....#..", "..#.#...#..", "..#..#..#..", "..#...#.#..", ".#.....#.#.", "########.##", ".........#.", "....###...#"]

    onCountChanged: if (expanded || count < seen) seen = count
    onExpandedChanged: seen = count
    toolTipMainText: "Notifications"
    toolTipSubText: dnd ? "Do not disturb is on" : count === 0 ? "All clear" : count + (count === 1 ? " notification" : " notifications")

    Loader { id: notifLoader; source: "Notifs.qml" }
    PlugWatch {}
    P5Support.DataSource { id: sh; engine: "executable"; onNewData: (s, d) => disconnectSource(s); function run(c) { connectSource(c) } }
    // Pressed again while it's still switching: the last one asked for follows once this one is done
    function toggleMode() { wanted = showDark ? "light" : "dark"; if (!going) switchMode() }
    function switchMode() {
        going = wanted
        var l = going === "light"
        mode.connectSource("plasma-apply-lookandfeel -a \"$(kreadconfig6 --file kdeglobals --group KDE --key " + (l ? "DefaultLightLookAndFeel" : "DefaultDarkLookAndFeel") + " --default " + (l ? "org.kde.breeze.desktop" : "org.kde.breezedark.desktop") + ")\""
            + "; busctl --user emit /KIconLoader org.kde.KIconLoader iconChanged i 0; busctl --user emit /KGlobalSettings org.kde.KGlobalSettings notifyChange ii 0 0")      // open windows stay one switch behind without this
    }
    P5Support.DataSource { id: mode; engine: "executable"
        onNewData: s => { disconnectSource(s); if (root.wanted !== root.going) return root.switchMode(); root.going = ""; settle.restart() } }
    Timer { id: settle; interval: 1000; onTriggered: if (!root.going) root.wanted = "" }      // the colours can come in a moment after

    compactRepresentation: MouseArea {
        Layout.minimumWidth: icon.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: m => { if (m.button === Qt.MiddleButton && root.notifs) root.notifs.setDnd(!root.dnd); else root.expanded = !root.expanded }
        // where the bell sits in its bar, and the bar's size, for the window glow's notification bees
        function tellBell() { var m = icon.mapToItem(null, icon.width / 2, icon.height / 2); var b = Window.window; var v = [m.x, m.y].concat(b ? [b.width, b.height] : []).map(Math.round).join(","); if (Plasmoid.configuration.bellAt !== v) Plasmoid.configuration.bellAt = v }
        Timer { id: bellTell; interval: 30000; repeat: true; running: true; triggeredOnStart: true; onTriggered: parent.tellBell() }     // (the bar can shift it)
        DotIcon { id: icon; anchors.centerIn: parent; rows: root.dnd ? root.bellOff : root.bell; color: root.ink; opacity: root.dnd ? 0.6 : 1 }
        Rectangle { visible: root.fresh > 0 && !root.dnd; width: 7; height: 7; radius: 3.5; color: Kirigami.Theme.highlightColor; anchors { right: icon.right; top: icon.top; rightMargin: -1; topMargin: -1 } }
    }

    fullRepresentation: Item {
        LayoutMirroring.enabled: false; LayoutMirroring.childrenInherit: true      // the same way round in every language: only some of it would flip
        id: view
        Layout.preferredWidth: 372; Layout.minimumWidth: 372; Layout.maximumWidth: 372
        Layout.preferredHeight: col.implicitHeight + 28; Layout.minimumHeight: Layout.preferredHeight; Layout.maximumHeight: Layout.preferredHeight
        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 12
            RowLayout {
                visible: Plasmoid.configuration.tileWifi || Plasmoid.configuration.tileBluetooth || Plasmoid.configuration.tileQuiet || Plasmoid.configuration.tileNight || Plasmoid.configuration.tileDark
                spacing: 8
                Loader { id: wifi; source: "Wifi.qml"; visible: false }
                Loader { id: bt; source: "Bluetooth.qml"; visible: false }
                Loader { id: night; source: "NightLight.qml"; visible: false; onStatusChanged: if (status === Loader.Error && String(source).endsWith("NightLight.qml")) source = "NightLightAsk.qml"; onLoaded: item.setup.connect(() => { root.expanded = false; sh.run("kcmshell6 kcm_nightlight") }) }
                Tile { visible: Plasmoid.configuration.tileWifi && !!wifi.item && wifi.item.available; Layout.fillWidth: true; Layout.preferredWidth: 1; ink: root.ink; label: "Wi-Fi"; active: !!wifi.item && wifi.item.active; onClicked: wifi.item.toggle()
                    glyph: ["...........", "...#####...", ".##.....##.", "#.........#", "...#####...", "..#.....#..", "...........", "....###....", "...........", ".....#.....", "..........."] }
                Tile { visible: Plasmoid.configuration.tileBluetooth && !!bt.item && bt.item.available; Layout.fillWidth: true; Layout.preferredWidth: 1; ink: root.ink; label: "Bluetooth"; active: !!bt.item && bt.item.active; onClicked: bt.item.toggle()
                    glyph: [".....#.....", ".....##....", "..#..#.#...", "...#.#..#..", "....##.#...", ".....##....", "....##.#...", "...#.#..#..", "..#..#.#...", ".....##....", ".....#....."] }
                Tile { visible: Plasmoid.configuration.tileQuiet && !!root.notifs; Layout.fillWidth: true; Layout.preferredWidth: 1; ink: root.ink; label: "Quiet"; active: root.dnd; onClicked: root.notifs.setDnd(!root.dnd); glyph: root.bellOff }
                Tile { visible: Plasmoid.configuration.tileNight && !!night.item && night.item.available; Layout.fillWidth: true; Layout.preferredWidth: 1; ink: root.ink; label: "Night"; active: !!night.item && night.item.active; onClicked: night.item.toggle()
                    glyph: ["....###....", "..##.......", ".##........", ".##........", "##.........", "##.........", "##........#", ".##......#.", ".###...##..", "..#######..", "....###...."] }
                Tile { visible: Plasmoid.configuration.tileDark; Layout.fillWidth: true; Layout.preferredWidth: 1; ink: root.ink; label: root.showDark ? "Dark" : "Light"; active: false; onClicked: root.toggleMode()
                    glyph: ["...#####...", ".##..####..", ".#...#####.", "#....######", "#....######", "#....######", "#....######", "#....######", ".#...#####.", ".##..####..", "...#####..."] }
            }
            ColumnLayout {
                spacing: 6; Layout.fillWidth: true
                Loader { Layout.fillWidth: true; source: "Volume.qml"; visible: status === Loader.Ready && item.available; onLoaded: { item.width = Qt.binding(() => width); item.ink = Qt.binding(() => root.ink) } }
                Loader { Layout.fillWidth: true; source: "Brightness.qml"; visible: status === Loader.Ready && item.available; onLoaded: { item.width = Qt.binding(() => width); item.ink = Qt.binding(() => root.ink) } }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.ink; opacity: 0.14 }
            RowLayout {
                PC.Label { text: "Notifications"; opacity: 0.7; Layout.fillWidth: true }
                Text { visible: root.count > 0; text: root.count; font.family: "FD Dots"; font.pointSize: 13; color: root.ink }
                PC.ToolButton { visible: root.count > 0; text: "Clear all"; onClicked: root.notifs.clearAll() }
            }
            ListView {
                id: list
                visible: root.count > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(360, contentHeight)
                clip: true; spacing: 8
                boundsBehavior: Flickable.StopAtBounds
                model: root.notifs ? root.notifs.model : null
                delegate: NotifItem {
                    width: ListView.view.width - (list.contentHeight > list.height ? 14 : 0)
                    ink: root.ink; now: root.notifs ? root.notifs.now : new Date()
                    onClosed: root.notifs.close(index)
                    onOpened: { root.notifs.open(index); root.expanded = false }
                    onActed: name => root.notifs.act(index, name)
                }
                PC.ScrollBar.vertical: PC.ScrollBar { policy: list.contentHeight > list.height ? PC.ScrollBar.AsNeeded : PC.ScrollBar.AlwaysOff }
            }
            ColumnLayout {
                visible: root.count === 0
                Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 10; Layout.bottomMargin: 16; spacing: 12
                DotIcon { rows: root.dnd ? root.bellOff : root.bell; pitch: 4; color: root.ink; opacity: 0.25; Layout.alignment: Qt.AlignHCenter }
                Text { text: !root.notifs || !root.notifs.valid ? "UNAVAILABLE" : root.dnd ? "QUIET" : "ALL CLEAR"; font.family: "FD Dots"; font.pointSize: 14; color: root.ink; opacity: 0.5; Layout.alignment: Qt.AlignHCenter }
            }
        }
    }
}
