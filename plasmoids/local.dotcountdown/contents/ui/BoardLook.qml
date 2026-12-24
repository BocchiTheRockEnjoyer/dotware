import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

// How every board looks: it follows the colour scheme, light dots on dark and dark on light. Shared by the board
// widgets (the master is dotboard's; sources/check-copies.sh keeps the copies matched).
// The board's style: "card", "bare" (only the lit dots), "paper" (dark dots on a light card, whatever the scheme) or
// "round" (each board lays itself out in a circle; the notes and the visualiser stay cards).
Item {
    Kirigami.Theme.inherit: false; Kirigami.Theme.colorSet: Kirigami.Theme.Window
    readonly property string style: Plasmoid.configuration.boardStyle || "card"
    readonly property bool bare: style === "bare"
    readonly property bool paper: style === "paper"
    readonly property bool round: style === "round"
    readonly property color bg: Kirigami.Theme.backgroundColor
    readonly property bool dark: !paper && 0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b < 0.5
    readonly property color ink: dark ? "#f6f6f6" : "#1c1c1c"
    readonly property color dim: dark ? (bare ? "#bcbcbc" : "#9a9a9a") : "#6a6a6a"
    readonly property real faded: bare ? 0.7 : 0.45         // how strong the dim dots are; without a board behind them they need more
    readonly property color edge: bare ? "transparent" : paper ? "#cbc8c1" : dark ? "#4a4a4a" : "#b8b8b8"
    readonly property color gridInk: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.09)
    readonly property bool unlit: !bare && Plasmoid.configuration.grid === true      // show the unlit dots
    function boardColor(o) {
        return bare ? "transparent" : dark ? Qt.rgba(0.047, 0.047, 0.047, o) : paper ? Qt.rgba(0.89, 0.88, 0.86, Math.min(1, o + 0.12)) : Qt.rgba(0.95, 0.95, 0.95, Math.min(1, o + 0.12))
    }
}
