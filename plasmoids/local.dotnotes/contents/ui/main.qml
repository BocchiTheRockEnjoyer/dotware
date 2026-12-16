import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// A note on an LED board. Click and type; it's saved as you go. "Dense dots" doubles the board's dots each way.
PlasmoidItem {
    id: root
    Item { id: scheme; Kirigami.Theme.inherit: false; Kirigami.Theme.colorSet: Kirigami.Theme.Window
        readonly property color bg: Kirigami.Theme.backgroundColor
        readonly property bool dark: 0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b < 0.5 }
    readonly property bool dark: scheme.dark
    readonly property color ink: dark ? "#f6f6f6" : "#1c1c1c"
    readonly property color edge: dark ? "#4a4a4a" : "#b8b8b8"
    readonly property color gridInk: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.09)
    function boardColor(o) { return dark ? Qt.rgba(0.047, 0.047, 0.047, o) : Qt.rgba(0.95, 0.95, 0.95, Math.min(1, o + 0.12)) }
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    readonly property bool dense: Plasmoid.configuration.dense
    readonly property int cols: dense ? 128 : 64
    readonly property int rows: dense ? 62 : 31

    fullRepresentation: Item {
        id: full
        Layout.preferredWidth: 416
        Layout.preferredHeight: 208
        Layout.minimumWidth: 200
        Layout.minimumHeight: 100
        // While you resize, the board keeps the dot size it had and is stretched to fit, and it's laid out and redrawn once
        // you stop (redrawing every dot on every step of a resize made it lag)
        readonly property real live: Math.min(width / root.cols, height / root.rows)
        property real pitch: 0
        onLiveChanged: if (pitch <= 0) pitch = live; else settle.restart()
        Timer { id: settle; interval: 150; onTriggered: full.pitch = full.live }
        Rectangle {
            id: board
            scale: full.pitch > 0 ? full.live / full.pitch : 1
            anchors.centerIn: parent
            width: full.pitch * root.cols; height: full.pitch * root.rows
            radius: full.pitch * (root.dense ? 4.4 : 2.2)
            border.width: 1.5; border.color: area.activeFocus ? Kirigami.Theme.highlightColor : root.edge
            color: root.boardColor(Plasmoid.configuration.backOpacity / 100)
            Canvas {
                id: grid
                // drawn at the size it had when resizing stopped, and stretched to fit meanwhile (redrawing every dot on every
                // step of a resize made it lag)
                property size drawn: Qt.size(0, 0)
                width: drawn.width > 0 ? drawn.width : parent.width; height: drawn.height > 0 ? drawn.height : parent.height
                transformOrigin: Item.TopLeft; scale: drawn.width > 0 ? parent.width / drawn.width : 1
                Timer { id: gridSettle; interval: 150; onTriggered: grid.drawn = Qt.size(grid.parent.width, grid.parent.height) }
                Connections { target: grid.parent; function onWidthChanged() { gridSettle.restart() } function onHeightChanged() { gridSettle.restart() } }
                visible: Plasmoid.configuration.grid
                Connections { target: root; function onDarkChanged() { grid.requestPaint() } function onDenseChanged() { Qt.callLater(grid.requestPaint) } }
                onWidthChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d"), p = full.pitch / scale; c.reset(); c.fillStyle = root.gridInk
                    for (var y = 1; y < root.rows - 1; y++) for (var x = 1; x < root.cols - 1; x++) { c.beginPath(); c.arc((x + 0.5) * p, (y + 0.5) * p, p * 0.38, 0, 6.2832); c.fill() }
                }
            }
            QQC2.ScrollView {
                anchors { fill: parent; margins: full.pitch * (root.dense ? 4 : 2) }
                QQC2.TextArea {
                    id: area
                    text: Plasmoid.configuration.text
                    placeholderText: "CLICK TO WRITE A NOTE"
                    placeholderTextColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.35)
                    font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pointSize: Plasmoid.configuration.textSize
                    color: root.ink
                    selectionColor: Kirigami.Theme.highlightColor
                    selectedTextColor: root.dark ? "#141414" : "#ffffff"
                    wrapMode: TextEdit.Wrap
                    background: null
                    // saved a moment after you stop typing
                    onTextChanged: save.restart()
                    Timer { id: save; interval: 800; onTriggered: if (Plasmoid.configuration.text !== area.text) Plasmoid.configuration.text = area.text }
                }
            }
        }
    }
}
