// A full-screen cover while the accent colour changes: KDE repaints every app and widget a few times on the way, which
// looks like stutter. A dithered comet of dots circles like a loading wheel, in the new colour, until the change is done.
// framework-dots-settings starts it with two arguments: a file that exists while the change runs, and the new colour.
import QtQuick
import QtQuick.Window
import org.kde.plasma.plasma5support as P5Support

Window {
    id: win
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    visibility: Window.FullScreen
    color: "transparent"
    title: "Changing the accent colour"

    readonly property var args: Qt.application.arguments
    readonly property string busy: args.length >= 2 ? args[args.length - 2] : ""
    readonly property string choice: args.length >= 1 ? args[args.length - 1] : ""
    readonly property var presets: ({ orange: "#f3531a", reset: "#f3531a", red: "#ff3b3b", pink: "#ff4fa3", purple: "#a970ff", blue: "#4c8dff",
                                      cyan: "#22d3ee", green: "#39d353", lime: "#39ff14", yellow: "#ffd60a", white: "#f2f2f2" })
    readonly property color accent: /^#[0-9a-fA-F]{6}$/.test(choice) ? choice : (presets[choice] || "#f2f2f2")
    property real t: 0
    property bool leaving: false

    Component.onCompleted: { Qt.application.domain = "dots.framework"; visible = true }

    Rectangle {
        id: shade
        anchors.fill: parent
        color: "#0b0b0b"
        opacity: 0
        Component.onCompleted: opacity = 0.9
        Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    }

    // the wheel, as dither: a comet of dots circles a faint dotted track (shader: sources/settings/loading.frag)
    Item {
        id: wheel
        anchors.centerIn: parent
        width: 160; height: 160
        opacity: shade.opacity / 0.9
    }
    ShaderEffect {
        anchors.fill: parent
        opacity: wheel.opacity
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property color color: win.accent
        readonly property real time: win.t
        readonly property real cell: 5
        readonly property real radius: 58
        fragmentShader: Qt.resolvedUrl("loading.frag.qsb")
    }
    Text {
        anchors { top: wheel.bottom; topMargin: 28; horizontalCenter: parent.horizontalCenter }
        opacity: wheel.opacity
        text: "Changing the accent colour"
        color: "#e8e8e8"; font.family: "Space Mono"; font.pixelSize: 16; font.letterSpacing: 1
    }
    Text {
        anchors { top: wheel.bottom; topMargin: 56; horizontalCenter: parent.horizontalCenter }
        opacity: wheel.opacity * 0.5
        text: "A few seconds while everything is recoloured"
        color: "#e8e8e8"; font.family: "Space Mono"; font.pixelSize: 12
    }

    Timer { interval: 16; repeat: true; running: true; onTriggered: win.t += 0.016 }

    // gone when the change is done (or after a minute, whatever happens)
    P5Support.DataSource {
        engine: "executable"; interval: 300
        connectedSources: win.busy ? ["test -e '" + win.busy.replace(/'/g, "") + "' && echo y || echo n"] : []
        onNewData: (s, d) => { if (String(d.stdout).trim() === "n") win.leave() }
    }
    Timer { interval: 60000; running: true; onTriggered: win.leave() }
    function leave() { if (leaving) return; leaving = true; shade.opacity = 0; bye.start() }
    Timer { id: bye; interval: 350; onTriggered: Qt.quit() }
}
