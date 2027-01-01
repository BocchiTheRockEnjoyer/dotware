import QtQuick
import org.kde.kirigami as Kirigami

// A still picture in dots or letters that moves (sources/wallpaper/alive.frag, letters.frag): waves pass through it, or the music does. Only the dots
// are drawn again: the small picture they're made from (Video.qml) stays as it is.
ShaderEffect {
    id: root
    required property Item look          // the still dots (Video.qml)
    property string kind: "ripple"       // or "music"
    property bool playing: false
    property int fps: 20
    property real speed: 1               // the waves'
    property bool heard: false           // the music, from Audio.qml
    property real level: 0
    property real bass: 0
    readonly property bool sings: kind === "music"
    // without music there's nothing to draw, once the last ring has gone
    readonly property bool busy: playing && (!sings || heard || waves > 0 || swell > 0 || ringPow.x + ringPow.y + ringPow.z + ringPow.w > 0)
    property real sinceRing: 9
    property int slot: 0
    function beat(strength) {
        if (!sings || !busy || sinceRing < 0.45) return      // (four rings at most, each gone before its turn comes round)
        sinceRing = 0; slot = (slot + 1) % 4
        put(slot, 0, 0.45 + 0.55 * strength)
    }
    function put(i, age, pow) {
        var a = [ringAge.x, ringAge.y, ringAge.z, ringAge.w], p = [ringPow.x, ringPow.y, ringPow.z, ringPow.w]
        a[i] = age; p[i] = pow
        ringAge = Qt.vector4d(a[0], a[1], a[2], a[3]); ringPow = Qt.vector4d(p[0], p[1], p[2], p[3])
    }
    // towards a value, and there in the end; at once with animations set to instant
    function near(now, to, by) { return Kirigami.Units.longDuration <= 1 || Math.abs(to - now) < 0.004 ? to : now + (to - now) * Math.min(1, by) }
    Timer {
        interval: Math.round(1000 / root.fps); repeat: true; running: root.busy && root.visible
        property double last: 0
        onRunningChanged: last = 0
        onTriggered: {
            var n = Date.now(), dt = last && n > last ? Math.min(0.1, (n - last) / 1000) : 1 / root.fps; last = n
            root.waves = root.near(root.waves, root.sings ? 0 : 1, dt * 1.5)
            if (root.waves > 0) root.turn = (root.turn + dt * root.speed * 2 * Math.PI / 120) % (2 * Math.PI)
            var loud = root.sings && root.heard ? 0.5 * root.level + 0.5 * root.bass : 0
            root.swell = root.near(root.swell, loud, dt * (loud > root.swell ? 9 : 4))
            root.sinceRing = Math.min(9, root.sinceRing + dt)
            for (var i = 0, a = root.ringAge, p = root.ringPow; i < 4; i++) {
                var age = [a.x, a.y, a.z, a.w][i], pow = [p.x, p.y, p.z, p.w][i]
                if (pow > 0) root.put(i, Math.min(1, age + dt / 1.8), age + dt / 1.8 >= 1 ? 0 : pow)
            }
        }
    }

    property real turn: 0
    property real waves: 0
    property real swell: 0
    property vector4d ringAge: Qt.vector4d(1, 1, 1, 1)
    property vector4d ringPow: Qt.vector4d(0, 0, 0, 0)
    // the rest is the still dots' own
    property var film: look.film
    property size res: look.res
    property real pitch: look.pitch
    property size cell: look.cell
    property var shapes: null            // the letters' (Letters.qml), or it's in dots
    property real gain: look.gain
    property real own: look.own
    property real lightness: look.lightness
    property color col: look.col
    property color hot: look.hot
    property color bg: look.bg
    property real contrast: look.contrast
    property real saturation: look.saturation
    property real warmth: look.warmth
    property real soft: look.soft
    property var over: look.over
    property size overGrid: look.overGrid
    fragmentShader: Qt.resolvedUrl(shapes ? "../shaders/letters.frag.qsb" : look.over !== look.film ? "../shaders/alive-over.frag.qsb" : "../shaders/alive.frag.qsb")
}
