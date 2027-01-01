import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

// The scroll bar: a slim handle and no line beside it. It's there only when there's more to see, and it takes no room of its
// own, so nothing moves when it comes. What scrolls keeps `width` free at its right, or reaches that far into the space beside it.
T.ScrollBar {
    id: bar
    implicitWidth: 12; implicitHeight: 12
    leftPadding: 4; rightPadding: 3; topPadding: 3; bottomPadding: 3
    minimumSize: height > 0 ? Math.min(1, 30 / height) : 0
    visible: size > 0 && size < 1
    contentItem: Rectangle {
        radius: width / 2; color: Kirigami.Theme.textColor
        opacity: bar.pressed ? 0.6 : bar.hovered ? 0.45 : 0.28
    }
}
