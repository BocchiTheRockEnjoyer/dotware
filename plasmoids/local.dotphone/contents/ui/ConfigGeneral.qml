import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
KCM.SimpleKCM {
    property alias cfg_device: n.text
    property alias cfg_showRing: r.checked
    property string cfg_layout
    property alias cfg_grid: g.checked
    property alias cfg_dense: dn.checked
    property alias cfg_boardStyle: st.value
    property alias cfg_backOpacity: o.value
    Kirigami.FormLayout {
        QQC2.TextField { id: n; Kirigami.FormData.label: "Device name:"; placeholderText: "Whichever is in reach"; maximumLength: 60 }
        QQC2.Label { text: "Pair your phone in System Settings, KDE Connect first. The name is the one shown there."; opacity: 0.7; wrapMode: Text.Wrap; width: Kirigami.Units.gridUnit * 20 }
        QQC2.CheckBox { id: r; text: "Show the Ring button (rings the phone, to find it)" }
        QQC2.ComboBox {
            readonly property var names: ["classic", "phone", "dial", "list", "split"]
            Kirigami.FormData.label: "Layout:"
            model: ["Classic", "Phone: fills up like a glass", "Dial: the charge as a ring", "List: a line each", "Split: one big Ring button"]
            currentIndex: Math.max(0, names.indexOf(cfg_layout))
            onActivated: i => cfg_layout = names[i]
        }
        QQC2.Label { text: "The layouts other than Classic always use fine dots. The Round board style has its own."; opacity: 0.7; wrapMode: Text.Wrap; width: Kirigami.Units.gridUnit * 20 }
        StyleBox { id: st }
        QQC2.CheckBox { id: dn; text: "Dense dots (four times as many, finer letters)" }
        QQC2.CheckBox { id: g; text: "Show unlit dots" }
        QQC2.SpinBox { id: o; from: 0; to: 100; stepSize: 10; Kirigami.FormData.label: "Background %:" }
    }
}
