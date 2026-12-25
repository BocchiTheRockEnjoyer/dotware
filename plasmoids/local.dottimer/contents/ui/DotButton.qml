import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
// A button of the timer's pop-up: the main one is filled with the accent colour, the rest are quiet
T.AbstractButton {
    id: b
    property bool main: false
    property var glyph: null            // an 11x11 dot picture instead of the text
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property color ink: !main ? Kirigami.Theme.textColor : 0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b > 0.45 ? "#1a0800" : "#ffffff"
    implicitWidth: 68; implicitHeight: 36
    opacity: enabled ? 1 : 0.4
    hoverEnabled: true
    Accessible.name: text
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
        radius: b.glyph ? height / 2 : 10
        color: b.main ? b.accent : Qt.alpha(Kirigami.Theme.textColor, b.down ? 0.2 : b.hovered ? 0.15 : 0.08)
        border.width: b.visualFocus ? 2 : 0; border.color: Kirigami.Theme.textColor
        Rectangle { anchors.fill: parent; radius: parent.radius; visible: b.main && (b.hovered || b.down); color: b.down ? "#000000" : "#ffffff"; opacity: 0.12 }
    }
    contentItem: Item {
        Text { visible: !b.glyph; anchors.centerIn: parent; text: b.text; color: b.ink; font: Kirigami.Theme.defaultFont }
        DotIcon { visible: !!b.glyph; anchors.centerIn: parent; rows: b.glyph || []; color: b.ink }
    }
}
