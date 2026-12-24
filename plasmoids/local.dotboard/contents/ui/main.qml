import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// The Dot Board Clock. "Dense dots" swaps in the finer face: four times the dots and 5x7 letters (both are Board.qml).
PlasmoidItem {
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    fullRepresentation: Item {
        readonly property bool dense: Plasmoid.configuration.dense
        readonly property bool round: Plasmoid.configuration.boardStyle === "round"
        Layout.preferredWidth: 416
        Layout.preferredHeight: 208
        Layout.minimumWidth: dense ? 260 : 200
        Layout.minimumHeight: dense ? 130 : 100
        // a fresh board for each face, so nothing of the other one's layout carries over
        Component { id: regular; Board {} }
        Component { id: fine; Board { dense: true } }
        Component { id: circle; Board { round: true } }
        Loader { anchors.fill: parent; sourceComponent: parent.round ? circle : parent.dense ? fine : regular }
    }
}
