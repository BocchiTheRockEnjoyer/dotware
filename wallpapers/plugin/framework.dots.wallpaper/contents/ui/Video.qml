import QtQuick
import QtQuick.Window

// My video, or a web page: as it is or redrawn as dots (sources/wallpaper/film.frag) or letters (letters.frag)
Item {
    id: v
    property bool web: false             // a web page (Web.qml), not a video (FadePlayer.qml)
    property string page: ""
    property int options: 0
    property point pointer: Qt.point(-1, -1)
    property bool held: false
    property bool online: false
    property int fps: 30
    property bool slow: false
    property bool songs: false
    property bool hearing: false
    property bool mayHear: true
    readonly property int cost: web && film.item ? film.item.cost : -1
    readonly property bool blank: web && !!film.item && film.item.blank
    readonly property bool seen: web && !!film.item && film.item.seen
    readonly property bool endless: !!film.item && !!film.item.endless
    readonly property bool still: !!film.item && !!film.item.still
    property string move: "still"        // a still picture in dots can move: "ripple" or "music" (Alive.qml)
    readonly property bool alive: dotted && still && (move === "ripple" || move === "music")
    property int moveFps: 20
    property bool heard: false           // the music, for that
    property real loud: 0
    property real bass: 0
    function beat(strength) { if (alive_.item) alive_.item.beat(strength) }
    readonly property bool ready: !!film.item && film.item.ready      // there's a picture (for the change from another one)
    readonly property bool trying: web && !!film.item && film.item.trying
    property url file
    property bool playing: false
    property bool sound: false
    property real volume: 0.5            // 0..1, as on the slider
    property bool level: false           // same loudness (videos)
    property bool hushed: false          // playing, but not to be heard
    property real rate: 1
    property int from: 0                 // a video: the part that plays, in ms
    property int to: 0
    readonly property bool failed: film.status === Loader.Error || !!(film.item && film.item.failed)
    function retry() { if (film.item) film.item.retry() }
    signal coloured(string list)         // a page's main colours (Web.qml)
    signal ending()                      // the video is about to end (FadePlayer.qml)
    property string fit: "fill"          // fill (cropped), fit (all of it, bars around), stretch
    property string keep: "middle"       // filling: the part that's kept (middle, top, bottom, left, right)
    property bool dotted: false
    property bool letters: false         // dotted, with letters in place of the dots (Letters.qml)
    property bool own: false             // the dots take the video's own colours, not the accent
    property color accent: "#f3531a"
    property color hotColor: "#ff8f57"
    property color background: "#090909"
    property real lightness: 0
    property real gain: 1                // brightness, 1 as it is
    property real contrast: 1
    property real saturation: 1
    property real warmth: 0              // -1 .. 1
    property real blur: 0                // 0 .. 1
    Behavior on contrast { NumberAnimation { duration: 250 } }
    Behavior on saturation { NumberAnimation { duration: 250 } }
    Behavior on warmth { NumberAnimation { duration: 250 } }
    Behavior on blur { NumberAnimation { duration: 250 } }
    readonly property real soft: 0.02 * blur      // the blur's sigma, of the screen's height
    property int across: 224             // dots across the screen, or letters
    readonly property real pitch: Math.max(3, Math.round(width * dpr / across))      // pixels per dot
    // a letter's: a whole number, and never too small to read as one
    readonly property size cell: { var w = Math.max(6, Math.round(width * dpr / across)); return letters ? Qt.size(w, Math.round(w * 1.75)) : Qt.size(pitch, pitch) }
    readonly property int gw: Math.ceil(width * dpr / pitch)
    readonly property int gh: Math.ceil(height * dpr / pitch)
    property Item over: null             // what lies over the dots (Over.qml), or nothing
    readonly property alias picture: small
    property bool quiet: false           // lyrics are showing: a little darker, so they read clearly
    readonly property real dpr: Screen.devicePixelRatio || 1

    Rectangle { anchors.fill: parent; color: v.dotted ? v.background : "black" }
    Loader {
        id: film
        anchors.fill: parent
        source: v.web ? "Web.qml" : "FadePlayer.qml"
        onLoaded: {
            item.shouldPlay = Qt.binding(() => v.playing)
            item.sound = Qt.binding(() => v.sound)
            item.volume = Qt.binding(() => v.volume * v.volume)      // (ears: half way sounds about half as loud)
            item.hushed = Qt.binding(() => v.hushed)
            if (v.web) {
                item.coloured.connect(v.coloured)
                item.online = Qt.binding(() => v.online)
                item.fps = Qt.binding(() => v.fps)
                item.slow = Qt.binding(() => v.slow); item.songs = Qt.binding(() => v.songs)
                item.hearing = Qt.binding(() => v.hearing); item.mayHear = Qt.binding(() => v.mayHear)
                item.held = Qt.binding(() => v.held); item.options = Qt.binding(() => v.options); item.pointer = Qt.binding(() => v.pointer); item.page = Qt.binding(() => v.page)
            } else {
                item.ending.connect(v.ending)
                item.rate = Qt.binding(() => v.rate)
                item.level = Qt.binding(() => v.level)
                item.from = Qt.binding(() => v.from); item.to = Qt.binding(() => v.to)      // (before the file)
                item.file = Qt.binding(() => v.file)
                item.fit = Qt.binding(() => v.fit); item.keep = Qt.binding(() => v.keep)
                // bars: the background's colour; for dots, whatever draws as unlit ones
                item.bars = Qt.binding(() => v.dotted ? Qt.rgba(v.lightness, v.lightness, v.lightness, 1) : v.background)
            }
        }
    }
    Loader {
        anchors.fill: parent
        active: !v.dotted && (v.contrast !== 1 || v.saturation !== 1 || v.warmth !== 0 || v.blur > 0 || v.gain > 1)
        source: "Colour.qml"
        onLoaded: {
            item.dpr = Qt.binding(() => v.dpr); item.gain = Qt.binding(() => Math.max(1, v.gain))
            item.contrast = Qt.binding(() => v.contrast); item.saturation = Qt.binding(() => v.saturation)
            item.warmth = Qt.binding(() => v.warmth); item.soft = Qt.binding(() => v.soft)
            item.film = film
        }
    }
    // four by four samples a dot or letter, averaged on the graphics card (the third mipmap)
    ShaderEffectSource {
        id: small
        sourceItem: v.dotted ? film : null
        hideSource: v.dotted; live: true; visible: false; mipmap: true; smooth: true
        textureSize: Qt.size(Math.ceil(v.width * v.dpr / v.cell.width) * 4, Math.ceil(v.height * v.dpr / v.cell.height) * 4)
    }
    ShaderEffect {
        id: dots
        anchors.fill: parent
        visible: v.dotted && !v.letters && !alive_.item
        property var film: small
        property size res: Qt.size(width * v.dpr, height * v.dpr)
        property real pitch: v.pitch
        readonly property size cell: v.cell
        property real gain: 2.6 * v.gain
        property real own: v.own ? 1 : 0
        property real lightness: v.lightness
        property color col: v.accent
        property color hot: v.hotColor
        property color bg: v.background
        property real contrast: v.contrast
        property real saturation: v.saturation
        property real warmth: v.warmth
        property real soft: v.soft
        property var over: v.over || small
        property size overGrid: Qt.size(v.gw, v.gh)
        fragmentShader: Qt.resolvedUrl(v.over ? "../shaders/film-over.frag.qsb" : "../shaders/film.frag.qsb")
    }
    Loader {
        id: letters_
        anchors.fill: parent
        active: v.dotted && v.letters; visible: !alive_.item
        Component.onCompleted: setSource("Letters.qml", { look: dots })
    }
    Loader {
        id: alive_
        anchors.fill: parent
        active: v.alive
        Component.onCompleted: setSource("Alive.qml", { look: dots })
        onLoaded: {
            item.shapes = Qt.binding(() => letters_.item ? letters_.item.shapes : null)
            item.kind = Qt.binding(() => v.move); item.playing = Qt.binding(() => v.playing)
            item.fps = Qt.binding(() => v.moveFps); item.speed = Qt.binding(() => v.rate)
            item.heard = Qt.binding(() => v.heard); item.level = Qt.binding(() => v.loud); item.bass = Qt.binding(() => v.bass)
        }
    }
    Rectangle {
        anchors.fill: parent; color: v.dotted ? v.background : "black"; visible: opacity > 0
        opacity: 1 - (v.dotted ? 1 : Math.min(1, v.gain)) * (v.quiet ? v.dotted ? 0.8 : 0.65 : 1)
        Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutSine } }
    }
}
