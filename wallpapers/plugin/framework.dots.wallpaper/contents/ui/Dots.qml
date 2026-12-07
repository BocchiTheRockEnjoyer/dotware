import QtQuick

// The moving wallpaper (black hole, swirl, dunes or plate): a tiny picture with one pixel per dot (fed back into itself for the trails), then the dots drawn from it
Item {
    id: root
    property real fps: 20
    property bool running: true
    property real speed: 1
    property color accent: "#f3531a"
    property color hotColor: "#ff8f57"
    property color background: "#090909"
    property string pattern: "blackhole" // or "swirl", "dunes", "plate"
    readonly property bool swirl: pattern === "swirl"
    readonly property bool dunes: pattern === "dunes"
    readonly property bool plate: pattern === "plate"
    property real density: swirl ? 180 : dunes ? 200 : plate ? 210 : 224   // dots across
    // Dunes and plate: music and the pointer
    property bool music: false           // something is playing
    property real gale: 0                // follows music, over a few seconds
    property point pointerPx: Qt.point(-1e5, -1e5)  // in item pixels
    property real stir: 0                // 1 when the pointer has just moved, fading out
    property real near: 0                // 1 while the pointer is over the desktop, eased in and out
    property int day: 1                  // day of the year, for the plate
    onPointerPxChanged: stir = 1
    property real gain: 2.6
    property real trail: swirl ? 0.71 : dunes ? 0.5 : plate ? 0.45 : 0.7
    property real lightness: 0           // 0 dark, 1 light
    readonly property real dpr: Screen.devicePixelRatio || 1
    readonly property real pitch: Math.max(3, Math.round(width * dpr / density))
    readonly property int gw: Math.ceil(width * dpr / pitch)
    readonly property int gh: Math.ceil(height * dpr / pitch)
    property real time: 3
    property real step: 1 / fps          // real seconds since the last frame

    Timer {
        interval: Math.round(1000 / root.fps); repeat: true; running: root.running && root.visible
        property double last: 0
        onRunningChanged: last = 0
        onTriggered: {
            var n = Date.now(), dt = last ? Math.min(0.1, (n - last) / 1000) : 1 / root.fps; last = n
            root.gale += ((root.music ? 1 : 0) - root.gale) * Math.min(1, dt / 2.5)
            root.stir *= Math.exp(-dt * 1.2)
            root.near += ((root.pointerPx.x < -1e4 ? 0 : 1) - root.near) * Math.min(1, dt * 5)
            root.step = dt; root.time = (root.time + dt * root.speed * (root.dunes ? 1 + 1.6 * root.gale : 1)) % 655.36     // repeats seamlessly, keeps the numbers small
            feedback.scheduleUpdate()                                              // one new frame, only when the timer says so
        }
    }
    ShaderEffect {
        id: field
        width: root.gw; height: root.gh
        property var prev: feedback
        property size grid: Qt.size(root.gw, root.gh)
        property real time: root.time
        property real keep: Math.pow(root.trail, root.step * 9)
        property real inject: Math.max(0.08, 1 - keep) * (root.swirl ? 1.15 : 0.95)
        property real holeSize: root.swirl ? 0.35 : 0.092
        property real bend: 1
        property real ring: 1
        property real stars: 0.5
        property real spread: root.swirl ? 1.3 : 1
        property real flat_: root.swirl ? 0.38 : 0.65
        property real tilt: (root.swirl ? -18 : 12) * Math.PI / 180
        property point centre: root.swirl ? Qt.point(0.27, 0.5) : Qt.point(0.5, 0.52)
        property real gale: root.gale
        property point pointer: Qt.point(root.pointerPx.x * root.dpr / root.pitch, root.pointerPx.y * root.dpr / root.pitch)
        property real stir: root.stir
        property real day: root.day
        fragmentShader: Qt.resolvedUrl("../shaders/" + (root.swirl ? "swirl" : root.dunes ? "dunes" : root.plate ? "plate" : "field") + ".frag.qsb")
    }
    ShaderEffectSource {
        id: feedback
        sourceItem: field
        hideSource: true
        recursive: true
        live: false
        smooth: false
        format: ShaderEffectSource.RGBA16F
        textureSize: Qt.size(root.gw, root.gh)
        width: 1; height: 1; opacity: 0
    }
    ShaderEffect {
        anchors.fill: parent
        property var field: feedback
        property size grid: Qt.size(root.gw, root.gh)
        property size res: Qt.size(width * root.dpr, height * root.dpr)
        property real pitch: root.pitch
        property real size: Math.min(1, (root.swirl ? 0.9 : root.dunes ? 0.82 : root.plate ? 0.8 : 0.5) * (1 + 0.24 * root.lightness))
        property real unlit: Math.min(1, 0.35 + 0.1 * root.lightness)
        property real square: 0
        property real gain: root.gain * (root.swirl ? 1.8 : 1) * (1 + 0.55 * root.lightness)    // stronger in light mode, where pale dots vanish
        property color ink: "#1e1e1e"
        property real fade: root.swirl ? 60 : 1
        property color col: root.accent
        property color hot: root.hotColor
        property color bg: root.background
        property point lastPtr: Qt.point(-1e5, -1e5)     // stays put while the effect eases out
        property point ptr: root.pointerPx.x < -1e4 ? lastPtr : Qt.point(root.pointerPx.x * root.dpr, root.pointerPx.y * root.dpr)
        onPtrChanged: if (root.pointerPx.x > -1e4) lastPtr = ptr
        // black hole and swirl part around the pointer here; dunes and plate do it in their own pictures
        property real pull: root.dunes || root.plate ? 0 : root.near
        fragmentShader: Qt.resolvedUrl("../shaders/dots.frag.qsb")
    }
}
