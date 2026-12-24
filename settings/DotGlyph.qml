import QtQuick
import org.kde.kirigami as Kirigami

// An icon drawn in dots, like the rest of the theme: rows of "#" (lit) and "." (unlit)
Item {
    id: dg
    property var rows: []
    property color color: Kirigami.Theme.textColor
    property real dot: 2.2
    // from one dot to the next, in whole screen pixels: otherwise some gaps come out wider than others
    readonly property real pitch: Math.round(dot * 1.2 * Screen.devicePixelRatio) / Screen.devicePixelRatio
    readonly property int n: rows.length
    readonly property int m: n ? rows[0].length : 0
    implicitWidth: m * pitch; implicitHeight: n * pitch
    Repeater {
        model: dg.n * dg.m
        Rectangle {
            required property int index
            readonly property int cx: index % dg.m
            readonly property int cy: Math.floor(index / dg.m)
            visible: dg.rows[cy].charAt(cx) === "#"
            width: dg.dot; height: dg.dot; radius: dg.dot / 2; color: dg.color
            x: cx * dg.pitch; y: cy * dg.pitch
        }
    }
}
