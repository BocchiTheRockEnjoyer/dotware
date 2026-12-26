import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// A month in dot numbers. The arrows or scrolling change the month; clicking its name comes back to today.
ColumnLayout {
    id: month
    required property date today
    property int ahead: 0                   // months from this one
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + ahead, 1, 12)
    readonly property int weekStart: Qt.locale().firstDayOfWeek % 7
    // two letters a day, or the language's own shortest ones where those are mostly the same (Arabic's all start with "the")
    readonly property var heads: { var l = Qt.locale(), all = [0, 1, 2, 3, 4, 5, 6], two = all.map(d => l.dayName(d, Locale.ShortFormat).slice(0, 2))
        return new Set(two).size > 4 ? two : all.map(d => l.dayName(d, Locale.NarrowFormat)) }
    readonly property int before: (first.getDay() - weekStart + 7) % 7
    property int wide: 360
    property int tall: 0                    // the days stretch to this height, to end level with what's beside them
    readonly property real cell: wide / 7
    readonly property int line: Math.max(40, Math.min(56, Math.floor((tall - head.height - spacing - 26) / 6)))
    spacing: 8
    component Dots: Text { font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pointSize: 17; color: Kirigami.Theme.textColor }
    component Arrow: Dots {
        id: arrow
        property int by
        property string name
        Layout.preferredWidth: 32; horizontalAlignment: Text.AlignHCenter
        opacity: hover.hovered || activeFocus ? 1 : 0.6
        color: hover.hovered || activeFocus ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
        activeFocusOnTab: true
        Accessible.role: Accessible.Button; Accessible.name: name; Accessible.onPressAction: month.ahead += by
        Keys.onSpacePressed: month.ahead += by
        Keys.onReturnPressed: month.ahead += by
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: month.ahead += arrow.by }
    }
    RowLayout {
        id: head
        Layout.preferredWidth: month.wide
        spacing: 0
        Row {
            spacing: 12
            Dots { text: Qt.locale().standaloneMonthName(month.first.getMonth()) }
            Dots { text: month.first.getFullYear(); color: Kirigami.Theme.highlightColor }
            HoverHandler { enabled: month.ahead !== 0; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: month.ahead = 0 }
        }
        Item { Layout.fillWidth: true }
        Arrow { text: "<"; by: -1; name: "Previous month" }
        Arrow { text: ">"; by: 1; name: "Next month" }
    }
    Grid {
        columns: 7
        Repeater {
            model: 7
            Text {
                required property int index
                width: month.cell; height: 26; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: month.heads[(month.weekStart + index) % 7]
                font: Kirigami.Theme.smallFont; color: Kirigami.Theme.textColor; opacity: 0.6
            }
        }
        Repeater {
            model: 42
            Item {
                id: day
                required property int index
                readonly property date date: new Date(month.first.getFullYear(), month.first.getMonth(), 1 - month.before + index, 12)
                readonly property bool isToday: date.toDateString() === month.today.toDateString()
                width: month.cell; height: month.line
                Rectangle { anchors.centerIn: parent; width: Math.min(month.cell, month.line) - 4; height: width; radius: 9; visible: day.isToday; color: Kirigami.Theme.highlightColor }
                Dots {
                    anchors.centerIn: parent; font.pointSize: 15; text: day.date.getDate()
                    color: day.isToday ? "#141414" : Kirigami.Theme.textColor
                    opacity: day.isToday ? 1 : day.date.getMonth() !== month.first.getMonth() ? 0.25 : day.date.getDay() % 6 === 0 ? 0.6 : 1
                }
            }
        }
    }
    WheelHandler {
        property real turned: 0             // a touchpad sends many small steps
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => { turned += e.angleDelta.y; if (Math.abs(turned) >= 120) { month.ahead += turned > 0 ? -1 : 1; turned = 0 } }
    }
}
