import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// The playing song's lyrics as a board you place yourself (the lyrics themselves are Lyrics.qml, shared with the
// Dotware wallpaper, which shows them on its own when no board like this is on the desktop).
PlasmoidItem {
    id: root
    Item { id: scheme; Kirigami.Theme.inherit: false; Kirigami.Theme.colorSet: Kirigami.Theme.Window
        readonly property color bg: Kirigami.Theme.backgroundColor
        readonly property bool dark: 0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b < 0.5 }
    readonly property bool dark: scheme.dark
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation


    // With the Dotware wallpaper's "Black hole → Disc" pattern, the lyrics can show only once you've dived into
    // the disc: they fade in as it comes up and out as you rise back to the black hole. The wallpaper sits beside the
    // widgets on the desktop, so it's found by walking up from here and looking for its "fdDisc" (-1: another pattern).
    property Item wallItem: null
    function findWallpaper() {
        for (var p = root.parent; p; p = p.parent)
            for (var i = 0; i < p.children.length; i++) if (p.children[i] && p.children[i].fdDisc !== undefined) return p.children[i]
        return null
    }
    // (when the wallpaper changes, the old one's item goes away and wallItem turns null, so this looks again)
    Timer { interval: 3000; repeat: true; triggeredOnStart: true; running: !root.wallItem; onTriggered: root.wallItem = root.findWallpaper() }
    readonly property real disc: Plasmoid.configuration.withDisc && root.wallItem ? root.wallItem.fdDisc : -1
    // While this board is on the desktop, Dotware's wallpaper leaves its own lyrics out, so they don't show twice
    property Item toldWall: null
    onWallItemChanged: tellWall()
    function tellWall() {
        if (toldWall === wallItem) return
        if (toldWall && toldWall.fdLyricsBoards !== undefined) toldWall.fdLyricsBoards--
        toldWall = wallItem
        if (toldWall && toldWall.fdLyricsBoards !== undefined) toldWall.fdLyricsBoards++
    }
    Component.onDestruction: { if (toldWall && toldWall.fdLyricsBoards !== undefined) toldWall.fdLyricsBoards-- }

    fullRepresentation: Item {
        id: full
        Layout.preferredWidth: 760
        Layout.preferredHeight: 380
        Layout.minimumWidth: 300
        Layout.minimumHeight: 160
        readonly property bool editing: Plasmoid.containment?.corona?.editMode ?? false
        readonly property bool hideNow: core.idle && Plasmoid.configuration.hideIdle
        readonly property bool following: root.disc >= 0 && !editing
        property real gone: hideNow ? 1 : 0
        Behavior on gone { NumberAnimation { duration: 2000; easing.type: Easing.Linear } }
        // Following the disc, the board's dots rise out of the horizon as you dive in, and drop back into it as you rise
        // out of it, or right away when the music stops (gather.frag)
        readonly property real sink: following ? Math.max(1 - root.disc * root.disc * (3 - 2 * root.disc), gone) : 0
        readonly property bool gathering: sink > 0.001 && !!root.wallItem
        // which way the dots are going: in (1) or out (-1), eased so a change of mind halfway doesn't make them jump
        property real spin: 1
        property real lastSink: 0
        Behavior on spin { NumberAnimation { duration: 500; easing.type: Easing.InOutSine } }
        onSinkChanged: { if (sink > lastSink + 1e-4) spin = -1; else if (sink < lastSink - 1e-4) spin = 1; lastSink = sink }
        opacity: editing ? 1 : following ? (sink < 0.999 ? 1 : 0) : hideNow ? 0 : 1
        Behavior on opacity { enabled: !full.following; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        visible: opacity > 0.001
        readonly property real px: core.px               // text size follows the widget: resize it for bigger words
        readonly property real pad: height * 0.15        // the soft backing reaches this far past the edges

        Lyrics {
            id: core
            anchors.fill: parent
            style: Plasmoid.configuration.fontStyle
            backOpacity: Plasmoid.configuration.backOpacity
            offset: Plasmoid.configuration.offset
            dark: root.dark
            backFade: full.sink
        }

        // Gathering: a picture of the board, its dots drawn in from all round the desktop
        ShaderEffectSource {
            id: picture
            sourceItem: core.body; hideSource: full.gathering; live: true; visible: false
            sourceRect: Qt.rect(-full.pad, -full.pad, full.width + 2 * full.pad, full.height + 2 * full.pad)
        }
        ShaderEffect {
            id: gather
            visible: full.gathering
            // covers the whole desktop (the wallpaper's area), measured from the board's container so the board can't loop
            readonly property rect area: full.gathering
                ? full.parent.mapFromItem(root.wallItem, 0, 0, root.wallItem.width, root.wallItem.height) : Qt.rect(0, 0, 1, 1)
            x: area.x - full.x; y: area.y - full.y; width: area.width; height: area.height
            property var source: picture
            property size size: Qt.size(width, height)
            property rect board: Qt.rect(-x - full.pad, -y - full.pad, full.width + 2 * full.pad, full.height + 2 * full.pad)
            property real sink: full.sink
            property real cw: Math.max(3, full.px * 0.16)
            property color glow: Qt.lighter(Kirigami.Theme.highlightColor, 1.2)       // the accent, a touch brighter
            property real spin: full.spin
            property real horizon: root.wallItem ? height * root.wallItem.fdHorizon : height
            fragmentShader: Qt.resolvedUrl("gather.frag.qsb")
        }
    }
}
