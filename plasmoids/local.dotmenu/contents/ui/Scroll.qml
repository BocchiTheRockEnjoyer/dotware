import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC

// Something taller than its place, with a thin scroll bar. Its rows get `inner` to be as wide as.
Flickable {
    id: flick
    readonly property real inner: width - 10
    property bool bar: true
    property alias gap: col.spacing
    default property alias column: col.data
    contentWidth: width; contentHeight: col.height
    clip: true; boundsBehavior: Flickable.StopAtBounds
    // brings an item into view (the arrow keys use it)
    function show(item) {
        var y = item.mapToItem(col, 0, 0).y
        if (y < contentY) contentY = Math.max(0, y - 8); else if (y + item.height > contentY + height) contentY = Math.min(contentHeight - height, y + item.height - height + 8)
    }
    Column { id: col; width: flick.width; spacing: 6 }
    PC.ScrollBar.vertical: PC.ScrollBar { policy: flick.bar && flick.contentHeight > flick.height ? PC.ScrollBar.AsNeeded : PC.ScrollBar.AlwaysOff }
}
