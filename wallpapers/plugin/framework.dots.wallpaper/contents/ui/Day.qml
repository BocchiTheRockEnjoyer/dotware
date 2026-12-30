import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support
import "Day.js" as Sun

// Follow the day: how much of dawn or dusk, and of night, the dots should show now. Looked at once a minute, only while there
// are dots to see, and straight away when they come back.
Item {
    id: day
    property bool playing: false
    property real glow: 0
    property real night: 0
    property var place: null             // not read yet
    property double read: 0
    property double skew: 0
    // A minute's step is too small to see. Something bigger (after sleep, another clock or city) takes two seconds.
    property bool big: false
    Behavior on glow { enabled: day.big; NumberAnimation { duration: 2000; easing.type: Easing.InOutSine } }
    Behavior on night { enabled: day.big; NumberAnimation { duration: 2000; easing.type: Easing.InOutSine } }
    function look(jump) {
        if (!place) return
        if (place.rise !== undefined) Date.timeZoneUpdated()         // you may have travelled; the sun itself doesn't care
        var ms = Date.now() + skew, d = new Date(ms)
        var l = Sun.light(place.rise !== undefined ? Sun.fixed(d.getHours() + d.getMinutes() / 60, place.rise, place.set) : Sun.sun(ms, place.lat, place.lon))
        big = !jump && Kirigami.Units.longDuration > 1 && Math.abs(l.glow - glow) + Math.abs(l.night - night) > 0.15
        glow = l.glow; night = l.night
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
