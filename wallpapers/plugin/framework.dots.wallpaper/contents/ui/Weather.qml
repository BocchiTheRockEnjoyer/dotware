import QtQuick
import org.kde.plasma.plasma5support as P5Support

// The weather where you are, as Dot Board Weather last saw it (it writes ~/.cache/framework-dots/weather when it updates):
// rain or snow, and how heavy. Read every few minutes; nothing if that widget isn't on the desktop or hasn't updated for 3 hours.
Item {
    id: sky
    property int kind: 0          // 0 none, 1 rain, 2 snow
    property real wet: 0
    property bool storm: false
    function read(text) {
        var f = String(text).trim().split(/\s+/), c = Number(f[0]), when = Number(f[2])
        if (f.length < 3 || isNaN(c) || Date.now() / 1000 - when > 10800) { kind = 0; wet = 0; storm = false; return }
        storm = c >= 95
        if (c >= 51 && c <= 67 || c >= 80 && c <= 82 || storm) {
            kind = 1
            wet = storm || c === 65 || c === 67 || c === 82 ? 1 : c === 63 || c === 81 ? 0.7 : c >= 61 || c === 80 ? 0.45 : 0.25    // drizzle is light
        } else if (c >= 71 && c <= 77 || c === 85 || c === 86) {
            kind = 2
            wet = c === 75 || c === 86 ? 1 : c === 73 ? 0.6 : 0.3
        } else { kind = 0; wet = 0 }
    }
    P5Support.DataSource {
        engine: "executable"
        interval: 180000
        connectedSources: ["cat \"$HOME/.cache/framework-dots/weather\" 2>/dev/null"]
        onNewData: function (cmd, data) { sky.read(data["stdout"] || "") }
    }
}
