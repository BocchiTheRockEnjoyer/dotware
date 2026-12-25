import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC
import org.kde.kirigami as Kirigami
// The top of a tab, in the chosen layout: the time, its picture, and the two buttons.
//   candle, hourglass   the picture with the time and buttons beside it
//   dial                a ring with the time inside
//   big                 the time across the pop-up over a thin line
//   small               the time and a round button
Loader {
    id: face
    property string look: "candle"
    property string time: ""
    property string tenths: ""          // the stopwatch's last digit
    property string title: ""           // Work, Break, what the timer is for
    property string note: ""            // until 6:58, paused
    property real share: 1
    property bool running: false
    property bool active: false
    property bool moving: false
    property string second: "Reset"
    signal pressed()
    signal secondPressed()
    readonly property string action: running ? "Pause" : active ? "Resume" : "Start"
    sourceComponent: look === "dial" ? dial : look === "big" ? big : look === "small" ? small : side

    // The time in dots, as large as fits in its room. Measured with zeros, so it doesn't change size from second to second.
    component Time: Row {
        id: t
        property real room: 100
        property real size: 40
        readonly property real px: Math.min(size, size * room / Math.max(1, m.advanceWidth))
        TextMetrics { id: m; font.family: "FD Dots"; font.pixelSize: t.size; text: (face.time + (face.tenths ? "00" : "")).replace(/[0-9]/g, "0") }
        Text { id: main; text: face.time; font.family: "FD Dots"; font.pixelSize: t.px; color: Kirigami.Theme.textColor }
        Item {
            visible: face.tenths !== ""; width: t.px * 0.3; height: main.height
            Rectangle { width: t.px * 0.125; height: width; radius: width / 2; color: Kirigami.Theme.textColor; anchors.horizontalCenter: parent.horizontalCenter; y: main.baselineOffset - height }
        }
        Text { visible: face.tenths !== ""; text: face.tenths; font: main.font; color: Kirigami.Theme.textColor; opacity: 0.55 }
    }
    component Note: PC.Label { opacity: 0.6; elide: Text.ElideRight; textFormat: Text.PlainText; font: Kirigami.Theme.smallFont }
    component Main: DotButton { text: face.action; main: !face.running; onClicked: face.pressed() }
    component Second: DotButton { text: face.second; onClicked: face.secondPressed() }
    // Start across the whole row; the second button joins it once there's something to reset
    component Buttons: RowLayout {
        spacing: 8
        Main { Layout.fillWidth: true }
        Second { visible: face.active }
    }

    Component {
        id: side
        RowLayout {
            spacing: 12
            Item {
                implicitWidth: 131; implicitHeight: art.implicitHeight
                TimePicture { id: art; anchors.centerIn: parent; look: face.look; share: face.share; running: face.running; moving: face.moving }
            }
            ColumnLayout {
                Layout.fillWidth: true; Layout.preferredWidth: 100
                spacing: 2
                Time { room: 119; size: 38; Layout.alignment: Qt.AlignHCenter }
                Note { text: face.title; font: Kirigami.Theme.defaultFont; Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: 119 }
                Note { text: face.note || " "; Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: 119 }
                Main { Layout.fillWidth: true; Layout.topMargin: 6 }
                Second { Layout.fillWidth: true; Layout.topMargin: 4; implicitHeight: 28; opacity: face.active ? 1 : 0; enabled: face.active }
            }
        }
    }
    Component {
        id: dial
        ColumnLayout {
            spacing: 12
            TimePicture {
                Layout.alignment: Qt.AlignHCenter
                look: "dial"; share: face.share; running: face.running
                Time { id: inner; anchors.centerIn: parent; room: 108; size: 36 }
                Note { text: face.note; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: inner.top; width: Math.min(implicitWidth, 100) }
                Note { text: face.title; anchors.horizontalCenter: parent.horizontalCenter; anchors.top: inner.bottom; width: Math.min(implicitWidth, 96) }
            }
            Buttons { Layout.fillWidth: true }
        }
    }
    Component {
        id: big
        ColumnLayout {
            spacing: 8
            Item {
                Layout.fillWidth: true; implicitHeight: 84
                Time { anchors.centerIn: parent; room: face.width; size: 78 }
            }
            DotBar { cols: 44; rows: 2; pitch: 6; value: face.share; Layout.alignment: Qt.AlignHCenter }
            RowLayout {
                Note { text: face.title; Layout.fillWidth: true }
                Note { text: face.note }
            }
            Buttons { Layout.fillWidth: true }
        }
    }
    Component {
        id: small
        ColumnLayout {
            spacing: 10
            RowLayout {
                spacing: 8
                ColumnLayout {
                    Layout.fillWidth: true; Layout.preferredWidth: 100
                    spacing: 0
                    Item { implicitHeight: 42; Layout.fillWidth: true; Time { anchors.verticalCenter: parent.verticalCenter; room: 134; size: 40 } }
                    RowLayout {
                        spacing: 0
                        Note { text: face.title; Layout.fillWidth: true; Layout.maximumWidth: implicitWidth }
                        Note { text: face.note ? " \u00b7 " + face.note : "" }
                    }
                }
                Second { visible: face.active; implicitWidth: 56; implicitHeight: 32 }
                Main {
                    implicitWidth: 50; implicitHeight: 50
                    glyph: face.running ? ["...........", "..##...##..", "..##...##..", "..##...##..", "..##...##..", "..##...##..", "..##...##..", "..##...##..", "..##...##..", "..##...##..", "..........."]
                                        : ["..##.......", "..###......", "..####.....", "..#####....", "..######...", "..#######..", "..######...", "..#####....", "..####.....", "..###......", "..##......."]
                }
            }
            DotBar { cols: 44; rows: 1; pitch: 6; value: face.share; Layout.alignment: Qt.AlignHCenter }
        }
    }
}
