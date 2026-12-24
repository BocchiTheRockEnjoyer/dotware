import QtQuick
import org.kde.kirigami as Kirigami

// How every board looks: it follows the colour scheme, light dots on dark and dark on light. Shared by the board
// widgets (the master is dotboard's; sources/check-copies.sh keeps the copies matched).
Item {
    Kirigami.Theme.inherit: false; Kirigami.Theme.colorSet: Kirigami.Theme.Window
    readonly property color bg: Kirigami.Theme.backgroundColor
    readonly property bool dark: 0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b < 0.5
    readonly property color ink: dark ? "#f6f6f6" : "#1c1c1c"
    readonly property color dim: dark ? "#9a9a9a" : "#6a6a6a"
    readonly property color edge: dark ? "#4a4a4a" : "#b8b8b8"
    readonly property color gridInk: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.09)
    function boardColor(o) { return dark ? Qt.rgba(0.047, 0.047, 0.047, o) : Qt.rgba(0.95, 0.95, 0.95, Math.min(1, o + 0.12)) }
}
