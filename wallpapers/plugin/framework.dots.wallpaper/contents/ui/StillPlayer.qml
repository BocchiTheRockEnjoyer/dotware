import QtQuick
import QtQuick.Window

// A still picture, with VideoPlayer.qml's properties. Drawn once, so it costs nothing afterwards.
Item {
    id: root
    property url file
    property string fit: "fill"
    property string keep: "middle"
    property color bars: "black"
    // (nothing in it plays)
    property real rate: 1
    property bool shouldPlay: false
    property bool sound: false
    property real volume: 0
    property bool level: false
    property bool hushed: false
    property int from: 0
    property int to: 0
    readonly property bool firstFrame: picture.status !== Image.Ready
    readonly property bool loading: picture.status === Image.Loading
    readonly property bool failed: picture.status === Image.Error || picture.status === Image.Ready && picture.implicitWidth <= 0
    readonly property bool endless: true
    readonly property bool still: true
    signal ending()                      // never

    clip: true
    Rectangle { anchors.fill: parent; color: root.bars }      // also behind see-through parts
    Image {
        id: picture
        anchors.fill: parent
        source: root.file
        cache: false; asynchronous: true; autoTransform: true; mipmap: true; retainWhileLoading: true
        // no more of a big photo than the screen can show (Qt keeps its shape, and never makes a small one larger)
        sourceSize: Qt.size(Math.ceil(Screen.width * Screen.devicePixelRatio), Math.ceil(Screen.height * Screen.devicePixelRatio))
        fillMode: root.fit === "fit" ? Image.PreserveAspectFit : root.fit === "stretch" ? Image.Stretch : Image.PreserveAspectCrop
        horizontalAlignment: root.fit !== "fill" ? Image.AlignHCenter : root.keep === "left" ? Image.AlignLeft : root.keep === "right" ? Image.AlignRight : Image.AlignHCenter
        verticalAlignment: root.fit !== "fill" ? Image.AlignVCenter : root.keep === "top" ? Image.AlignTop : root.keep === "bottom" ? Image.AlignBottom : Image.AlignVCenter
    }
}
