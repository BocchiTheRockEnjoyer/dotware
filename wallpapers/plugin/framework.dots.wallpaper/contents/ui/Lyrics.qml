import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.plasma5support as P5Support

// The playing song's lyrics, in time: the line being sung is upright and bright, the ones around it lean and fade.
// The look is after seg6's folio shell (github.com/seg6/dotfiles); this is our own code. Timed lyrics come from
// lrclib.net, fetched with curl (title, artist and length are sent there), and are kept for the session.
//
// Shared: the same file is in the Dotware wallpaper (framework.dots.wallpaper) and the lyrics widget (local.dotlyrics).
// Keep the two copies the same.
Item {
    id: core
    property string style: "dots"            // dots, serif or plain
    property int backOpacity: 60             // how much the soft backing quiets what's behind, 0..100
    property int offset: 0                   // ms; more shows lines later
    property bool dark: true
    property bool rest: false                // nobody can see it: stays at its line until they can
    onRestChanged: if (rest) ticker.stop(); else { baseAt = 0; sync() }
    property real backFade: 0                // 0..1: fades the backing on its own (while the words gather or scatter)
    readonly property real px: Math.max(13, Math.min(44, height / 12.5))      // text size follows the board's size
    // Warm paper and ink rather than pure white and black
    readonly property color ink: dark ? "#e6e1d5" : "#1f1d19"
    readonly property color dim: dark ? "#8b877d" : "#6f6b62"
    readonly property color calm: dark ? "#0b0b0b" : "#ededed"      // the wallpaper's own background
    readonly property string family: style === "dots" ? "FD Dots" : style === "serif" ? "Newsreader" : Kirigami.Theme.defaultFont.family
    readonly property alias body: body

    // The player
    Mpris.Mpris2Model { id: mpris }
    readonly property var player: mpris.currentPlayer
    readonly property string track: player?.track ?? ""
    readonly property string artist: player?.artist ?? ""
    readonly property real length: player?.length ?? 0          // microseconds
    readonly property bool playing: (player?.playbackStatus ?? 0) === Mpris.PlaybackStatus.Playing
    // Where the song is: read from the player now and then, counted on by the clock in between
    property real basePos: 0             // microseconds, as the player last said
    property double baseAt: 0            // when it said so (0: take the next answer as it is)
    readonly property real rate: (player?.rate ?? 1) || 1
    // Asks the player where it is. The answer comes a moment later, as a position change (handled in heard()).
    function sync() { if (player) player.updatePosition() }
    function predicted() { return basePos + (playing ? (Date.now() - baseAt) * 1000 * rate : 0) }
    function heard() {
        if (!player) return
        var r = player.position, p = predicted()
        // Some players refresh their own clock only now and then, so an answer can lag a little behind. Keep counting
        // smoothly then; follow the player when it's ahead, or clearly somewhere else (a seek, a new song, a pause).
        if (!playing || baseAt === 0 || r > p || p - r > 1200000) { basePos = r; baseAt = Date.now() }
        place()
    }
    Connections { target: core.player; function onPositionChanged() { core.heard() } }
    // a line lights up a fifth of a second early, as it starts being sung
    function nowMs() { return predicted() / 1000 + 200 - core.offset }
    onPlayingChanged: { baseAt = 0; sync() }
    onPlayerChanged: { baseAt = 0; sync() }
    // asked at an uneven interval, so the answers of a player that only ticks once a second land at different moments of
    // its tick, and the clock above settles on the freshest of them
    Timer { interval: 1130; repeat: true; running: core.playing && !core.rest && core.times.length > 0; onTriggered: core.sync() }

    // The lyrics
    property var lines: []          // texts
    property var times: []          // milliseconds, same order
    property int current: -1
    property string status: ""      // shown instead of lyrics: "Looking…", "No timed lyrics", "Instrumental"
    property var cache: ({})
    property int asked: 0           // drops answers to older questions

    // Players (browsers above all) put extras into titles; lrclib knows the plain song
    function clean(t) {
        return t.replace(/\s*[\(\[][^\)\]]*(official|video|lyric|audio|visuali[sz]er|hd|4k|remaster|explicit|live at|mv)[^\)\]]*[\)\]]/gi, "")
                .replace(/\s*\|.*$/, "").replace(/\s+(ft\.?|feat\.?)\s.*$/i, "").trim()
    }
    function who(a, t) {
        a = (a || "").replace(/\s*-\s*Topic$/i, "").replace(/VEVO$/i, "").trim()
        var m = t.match(/^(.+?)\s+[-–—]\s+(.+)$/)
        if (m && (a === "" || m[1].toLowerCase().indexOf(a.toLowerCase()) >= 0 || a.toLowerCase().indexOf(m[1].toLowerCase()) >= 0)) return [m[1], m[2]]
        return [a.split(/,|&| x /)[0].trim(), t]
    }
    function parse(lrc) {
        var out = []
        lrc.split("\n").forEach(function (l) {
            var stamps = [], m, re = /\[(\d+):(\d+(?:\.\d+)?)\]/g, last = 0
            while ((m = re.exec(l)) !== null) { stamps.push(Number(m[1]) * 60000 + Number(m[2]) * 1000); last = re.lastIndex }
            var text = l.slice(last).trim()
            stamps.forEach(function (s) { out.push([s, text]) })
        })
        out.sort(function (a, b) { return a[0] - b[0] })
        return out
    }
    function show(entry) {
        if (!entry) { lines = []; times = []; current = -1; return }
        status = entry.status; times = entry.items.map(function (i) { return i[0] }); lines = entry.items.map(function (i) { return i[1] })
        current = -1; baseAt = 0; sync(); place()
    }
    function look() {
        var key = artist + "\u0001" + track, n = ++asked        // counted for kept songs too, so a late answer for another song is dropped
        if (track === "") { status = ""; show(null); return }
        if (cache[key]) { show(cache[key]); return }
        show(null); status = "Looking…"
        var at = who(artist, clean(track)), secs = length / 1e6
        // Fetched with curl: Qt's own requests can hang on HTTPS (Qt 6.12 with OpenSSL 4 and HTTP/2)
        var url = ("https://lrclib.net/api/search?track_name=" + encodeURIComponent(at[1]) + (at[0] ? "&artist_name=" + encodeURIComponent(at[0]) : "")).replace(/'/g, "%27")
        fetcher.wanted[n] = function (code, out) {
            var entry = { status: "No timed lyrics for this song", items: [] }
            try {
                var found = JSON.parse(out), best = null, gap = 1e9
                if (code !== 0 || !Array.isArray(found)) throw "net"
                found.forEach(function (r) {
                    if (r.instrumental && !best) { entry.status = "Instrumental"; return }
                    if (!r.syncedLyrics) return
                    var g = secs > 0 ? Math.abs((r.duration || 0) - secs) : 0      // the same recording, if it's there
                    if (g < gap) { gap = g; best = r }
                })
                if (best && (secs <= 0 || gap < 15)) entry = { status: "", items: core.parse(best.syncedLyrics) }
            } catch (e) { entry.status = "Lyrics need an internet connection"; core.show(entry); return }   // not kept: try again next song
            core.cache[key] = entry; core.show(entry)
        }
        fetcher.connectSource("curl -sf --max-time 12 -A FrameworkDotsLyrics/1.0 '" + url + "' # " + n)
    }
    P5Support.DataSource {
        id: fetcher
        engine: "executable"
        property var wanted: ({})
        onNewData: function (cmd, data) {
            disconnectSource(cmd)
            var n = Number(cmd.split("# ").pop()), f = wanted[n]; delete wanted[n]
            if (f && n === core.asked) f(data["exit code"], data["stdout"] || "")
        }
    }
    // Wait a moment: players change title, artist and length one after another
    Timer { id: settle; interval: 700; onTriggered: core.look() }
    onTrackChanged: settle.restart()
    onArtistChanged: settle.restart()

    // Moves to the line being sung, then sleeps until the next one is due
    function place() {
        if (times.length === 0 || rest || (playing && baseAt === 0)) { ticker.stop(); return }       // (0: the player hasn't said yet where it is)
        var t = nowMs(), lo = 0, hi = times.length - 1, i = -1
        while (lo <= hi) { var mid = (lo + hi) >> 1; if (times[mid] <= t) { i = mid; lo = mid + 1 } else hi = mid - 1 }
        current = i
        if (playing && i + 1 < times.length) { ticker.interval = Math.max(30, Math.min(2000, times[i + 1] - t + 15)); ticker.restart() } else ticker.stop()
    }
    Timer { id: ticker; repeat: false; onTriggered: core.place() }
    function seekTo(i) { if (player?.canSeek && i >= 0) { var to = (times[i] + core.offset) * 1000 + 1000; player.position = to; basePos = to; baseAt = Date.now(); place() } }

    readonly property bool idle: track === "" || (lines.length === 0 && status !== "Looking…")

    Item {
        id: body
        anchors.fill: parent
        // Quiets the wallpaper behind the words: a soft oval that fades out, with no edge
        ShaderEffect {
            anchors.fill: parent; anchors.margins: -core.height * 0.15
            visible: core.backOpacity > 0
            opacity: 1 - core.backFade                       // fades on its own rather than flying about with the dots
            property color col: core.calm
            property real strength: core.backOpacity / 100
            fragmentShader: Qt.resolvedUrl("calm.frag.qsb")
        }
        // The song, in small dotted capitals
        Text {
            id: head
            anchors { top: parent.top; left: parent.left; right: parent.right }
            horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; textFormat: Text.PlainText
            text: core.clean(core.track) + (core.artist ? "  ·  " + core.artist : "")
            font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pixelSize: Math.max(12, core.px * 0.5)
            font.letterSpacing: 1
            color: core.ink; opacity: 0.62
        }
        Text {
            anchors { top: lyr.top; topMargin: lyr.height * 0.32 - height / 2; horizontalCenter: lyr.horizontalCenter }
            width: lyr.width; visible: core.lines.length === 0
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
            text: core.status; font.family: core.family; font.italic: core.style === "serif"; font.pixelSize: core.px * 0.8
            color: core.dim
        }
        ListView {
            id: lyr
            anchors { top: head.bottom; topMargin: core.px * 0.45; bottom: parent.bottom; left: parent.left; right: parent.right }
            clip: true; interactive: false
            model: core.lines
            currentIndex: Math.max(0, core.current)
            highlightRangeMode: ListView.StrictlyEnforceRange
            // the line being sung sits a third of the way down: what's coming has more room than what's gone
            preferredHighlightBegin: height * 0.32 - core.px * 0.7; preferredHighlightEnd: preferredHighlightBegin + core.px * 1.4
            highlightMoveDuration: 450; highlightMoveVelocity: -1
            // a short fade at the top, a longer one at the bottom
            layer.enabled: true
            layer.effect: ShaderEffect { property var source; fragmentShader: Qt.resolvedUrl("fade.frag.qsb") }
            delegate: Text {
                id: verse
                required property int index
                required property string modelData
                readonly property bool now: index === core.current
                readonly property int away: Math.abs(index - Math.max(0, core.current))
                width: ListView.view.width
                leftPadding: width * 0.08; rightPadding: width * 0.08; bottomPadding: core.px * 0.28
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; textFormat: Text.PlainText
                text: modelData === "" ? "·" : modelData
                font.family: core.family; font.pixelSize: core.px
                font.italic: core.style === "serif" && !now
                font.capitalization: core.style === "dots" ? Font.AllUppercase : Font.MixedCase
                color: now ? core.ink : core.dim
                opacity: now ? 1 : Math.max(0.12, 0.66 - 0.17 * (away - 1))
                scale: now ? 1.18 : 1
                Behavior on color { ColorAnimation { duration: 300 } }
                Behavior on opacity { NumberAnimation { duration: 300 } }
                Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                MouseArea { anchors.fill: parent; cursorShape: core.player?.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: core.seekTo(verse.index) }
            }
        }

    }
    Component.onCompleted: look()
}
