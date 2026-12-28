import QtQuick
import org.kde.kirigami as Kirigami

// The lyrics, drawn by the wallpaper itself, so they take no room on the desktop (widgets can go anywhere). They sit in
// the middle (or the open space beside the boards), hidden until something plays. With Black hole → Disc they show
// only once you've dived in: their dots rise out of the horizon as the disc comes up and drop back into it as you rise
// out (gather.frag). A Dot Board Lyrics widget on the desktop takes over from these (main.qml leaves this out then).
Item {
    id: wl
    property string place: "middle"      // middle, or beside (the boards the installer puts on the left)
    property int size: 100               // percent of 760 x 380
    property alias style: core.style
    property alias backOpacity: core.backOpacity
    property alias offset: core.offset
    property alias rest: core.rest
    property bool dark: true
    readonly property bool showing: core.lines.length > 0       // (not while still looking for them)
    property real disc: -1               // how much of the disc shows, 0..1, or -1 for the other patterns
    property real horizon: 0.68          // the disc's horizon, 0 top .. 1 bottom

    // where the board goes. In the middle it stays over the disc's horizon, when there is one
    readonly property real bw: Math.min(width - 48, 760 * size / 100)
    readonly property real bh: 380 * size / 100
    readonly property bool low: height < 840
    readonly property real bx: place === "middle" ? (width - bw) / 2 : Math.max(24, Math.min(width - bw - 24, low ? 528 : Math.max(528, 528 + (width - 528 - bw) / 2)))
    readonly property real by: place === "middle" ? (following ? Math.max(24, Math.min(height * 0.26, height * horizon - bh)) : (height - bh) / 2) : low ? 300 : height * 0.2

    readonly property bool following: disc >= 0
    property real gone: core.idle ? 1 : 0
    Behavior on gone { NumberAnimation { duration: 2000; easing.type: Easing.Linear } }
    readonly property real sink: following ? Math.max(1 - disc * disc * (3 - 2 * disc), gone) : 0
    readonly property bool gathering: sink > 0.001
    property real spin: 1
    property real lastSink: 0
    Behavior on spin { NumberAnimation { duration: 500; easing.type: Easing.InOutSine } }
    onSinkChanged: { if (sink > lastSink + 1e-4) spin = -1; else if (sink < lastSink - 1e-4) spin = 1; lastSink = sink }
    readonly property real pad: bh * 0.15

    Item {
        id: board
        x: wl.bx; y: wl.by; width: wl.bw; height: wl.bh
        opacity: wl.following ? (wl.sink < 0.999 ? 1 : 0) : core.idle ? 0 : 1
        Behavior on opacity { enabled: !wl.following; NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        visible: opacity > 0.001
        Lyrics { id: core; anchors.fill: parent; dark: wl.dark; backFade: wl.sink }
        ShaderEffectSource {
            id: picture
            sourceItem: core.body; hideSource: wl.gathering; live: true; visible: false
            sourceRect: Qt.rect(-wl.pad, -wl.pad, board.width + 2 * wl.pad, board.height + 2 * wl.pad)
        }
    }
    // Gathering: the board's dots drawn in from all round the screen
    ShaderEffect {
        anchors.fill: parent
        visible: wl.gathering && board.visible
        property var source: picture
        property size size: Qt.size(width, height)
        property rect board: Qt.rect(wl.bx - wl.pad, wl.by - wl.pad, wl.bw + 2 * wl.pad, wl.bh + 2 * wl.pad)
        property real sink: wl.sink
        property real cw: Math.max(3, core.px * 0.16)
        property color glow: Qt.lighter(Kirigami.Theme.highlightColor, 1.2)
        property real spin: wl.spin
        property real horizon: height * wl.horizon
        fragmentShader: Qt.resolvedUrl("gather.frag.qsb")
    }
}
