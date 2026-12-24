import QtQuick
import org.kde.kirigami as Kirigami

// A line a day: the weather, the chance of rain when it's worth knowing, and its low to high along the week's whole range
Column {
    id: week
    required property var r                 // the clock (main.qml)
    readonly property real low: Math.min(...r.days.map(d => d.lo))
    readonly property real high: Math.max(...r.days.map(d => d.hi))
    readonly property int tempWidth: r.both ? 48 : 30
    Repeater {
        model: week.r.days
        Row {
            id: line
            required property var modelData
            required property int index
            height: 28; spacing: 8
            component Cell: Text { anchors.verticalCenter: parent.verticalCenter; color: Kirigami.Theme.textColor; font: Kirigami.Theme.smallFont }
            Cell { width: 44; elide: Text.ElideRight; text: line.index ? Qt.formatDate(new Date(line.modelData.d + "T12:00:00"), "ddd") : "Today" }
            DotIcon { anchors.verticalCenter: parent.verticalCenter; rows: week.r.icons[week.r.kind(line.modelData.c, 1)] }
            Cell { width: 34; horizontalAlignment: Text.AlignRight; color: week.r.rainBlue; text: (line.modelData.p ?? 0) >= 20 ? line.modelData.p + "%" : "" }
            Cell { width: week.tempWidth; horizontalAlignment: Text.AlignRight; opacity: 0.6; text: week.r.degrees(line.modelData.lo) }
            DotFace {
                anchors.verticalCenter: parent.verticalCenter
                cols: week.r.both ? 33 : 42; rows: 2
                dep: [line.modelData, week.low, week.high, cols, k]
                draw: put => {
                    var last = cols * k - 1, place = v => Math.round((v - week.low) / Math.max(1, week.high - week.low) * last), a = place(line.modelData.lo), b = place(line.modelData.hi)
                    for (var x = a; x <= b; x++) for (var y = 0; y < rows * k; y++) put(x, y, x > b - 2 * k ? accent : ink)
                }
            }
            Cell { width: week.tempWidth; text: week.r.degrees(line.modelData.hi) }
        }
    }
}
