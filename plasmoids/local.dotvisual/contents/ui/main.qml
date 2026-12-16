import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.mpris as Mpris

// A big dotted visualiser on an LED board. It moves while music plays (decorative: it doesn't hear the audio).
// Click it for the next style. "Dense dots" doubles the dots each way. The dots are drawn on the graphics card; only 31 bar heights change.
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

    Mpris.Mpris2Model { id: mpris }
    readonly property bool playing: (mpris.currentPlayer?.playbackStatus ?? 0) === Mpris.PlaybackStatus.Playing
    readonly property var names: ["Bars", "Mirror", "Peaks", "Wave", "Sparkle"]
    readonly property int style: Math.max(0, Math.min(4, Plasmoid.configuration.visStyle))
    toolTipMainText: "Visualiser: " + names[style]
    toolTipSubText: "Click for the next style"

    property var levels: new Array(32).fill(0)
    property var peaks: new Array(32).fill(0)
    property var targets: new Array(32).fill(0)
    property real time: 0
    property int tick: 0
    function v4(a, i) { return Qt.vector4d(a[i], a[i + 1], a[i + 2], a[i + 3]) }
    Timer {
        interval: 90; repeat: true
        running: root.playing || root.levels.some(v => v > 0.01)
        onTriggered: {
            root.time += 0.09; root.tick++
            var lv = root.levels.slice(), pk = root.peaks.slice(), tg = root.targets
            for (var i = 0; i < 31; i++) {
                if (root.playing && (root.tick + i) % 3 === 0)        // new targets now and then, louder at the low end
                    tg[i] = Math.min(1, Math.random() * (0.55 + 0.45 * Math.exp(-i / 9)) + 0.08)
                if (!root.playing) tg[i] = 0
                lv[i] += (tg[i] - lv[i]) * (tg[i] > lv[i] ? 0.55 : 0.28)
                pk[i] = Math.max(lv[i], pk[i] - 0.025)
            }
            root.levels = lv; root.peaks = pk
        }
    }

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
            border.width: 1.5; border.color: root.edge
            color: root.boardColor(Plasmoid.configuration.backOpacity / 100)
            ShaderEffect {
                anchors.fill: parent
                property size grid: Qt.size(root.cols, root.rows)
                property size res: Qt.size(width, height)
                property real pitch: full.pitch
                property real style: root.style
                property real time: root.time
                property real unlit: Plasmoid.configuration.grid ? 1 : 0
                property color ink: root.ink
                property color accent: Kirigami.Theme.highlightColor
                property color gridInk: root.gridInk
                property vector4d lv0: root.v4(root.levels, 0);  property vector4d lv1: root.v4(root.levels, 4)
                property vector4d lv2: root.v4(root.levels, 8);  property vector4d lv3: root.v4(root.levels, 12)
                property vector4d lv4: root.v4(root.levels, 16); property vector4d lv5: root.v4(root.levels, 20)
                property vector4d lv6: root.v4(root.levels, 24); property vector4d lv7: root.v4(root.levels, 28)
                property vector4d pk0: root.v4(root.peaks, 0);   property vector4d pk1: root.v4(root.peaks, 4)
                property vector4d pk2: root.v4(root.peaks, 8);   property vector4d pk3: root.v4(root.peaks, 12)
                property vector4d pk4: root.v4(root.peaks, 16);  property vector4d pk5: root.v4(root.peaks, 20)
                property vector4d pk6: root.v4(root.peaks, 24);  property vector4d pk7: root.v4(root.peaks, 28)
                fragmentShader: Qt.resolvedUrl("../shaders/vis.frag.qsb")
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Plasmoid.configuration.visStyle = (root.style + 1) % root.names.length }
        }
    }
}
