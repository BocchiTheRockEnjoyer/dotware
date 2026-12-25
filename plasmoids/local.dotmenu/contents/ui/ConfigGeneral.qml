import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.iconthemes as KIconThemes
KCM.SimpleKCM {
    property string cfg_layout
    property string cfg_icon
    property string cfg_iconDefault
    property alias cfg_showUser: u.checked
    property alias cfg_showRecent: r.checked
    Kirigami.FormLayout {
        QQC2.ComboBox {
            readonly property var names: ["rail", "search", "index", "lists", "small"]
            Kirigami.FormData.label: "Layout:"
            model: ["Rail: categories down the side", "Search first: favorites and recent apps", "Index: every app from A to Z", "Two lists: favorites beside every app", "Small: one short column"]
            currentIndex: Math.max(0, names.indexOf(cfg_layout))
            onActivated: i => cfg_layout = names[i]
        }
        QQC2.CheckBox { id: u; Kirigami.FormData.label: "Show:"; text: "Your picture and name" }
        QQC2.CheckBox { id: r; text: "Recent apps (Rail and Search first)" }
        Row {
            Kirigami.FormData.label: "Button:"
            spacing: Kirigami.Units.smallSpacing
            QQC2.Button { icon.name: cfg_icon; text: "Choose an icon…"; onClicked: pick.open() }
            QQC2.Button { icon.name: "edit-undo"; text: "Default"; enabled: cfg_icon !== cfg_iconDefault; onClicked: cfg_icon = cfg_iconDefault }
        }
    }
    KIconThemes.IconDialog { id: pick; onIconNameChanged: if (iconName) cfg_icon = iconName }
}
