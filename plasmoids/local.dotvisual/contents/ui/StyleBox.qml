import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// The "Board style" choice on every board's settings page (the master is dotboard's; sources/check-copies.sh keeps the copies matched)
QQC2.ComboBox {
    property string value: "card"
    property bool canRound: true
    readonly property var styles: ["card", "bare", "paper", "round"]
    Kirigami.FormData.label: "Board style:"
    model: ["Card", "Bare: just the lit dots", "Paper: dark dots on a light card", canRound ? "Round" : "Round (this board stays a card)"]
    currentIndex: Math.max(0, styles.indexOf(value))
    onActivated: i => value = styles[i]
}
