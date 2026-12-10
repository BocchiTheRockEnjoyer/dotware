import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

// The Dot Board Clock. "Dense dots" swaps in the finer face (Dense.qml): four times the dots and 5x7 letters.
PlasmoidItem {
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    fullRepresentation: Item {
        readonly property bool dense: Plasmoid.configuration.dense
        Layout.preferredWidth: 416
        Layout.preferredHeight: 208
        Layout.minimumWidth: dense ? 260 : 200
        Layout.minimumHeight: dense ? 130 : 100
        Loader { anchors.fill: parent; source: parent.dense ? "Dense.qml" : "Board.qml" }
    }
}
