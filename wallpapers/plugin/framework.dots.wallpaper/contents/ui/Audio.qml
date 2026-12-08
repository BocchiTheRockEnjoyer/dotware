import QtQuick
import QtWebSockets
import org.kde.plasma.plasma5support as P5Support

// Hears the music, for the dunes: runs ../code/audio.py (which taps the sound going to the speakers) and reads its
// loudness, bass and hits over a WebSocket on 127.0.0.1. Only runs while "listening" is true; when it turns false the
// connection closes and the helper quits by itself. If the helper can't run, "live" just stays false.
Item {
    id: au
    property bool listening: false
    readonly property bool live: sock.status === WebSocket.Open && fresh
    property real level: 0
    property real bass: 0
    signal hit(real strength)               // a kick, snare or other punchy moment, 0.3..1
    property bool fresh: false
    property double heard: 0
    property int port: 0
    property int failures: 0                // the helper quitting by itself; after a few, stop trying until next time
    readonly property string helper: String(Qt.resolvedUrl("../code/audio.py")).replace(/^file:\/\//, "")
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }

    onListeningChanged: { failures = 0; listening ? start() : stop() }
    Component.onCompleted: if (listening) start()
    Component.onDestruction: stop()

    function start() {
        if (!listening || failures >= 3) return
        port = 40000 + Math.floor(Math.random() * 20000)
        runner.connectSource("python3 " + q(helper) + " " + port + " # " + port)
        sock.active = false; sock.url = "ws://127.0.0.1:" + port
        dial.tries = 0; dial.restart()
    }
    function stop() { dial.stop(); retry.stop(); sock.active = false; fresh = false; level = 0; bass = 0 }

    P5Support.DataSource {
        id: runner
        engine: "executable"
        // the helper has quit: if we still want to listen, start another after a moment
        onNewData: function (cmd) {
            disconnectSource(cmd)
            if (Number(cmd.split("# ").pop()) !== au.port) return
            au.fresh = false; sock.active = false
            if (au.listening) { au.failures++; retry.restart() }
        }
    }
    Timer { id: retry; interval: 3000; onTriggered: au.start() }
    // the helper needs a moment to open its port
    Timer {
        id: dial
        interval: 300; repeat: true
        property int tries: 0
        onTriggered: {
            if (sock.status === WebSocket.Open) { stop(); return }
            if (++tries > 12) { stop(); return }
            sock.active = false; sock.active = true
        }
    }
    WebSocket {
        id: sock
        active: false
        onTextMessageReceived: function (m) {
            var v = m.split(" ")
            au.level = Number(v[0]) || 0; au.bass = Number(v[1]) || 0
            if (Number(v[2]) > 0) au.hit(Number(v[2]))
            au.heard = Date.now(); au.fresh = true; au.failures = 0
        }
    }
    // no news for a second (the music stopped reaching the speakers, or the helper hung): fall back
    Timer { interval: 1000; repeat: true; running: au.fresh; onTriggered: if (Date.now() - au.heard > 1000) { au.fresh = false; au.level = 0; au.bass = 0 } }
}
