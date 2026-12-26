import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    toolTipMainText: "Shortcuts"
    readonly property var glyph: ["...........", "###########", "#.........#", "#.#.#.#.#.#", "#.........#", "#.#.#.#.#.#", "#.........#", "#..#####..#", "#.........#", "###########", "..........."]
    // Two columns of sections; each row is [keys, what it does]
    readonly property var sections: [
        [["Windows", [["Alt+Tab", "Switch windows on this desktop"], ["Super+Alt+arrows", "Go to the window that way"], ["Alt+`", "Windows of the same app"],
                      ["Super+W", "Overview"], ["Super+arrows", "Snap to half"], ["Shift+drag", "Drop into a tile"], ["Super+Shift+T", "Edit tiles"],
                      ["Super+PgUp / PgDn", "Maximise / minimise"], ["Alt+F4", "Close"]]],
         ["In Dot Search", [["Tab", "Finish the grey suggestion"], ["yt / gh / w + words", "Search that site (yt = YouTube)"],
                            ["call / text + name", "Your phone, through KDE Connect"]]]],
        [["Desktops", [["Super+Ctrl+1–4", "Go to desktop"], ["Super+Alt+1–4", "Move window there"], ["Super+Ctrl+←/→", "Previous / next"], ["Super+Ctrl+Shift+←/→", "Move window left / right"],
                       ["3 or 4 finger swipe", "Switch desktop"], ["Super+G", "Desktop grid"]]],
         ["System", [["Super", "App menu"], ["Super+T", "Terminal"], ["Alt+Space", "Search"], ["Super+H", "Dictate: hold, or tap on / off"], ["Super+D", "Peek at desktop"], ["Super+L", "Lock"], ["Super+Shift+S", "Screenshot"]]]]]
    compactRepresentation: MouseArea {
        Layout.minimumWidth: row.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        onClicked: root.expanded = !root.expanded
        Row { id: row; anchors.centerIn: parent; DotIcon { rows: root.glyph } }
    }
    fullRepresentation: Item {
        LayoutMirroring.enabled: false; LayoutMirroring.childrenInherit: true      // the same way round in every language: only some of it would flip
        // A fixed size, like the other pop-ups, so a size KDE remembered from an older layout can't leave empty space
        Layout.preferredWidth: cols.implicitWidth + 20
        Layout.preferredHeight: cols.implicitHeight + 20
        Layout.minimumWidth: Layout.preferredWidth
        Layout.minimumHeight: Layout.preferredHeight
        Layout.maximumWidth: Layout.preferredWidth
        Layout.maximumHeight: Layout.preferredHeight
        RowLayout {
            id: cols
            anchors.centerIn: parent
            spacing: 20
            Repeater {
                model: root.sections
                ColumnLayout {
                    required property var modelData
                    Layout.alignment: Qt.AlignTop
                    spacing: 7
                    Repeater {
                        model: modelData
                        ColumnLayout {
                            required property var modelData
                            spacing: 2
                            PC.Label { text: modelData[0]; color: Kirigami.Theme.highlightColor; font.bold: true }
                            GridLayout {
                                columns: 2; rowSpacing: 0; columnSpacing: 12
                                Repeater {
                                    model: modelData[1].length * 2
                                    PC.Label {
                                        required property int index
                                        readonly property var row: parent.parent.modelData[1][Math.floor(index / 2)]
                                        text: row[index % 2]
                                        opacity: index % 2 ? 0.7 : 1
                                        Layout.minimumWidth: index % 2 ? 0 : 190      // keys line up across sections
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
