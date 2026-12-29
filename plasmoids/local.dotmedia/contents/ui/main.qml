import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.mpris as Mpris
import "DotFont.js" as DotFont

PlasmoidItem {
    readonly property color accent: Kirigami.Theme.highlightColor     // follows the colour scheme, no restart needed
    id: root

    BoardLook { id: look }      // the scheme-following board colours (BoardLook.qml)

    readonly property bool dark: look.dark      // kept here for the onDarkChanged handlers
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    // A round board is the cover with the song's progress round it; the title and buttons show while you point at it
    readonly property bool round: look.round
    readonly property int cols: round ? 31 : 71          // same grid as Dot Board Clock
    readonly property int art0: round ? 3 : 2           // cover position and size, in cells
    readonly property int artN: round ? 25 : 27
    readonly property int col0: art0 + artN + 3
    readonly property int span: cols - col0 - 2
    // "Dense dots": twice the dots each way on the board, the cover, the buttons, the meter and the track
    readonly property bool fine: Plasmoid.configuration.dense
    readonly property int k: fine ? 2 : 1
    readonly property int coverDots: 68 * k     // cover dots per side
    readonly property int rows: 31
    readonly property bool colour: Plasmoid.configuration.colour

    Mpris.Mpris2Model { id: mpris }
    readonly property var player: mpris.currentPlayer
    readonly property string track: player?.track ?? ""
    readonly property string artist: player?.artist ?? ""
    readonly property string artUrl: String(player?.artUrl ?? "")
    ArtCache { id: artCache; url: root.artUrl }      // web pictures go through curl: Qt can hang on HTTPS here
    readonly property string art: artCache.source
    readonly property bool playing: (player?.playbackStatus ?? 0) === Mpris.PlaybackStatus.Playing
    readonly property real length: player?.length ?? 0
    property real pos: 0
    property var levels: [1, 1, 1, 1, 1, 1, 1]
    function sync() { player?.updatePosition(); pos = player?.position ?? 0 }
    function fmt(us) { var s = Math.max(0, Math.floor(us / 1e6)), h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60; return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s % 60).padStart(2, "0") }
    onTrackChanged: sync()
    Timer { interval: 1000; repeat: true; running: root.playing; triggeredOnStart: true; onTriggered: root.sync() }
    Timer {   // Decorative, not driven by the audio itself
        interval: 260; repeat: true; running: root.playing
        onTriggered: root.levels = root.levels.map(() => 1 + Math.floor(Math.random() * 5))
    }

    component Glyph: MouseArea {
        id: gl
        property var rows7: []
        property real pitch: 4
        property color tint: look.ink
        readonly property int k: root.k
        width: 7 * pitch + 12; height: 7 * pitch + 12
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        opacity: enabled ? 1 : 0.25
        Repeater {
            model: 49 * gl.k * gl.k
            Rectangle {
                required property int index
                readonly property int cx: index % (7 * gl.k)
                readonly property int cy: Math.floor(index / (7 * gl.k))
                readonly property real q: gl.pitch / gl.k
                visible: gl.rows7.length === 7 && gl.rows7[Math.floor(cy / gl.k)][Math.floor(cx / gl.k)] === "#"
                x: 6 + cx * q; y: 6 + cy * q
                width: q * 0.84; height: width; radius: width / 2
                color: gl.containsMouse ? Kirigami.Theme.highlightColor : gl.tint
            }
        }
    }

    // Long text is cut off with an ellipsis; hovering scrolls through the rest
    component Marquee: Item {
        id: mq
        property alias text: t.text
        property alias font: t.font
        property alias color: t.color
        readonly property bool need: t.implicitWidth > width + 1
        readonly property bool scrolling: need && hover.hovered
        clip: true
        implicitHeight: t.implicitHeight
        HoverHandler { id: hover }
        Text {
            id: t
            textFormat: Text.PlainText
            elide: Text.ElideRight
            horizontalAlignment: root.round ? Text.AlignHCenter : Text.AlignLeft
            width: mq.scrolling || back.running ? implicitWidth : mq.width
            onTextChanged: { back.stop(); x = 0; if (mq.scrolling) scroll.restart() }
        }
        onScrollingChanged: if (scrolling) { back.stop(); scroll.restart() } else { scroll.stop(); back.restart() }
        SequentialAnimation {
            id: scroll
            loops: Animation.Infinite
            PauseAnimation { duration: 300 }
            NumberAnimation { target: t; property: "x"; to: mq.width - t.implicitWidth; duration: Math.max(1, t.implicitWidth - mq.width) * 20 }
            PauseAnimation { duration: 1500 }
            NumberAnimation { target: t; property: "x"; to: 0; duration: 400 }
            PauseAnimation { duration: 700 }
        }
        NumberAnimation { id: back; target: t; property: "x"; to: 0; duration: 250 }
    }

    fullRepresentation: Item {
        LayoutMirroring.enabled: false; LayoutMirroring.childrenInherit: true      // the same way round in every language: only some of it would flip
        id: view
        Layout.preferredWidth: 464
        Layout.preferredHeight: 208
        Layout.minimumWidth: 240
        Layout.minimumHeight: 116
        // While you resize, the board keeps the dot size it had and is stretched to fit, and it's laid out and redrawn once
        // you stop (redrawing every dot on every step of a resize made it lag)
        readonly property real live: Math.min(width / root.cols, height / root.rows)
        property real p: 0
        onLiveChanged: if (p <= 0) p = live; else settle.restart()
        Timer { id: settle; interval: 150; onTriggered: view.p = view.live }

        // Cover sampled at 3x3 pixels per dot, hidden behind the board
        Image { id: img; source: root.art; asynchronous: true; visible: false; sourceSize.width: 240 * root.k; onStatusChanged: if (status === Image.Ready) probe.fetch(); else if (root.art === "" || status === Image.Error) { probe.px = []; probe.done = ""; cover.requestPaint() } }
        CoverSampler {
            id: probe
            image: img; art: root.art; cols: root.coverDots; rows: root.coverDots; block: 3
            anchors.centerIn: board
            onSampled: { cover.opacity = 0; cover.requestPaint(); appear.restart() }
        }

        Rectangle {
            id: board
            scale: view.p > 0 ? view.live / view.p : 1
            anchors.centerIn: parent
            width: view.p * root.cols; height: view.p * root.rows
            radius: root.round ? width / 2 : view.p * 2.2
            border.width: 1.5; border.color: look.edge
            color: look.boardColor(Plasmoid.configuration.backOpacity / 100)
            Canvas {
                id: grid
                // drawn at the size it had when resizing stopped, and stretched to fit meanwhile (redrawing every dot on every
                // step of a resize made it lag)
                property size drawn: Qt.size(0, 0)
                width: drawn.width > 0 ? drawn.width : parent.width; height: drawn.height > 0 ? drawn.height : parent.height
                transformOrigin: Item.TopLeft; scale: drawn.width > 0 ? parent.width / drawn.width : 1
                Timer { id: gridSettle; interval: 150; onTriggered: grid.drawn = Qt.size(grid.parent.width, grid.parent.height) }
                Connections { target: grid.parent; function onWidthChanged() { gridSettle.restart() } function onHeightChanged() { gridSettle.restart() } }
                Connections { target: root; function onDarkChanged() { grid.requestPaint() } function onFineChanged() { grid.requestPaint() } function onRoundChanged() { Qt.callLater(grid.requestPaint) } }
                visible: look.unlit && !root.round
                onWidthChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d"), K = root.k, p = view.p / scale / K; c.reset(); c.fillStyle = look.gridInk
                    for (var y = K; y < (root.rows - 1) * K; y++) for (var x = K; x < (root.cols - 1) * K; x++) {
                        var cx = x / K, cy = y / K
                        if (cx >= root.art0 && cx < root.art0 + root.artN && cy >= root.art0 && cy < root.art0 + root.artN) continue
                        if (cx >= root.col0 - 1 && cx < root.cols - 1 && cy >= 2 && cy < root.rows - 2) continue   // keep text and controls clear
                        c.beginPath(); c.arc((x + 0.5) * p, (y + 0.5) * p, p * 0.38, 0, 6.2832); c.fill()
                    }
                }
            }
            Canvas {
                id: cover
                x: view.p * root.art0; y: view.p * root.art0; width: view.p * root.artN; height: width
                onWidthChanged: requestPaint()
                NumberAnimation { id: appear; target: cover; property: "opacity"; to: 1; duration: 350 }
                Connections { target: root; function onFineChanged() { probe.px = []; probe.done = ""; Qt.callLater(probe.fetch) } }
                Connections { target: root; function onColourChanged() { cover.requestPaint() } function onDarkChanged() { cover.requestPaint() } function onRoundChanged() { Qt.callLater(cover.requestPaint) } function onAccentChanged() { cover.requestPaint() } }
                onPaint: {
                    var c = getContext("2d"), n = root.coverDots, q = width / n, a = probe.px, cr = n * (root.round ? 0.5 : 0.07); c.reset()
                    if (a.length === n * n) {
                        var lo = 255, hi = 0, lum = a.map(v => { var l = 0.3 * v[0] + 0.59 * v[1] + 0.11 * v[2]; lo = Math.min(lo, l); hi = Math.max(hi, l); return l })
                        for (var i = 0; i < a.length; i++) {
                            var x = i % n, y = Math.floor(i / n)
                            var ex = Math.max(cr - x - 0.5, x + 0.5 - (n - cr), 0), ey = Math.max(cr - y - 0.5, y + 0.5 - (n - cr), 0)
                            if (ex * ex + ey * ey > cr * cr) continue       // rounded corners
                            var b = (lum[i] - lo) / Math.max(1, hi - lo)
                            c.fillStyle = root.colour ? Qt.rgba(a[i][0] / 255, a[i][1] / 255, a[i][2] / 255, 1) : Qt.rgba(look.ink.r, look.ink.g, look.ink.b, 0.1 + 0.9 * (root.dark ? b : 1 - b))
                            c.beginPath(); c.arc((x + 0.5) * q, (y + 0.5) * q, q * (root.colour ? 0.47 : 0.2 + 0.28 * (root.dark ? b : 1 - b)), 0, 6.2832); c.fill()
                        }
                    } else {
                        var K = root.k, p = view.p / K, edge = Math.floor((root.artN - 11) / 2), half = root.artN * K / 2, note = ["....#######", "....#######", "....#.....#", "....#.....#", "....#.....#", "....#.....#", ".####..####", "#####.#####", "#####.#####", ".###...###."]
                        for (var gy = 0; gy < root.artN * K; gy++) for (var gx = 0; gx < root.artN * K; gx++) {
                            if (root.round && Math.hypot(gx + 0.5 - half, gy + 0.5 - half) > half) continue
                            var ny = Math.floor(gy / K) - edge, nx = Math.floor(gx / K) - edge
                            var on = ny >= 0 && ny < 10 && nx >= 0 && nx < 11 && note[ny][nx] === "#"
                            c.fillStyle = on ? root.accent : look.gridInk; c.beginPath(); c.arc((gx + 0.5) * p, (gy + 0.5) * p, p * (on ? 0.42 : 0.38), 0, 6.2832); c.fill()
                        }
                    }
                }
            }
            // round: the ring, and what shows while you point at the board
            Repeater {
                model: root.round ? DotFont.ring : 0
                Rectangle {
                    required property var modelData
                    readonly property real q: view.p / 2
                    readonly property real part: root.length > 0 ? Math.min(1, root.pos / root.length) : 0
                    x: (modelData[0] + 0.08) * q; y: (modelData[1] + 0.08) * q
                    width: q * 0.84; height: width; radius: width / 2
                    color: modelData[2] < part && modelData[2] > part - 0.012 ? Kirigami.Theme.highlightColor : look.ink
                    opacity: modelData[2] < part ? 1 : 0.15
                }
            }
            HoverHandler { id: hov; enabled: root.round }
            readonly property bool pointed: hov.hovered || prev.containsMouse || play.containsMouse || next.containsMouse
            property bool over: false
            onPointedChanged: if (pointed) { away.stop(); over = true } else away.restart()
            Timer { id: away; interval: 200; onTriggered: board.over = false }
            readonly property bool words: !root.round || over        // the title and the buttons are showing
            Rectangle {
                visible: root.round && board.over
                x: cover.x; y: cover.y; width: cover.width; height: width; radius: width / 2
                color: look.dark ? Qt.rgba(0.047, 0.047, 0.047, 0.8) : Qt.rgba(0.89, 0.88, 0.86, 0.85)
            }
            Marquee { visible: board.words; x: view.p * (root.round ? 6.5 : root.col0); y: view.p * (root.round ? 7.5 : 1.8); width: view.p * (root.round ? 18 : root.span); text: root.track || (root.round ? "No music" : "Nothing playing"); color: root.track ? look.ink : look.dim; font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pixelSize: view.p * (root.round ? 2.6 : 3.9) }
            Marquee { visible: board.words; x: view.p * (root.round ? 6.5 : root.col0); y: view.p * (root.round ? 20.5 : 6.9); width: view.p * (root.round ? 18 : root.span); text: root.artist; color: look.dim; font.family: "Space Mono"; font.pixelSize: view.p * 2.1 }
            Row {
                visible: board.words
                x: root.round ? (board.width - width) / 2 : view.p * root.col0 - 6; y: view.p * 15.5 - height / 2
                spacing: view.p * 0.3
                Glyph { id: prev; pitch: view.p * 0.6; enabled: root.player?.canGoPrevious ?? false; onClicked: root.player.Previous()
                    rows7: ["#.....#", "#...###", "#..####", "#.#####", "#..####", "#...###", "#.....#"] }
                Glyph { id: play; pitch: view.p * 0.6; enabled: root.track !== ""; tint: Kirigami.Theme.highlightColor; onClicked: root.player.PlayPause()
                    rows7: root.playing ? ["##...##", "##...##", "##...##", "##...##", "##...##", "##...##", "##...##"] : ["##.....", "####...", "######.", "#######", "######.", "####...", "##....."] }
                Glyph { id: next; pitch: view.p * 0.6; enabled: root.player?.canGoNext ?? false; onClicked: root.player.Next()
                    rows7: ["#.....#", "###...#", "####..#", "#####.#", "####..#", "###...#", "#.....#"] }
            }
            Row {    // level meter
                visible: !root.round
                x: view.p * (root.cols - 9); y: view.p * 13
                Repeater {
                    model: 7
                    Item {
                        id: bar
                        required property int index
                        width: view.p; height: view.p * 5
                        Repeater {
                            model: 5 * root.k * root.k
                            Rectangle {
                                required property int index
                                readonly property real q: view.p / root.k
                                readonly property int row: Math.floor(index / root.k)
                                readonly property int peak: (5 - (root.playing ? root.levels[bar.index] : 1)) * root.k
                                x: (index % root.k) * q + q * 0.08; y: row * q + q * 0.08
                                width: q * 0.84; height: width; radius: width / 2
                                color: row === peak && root.playing ? Kirigami.Theme.highlightColor : look.ink
                                opacity: row >= peak ? (root.playing ? 1 : 0.4) : 0.07
                            }
                        }
                    }
                }
            }
            Text { visible: !root.round; x: view.p * root.col0; y: view.p * 23.4 - height / 2; text: root.track ? root.fmt(root.pos) : ""; color: look.dim; font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pixelSize: view.p * 2.4 }
            Text { visible: !root.round; x: view.p * (root.cols - 2) - width; y: view.p * 23.4 - height / 2; text: root.length > 0 ? root.fmt(root.length) : ""; color: look.dim; font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pixelSize: view.p * 2.4 }
            Item {    // progress, click to seek
                id: prog
                visible: !root.round
                x: view.p * root.col0; y: view.p * 27; width: view.p * root.span; height: view.p
                readonly property int n: Math.max(0, root.span) * root.k
                readonly property int lit: root.length > 0 ? Math.max(1, Math.round(Math.min(1, root.pos / root.length) * n)) : 0
                Repeater {
                    model: prog.n * root.k
                    Rectangle {
                        required property int index
                        readonly property real q: view.p / root.k
                        readonly property int col: index % prog.n
                        x: col * q + q * 0.08; y: Math.floor(index / prog.n) * q + q * 0.08
                        width: q * 0.84; height: width; radius: width / 2
                        color: col === prog.lit - 1 ? Kirigami.Theme.highlightColor : look.ink
                        opacity: col < prog.lit ? 1 : 0.12
                    }
                }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -5
                    enabled: (root.player?.canSeek ?? false) && root.length > 0
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: m => { var v = Math.max(0, Math.min(1, (m.x - 5) / (width - 10))) * root.length; root.player.position = v; root.pos = v }
                }
            }
        }
    }
}
