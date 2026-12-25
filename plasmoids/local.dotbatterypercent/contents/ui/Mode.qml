import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
// One of the pop-up's quick buttons: a dot picture over its name, filled with the accent colour while it's on
T.AbstractButton {
    id: b
    property var glyph: []
    property bool on: false
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property color ink: !on ? Kirigami.Theme.textColor : 0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b > 0.45 ? "#1a0800" : "#ffffff"
    implicitHeight: 52
    hoverEnabled: true
    Accessible.role: Accessible.CheckBox; Accessible.name: text; Accessible.checked: on
    Keys.onReturnPressed: clicked()
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
        radius: 10
        color: b.on ? b.accent : Qt.alpha(Kirigami.Theme.textColor, b.down ? 0.18 : b.hovered ? 0.12 : 0.06)
        border.width: b.visualFocus ? 2 : 0; border.color: Kirigami.Theme.textColor
        Behavior on color { ColorAnimation { duration: 120 } }
    }
    contentItem: Item {
        DotIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 8; rows: b.glyph; color: b.ink; pitch: 1.9 }
        Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 } text: b.text; font: Kirigami.Theme.smallFont; color: b.ink; opacity: b.on ? 1 : 0.65 }
    }
}
