import QtQuick

// A moving picture (GIF or WebP) over and over, with VideoPlayer.qml's properties. Qt Quick plays it, so it needs no Qt
// Multimedia. Only the frame showing is held (all of them can be gigabytes), and paused it costs nothing.
Item {
    id: root
    property url file
    property real rate: 1
    property bool shouldPlay: false
    property string fit: "fill"
    property string keep: "middle"
    property color bars: "black"
    // (it has no sound, and plays all of itself)
    property bool sound: false
    property real volume: 0
    property bool level: false
    property bool hushed: false
    property int from: 0
    property int to: 0
    property bool firstFrame: true
    readonly property bool loading: picture.status === AnimatedImage.Loading
    // (some damaged files count as loaded, with nothing in them)
    readonly property bool failed: picture.status === AnimatedImage.Error || picture.status === AnimatedImage.Ready && picture.implicitWidth <= 0
    signal ending()                      // its last frame is up (for shuffle)
    property bool endless: false      // a still one, after all
    readonly property bool still: endless
    // Qt shows a WebP's frames without a delay as fast as it can, using a whole processor core in Plasma's own thread:
    // those are stepped through here, ten a second, as web browsers play them
    property bool rushed: false
    property int shown: 0
    onFileChanged: { rushed = false; endless = false }
    Timer {
        interval: 500; repeat: true; running: root.shouldPlay && !root.rushed && !root.endless
        onRunningChanged: root.shown = 0
        onTriggered: { root.rushed = root.shown > 70 * Math.max(1, root.rate); root.shown = 0 }
    }
    Timer {
        interval: 100 / Math.max(root.rate, 0.01); repeat: true; running: root.shouldPlay && root.rushed
        onTriggered: picture.currentFrame = (picture.currentFrame + 1) % picture.frameCount
    }

    clip: true
    Rectangle { anchors.fill: parent; color: root.bars }      // also behind see-through parts
    AnimatedImage {
        id: picture
        anchors.fill: parent
        source: root.file
        cache: false; asynchronous: true; mipmap: root.endless
        speed: Math.max(root.rate, 0.01)
        paused: root.rushed || !root.shouldPlay && !root.firstFrame
        fillMode: root.fit === "fit" ? Image.PreserveAspectFit : root.fit === "stretch" ? Image.Stretch : Image.PreserveAspectCrop
        horizontalAlignment: root.fit !== "fill" ? Image.AlignHCenter : root.keep === "left" ? Image.AlignLeft : root.keep === "right" ? Image.AlignRight : Image.AlignHCenter
        verticalAlignment: root.fit !== "fill" ? Image.AlignVCenter : root.keep === "top" ? Image.AlignTop : root.keep === "bottom" ? Image.AlignBottom : Image.AlignVCenter
        onStatusChanged: if (status === AnimatedImage.Ready) { root.endless = frameCount === 1; root.firstFrame = false }
        Component.onCompleted: if (status === AnimatedImage.Ready) { root.endless = frameCount === 1; root.firstFrame = false }
        onCurrentFrameChanged: { root.shown++; if (frameCount > 1 && currentFrame === frameCount - 1) root.ending() }
        // a file that says to play once, or so many times, starts again
        onPlayingChanged: if (!playing) Qt.callLater(again)
        function again() { if (!playing && !root.endless && status === AnimatedImage.Ready && implicitWidth > 0) playing = true }
    }
}
