import QtQuick
import QtQuick.Window

// A change of wallpaper (main.qml): a still of the old one, kept on the graphics chip, lies over the new one until that
// has something to show, and then breaks into dots, in one of a few ways (turn.frag). It only exists during a change, so nothing is kept afterwards.
// (A ShaderEffectSource and not grabToImage(), which crashes Plasma when the item goes before it's done.)
Item {
    id: turn
    property Item of: null               // what to take the still of
    property bool ready: false           // the new wallpaper has something to show
    property int duration: 800
    property int kind: 0                 // 0 dots, 1 wipe, 2 spiral, 3 honeycomb
    property bool taken: false           // the still is there: the old wallpaper can go
    readonly property bool revealing: dissolve.running
    property real t: 0
    signal took()
    signal done()
    function wait() { limit.restart() }  // another wallpaper to wait for: the same still
    ShaderEffectSource {
        id: still
        anchors.fill: parent
        visible: false; live: false; sourceItem: turn.of
        onScheduledUpdateCompleted: if (!turn.taken) { turn.taken = true; turn.took() }
    }
    ShaderEffect {
        anchors.fill: parent
        property var old: still
        property size res: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        property real pitch: Math.max(8, Math.round(res.width / 120))
        property real t: turn.t
        property real kind: turn.kind
        fragmentShader: Qt.resolvedUrl("../shaders/turn.frag.qsb")
    }
    onOfChanged: if (of) still.scheduleUpdate()
    Timer { interval: 400; running: !turn.taken; onTriggered: turn.done() }      // nothing is being drawn: no still, just change
    // a slow or broken wallpaper doesn't keep the old one up
    Timer { id: limit; interval: 6000; running: turn.taken; onTriggered: dissolve.start() }
    Timer { interval: 200; running: turn.taken && turn.ready && !dissolve.running; onTriggered: dissolve.start() }
    NumberAnimation { id: dissolve; target: turn; property: "t"; from: 0; to: 1; duration: turn.duration; easing.type: Easing.InOutSine; onFinished: turn.done() }
}
