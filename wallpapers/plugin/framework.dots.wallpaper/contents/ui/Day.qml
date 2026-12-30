import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support
import "Day.js" as Sun

// The day outside: how much of dawn or dusk, and of night, the dots should show now (Follow the day), and for the patterns with a sky
// where the sun is, how many windows are lit and which season it is. Looked at once a minute, only while there
// are dots to see, and straight away when they come back.
Item {
    id: day
    property bool playing: false
    property real glow: 0
    property real night: 0
    property real up: 0                  // see sun() in Day.js
    property real turn: 0
    property real homes: 0
    property int season: 0
    property var place: null             // not read yet
    property double read: 0
    property double skew: 0
    // A minute's step is too small to see. Something bigger (after sleep, another clock or city) takes two seconds.
    property bool big: false
    Behavior on glow { enabled: day.big; NumberAnimation { duration: 2000; easing.type: Easing.InOutSine } }
    Behavior on night { enabled: day.big; NumberAnimation { duration: 2000; easing.type: Easing.InOutSine } }
    Behavior on up { enabled: day.big; NumberAnimation { duration: 2000; easing.type: Easing.InOutSine } }
    Behavior on homes { enabled: day.big; NumberAnimation { duration: 2000; easing.type: Easing.InOutSine } }
    function look(jump) {
        var there = place || { rise: 7, set: 19 }                    // a guess, for the moment it takes to read
        if (there.rise !== undefined) Date.timeZoneUpdated()         // you may have travelled; the sun itself doesn't care
        var ms = Date.now() + skew, d = new Date(ms)
        var hour = d.getHours() + d.getMinutes() / 60, s = there.rise !== undefined ? Sun.fixed(hour, there.rise, there.set) : Sun.sun(ms, there.lat, there.lon), l = Sun.light(s)
        big = !jump && Kirigami.Units.longDuration > 1 && Math.abs(l.glow - glow) + Math.abs(l.night - night) > 0.15
        if (place) { glow = l.glow; night = l.night }
        up = s.up; turn = s.turn; homes = Sun.homes(s.up, hour); season = Sun.season(d.getMonth(), there.south)
    }
    function ask() {
        var n = Date.now()
        if (n - read < 600000 && n >= read) return
        read = n; files.connectSource(files.what)
    }
    onPlayingChanged: if (playing) { look(true); ask() }
    Timer { interval: 60000; repeat: true; running: day.playing; onTriggered: { day.look(false); day.ask() } }
    // What's already on this computer: Night Light's settings, and where the clock's and the weather board's cities are (they note it
    // when they fetch the weather). For tests, FD_DAY_AT names a file with a time in it (seconds since 1970) to go by.
    P5Support.DataSource {
        id: files
        engine: "executable"
        readonly property string what: 'cat "${XDG_CONFIG_HOME:-$HOME/.config}/knighttimerc" 2>/dev/null; cd "$HOME/.cache/framework-dots" 2>/dev/null; '
            + 'printf "\\n[Boards]\\nclock=%s\\nweather=%s\\nat=%s\\n" "$(cat place 2>/dev/null)" "$(cut -d" " -f4,5 weather 2>/dev/null)" "$([ -z "$FD_DAY_AT" ] || cat "$FD_DAY_AT")"'
        onNewData: function (cmd, data) {
            disconnectSource(cmd)
            var text = data["stdout"] || "", at = /\nat=(\d+)/.exec(text), first = !day.place
            day.skew = at ? at[1] * 1000 - Date.now() : 0
            day.place = Sun.place(text)
            if (day.playing) day.look(first)
        }
    }
}
