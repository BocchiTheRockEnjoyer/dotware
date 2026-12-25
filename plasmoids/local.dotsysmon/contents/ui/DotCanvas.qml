import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
// What the dot pictures here share: the colours, "Dense dots" (four finer ones for each) and drawing one dot
Canvas {
    id: cv
    readonly property int k: Plasmoid.configuration.dense === true ? 2 : 1
    readonly property color ink: Kirigami.Theme.textColor
    readonly property color accent: Kirigami.Theme.highlightColor
    onKChanged: requestPaint(); onInkChanged: requestPaint(); onAccentChanged: requestPaint(); onVisibleChanged: requestPaint()
    onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
    // a dot in the middle of a cell this size
    function dot(c, x, y, size, colour, alpha) {
        c.fillStyle = colour; c.globalAlpha = alpha
        for (var a = 0; a < k; a++) for (var b = 0; b < k; b++) {
            c.beginPath(); c.arc(x + ((a + 0.5) / k - 0.5) * size, y + ((b + 0.5) / k - 0.5) * size, size * 0.4 / k, 0, 6.2832); c.fill()
        }
    }
}
