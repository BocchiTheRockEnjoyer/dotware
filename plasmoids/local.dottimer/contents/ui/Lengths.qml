import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
// The row of lengths: one is chosen, and the others fade and can't be pressed while the time runs
Rectangle {
    id: seg
    property var names: []
    property int current: -1
    property bool locked: false
    property var off: []                // ones that can't be pressed now
    signal picked(int index)
    implicitHeight: 30; radius: 9
    color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
    RowLayout {
        anchors.fill: parent; anchors.margins: 2; spacing: 2
        Repeater {
            model: seg.names
            T.AbstractButton {
                id: one
                required property int index
                required property string modelData
                readonly property bool on: index === seg.current
                Layout.fillWidth: true; Layout.fillHeight: true
                Layout.preferredWidth: 10
                enabled: !seg.locked && seg.off.indexOf(index) < 0
                hoverEnabled: true
                text: modelData
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                onClicked: seg.picked(index)
                background: Rectangle {
                    radius: 7
                    color: Qt.alpha(Kirigami.Theme.textColor, one.on ? 0.16 : one.hovered ? 0.08 : 0)
                    border.width: one.visualFocus ? 2 : 0; border.color: Kirigami.Theme.highlightColor
                }
                contentItem: Text {
                    text: one.text; color: Kirigami.Theme.textColor; font: Kirigami.Theme.defaultFont
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    opacity: one.on ? 1 : one.enabled ? 0.65 : 0.35
                }
            }
        }
    }
}
