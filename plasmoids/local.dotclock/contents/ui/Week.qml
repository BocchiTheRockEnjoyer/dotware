import QtQuick
import org.kde.kirigami as Kirigami

// A line a day: the weather, its low to high along the week's whole range, and the chance of rain when it's worth knowing.
// Each column is as wide as its longest text, and the bars take all the room that's left.
Column {
    id: week
    required property var r                 // the clock (main.qml)
    readonly property real low: Math.min(...r.days.map(d => d.lo))
    readonly property real high: Math.max(...r.days.map(d => d.hi))
    readonly property int gap: 10
    readonly property int nameWidth: widest(r.days.map((d, i) => name(d, i)))
    readonly property int lowWidth: widest(r.days.map(d => r.degrees(d.lo)))
    readonly property int highWidth: widest(r.days.map(d => r.degrees(d.hi)))
    readonly property int rainWidth: widest(r.days.map(rain))           // 0 in a dry week
    readonly property int dropWidth: 14
    readonly property int barWidth: width - nameWidth - 22 - lowWidth - highWidth - 4 * gap - (rainWidth ? rainWidth + dropWidth + gap + 4 : 0)
    function name(d, i) { return i ? Qt.formatDate(new Date(d.d + "T12:00:00"), "ddd") : "Today" }
    function rain(d) { return (d.p ?? 0) >= 20 ? d.p + "%" : "" }
    function widest(texts) { return Math.ceil(Math.max(0, ...texts.map(t => t ? metrics.advanceWidth(t) : 0))) }
    FontMetrics { id: metrics; font: Kirigami.Theme.smallFont }
    Repeater {
        model: week.r.days
        Row {
            id: line
            required property var modelData
            required property int index
            height: 25; spacing: week.gap
            component Cell: Text { anchors.verticalCenter: parent.verticalCenter; color: Kirigami.Theme.textColor; font: Kirigami.Theme.smallFont }
            Cell { width: week.nameWidth; text: week.name(line.modelData, line.index) }
            DotIcon { anchors.verticalCenter: parent.verticalCenter; rows: week.r.icons[week.r.kind(line.modelData.c, 1)] }
            Cell { width: week.lowWidth; horizontalAlignment: Text.AlignRight; opacity: 0.6; text: week.r.degrees(line.modelData.lo) }
            Item {
                width: week.barWidth; height: parent.height
                DotFace {
                    anchors.centerIn: parent
                    cols: Math.max(4, Math.floor(week.barWidth / pitch)); rows: 2
                    dep: [line.modelData, week.low, week.high, cols, k]
                    draw: put => {
                        var last = cols * k - 1, place = v => Math.round((v - week.low) / Math.max(1, week.high - week.low) * last), a = place(line.modelData.lo), b = place(line.modelData.hi)
                        for (var x = a; x <= b; x++) for (var y = 0; y < rows * k; y++) put(x, y, x > b - 2 * k ? accent : ink)
                    }
                }
            }
            Cell { width: week.highWidth; horizontalAlignment: Text.AlignRight; text: week.r.degrees(line.modelData.hi) }
            Item {
                visible: week.rain(line.modelData) !== ""
                width: week.dropWidth + week.rainWidth + 4; height: parent.height
                DotIcon {       // a drop, in the middle of its 11 dots
                    x: -2; color: week.r.rainBlue; anchors.verticalCenter: parent.verticalCenter
                    rows: ["...........", "...........", ".....#.....", ".....#.....", "....###....", "...#####...", "...#####...", "...#####...", "....###....", "...........", "..........."]
                }
                Cell { anchors.right: parent.right; color: week.r.rainBlue; text: week.rain(line.modelData) }
            }
        }
    }
}
