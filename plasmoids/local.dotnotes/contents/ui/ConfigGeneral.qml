import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
KCM.SimpleKCM {
    property alias cfg_textSize: t.value
    property alias cfg_grid: g.checked
    property alias cfg_dense: dn.checked
    property alias cfg_boardStyle: st.value
    property alias cfg_backOpacity: o.value
    property string cfg_layout
    property string cfg_text
    property string cfg_textDefault
    Kirigami.FormLayout {
        QQC2.ComboBox {
            readonly property var names: ["list", "receipt", "sticky", "garden", "plain"]
            Kirigami.FormData.label: "Layout:"
            model: ["Checklist", "Receipt", "Sticky notes", "Garden: notes flower when done", "Plain: just your text"]
            currentIndex: Math.max(0, names.indexOf(cfg_layout))
            onActivated: i => cfg_layout = names[i]
        }
        QQC2.Label { text: "Each line is a note. Click one to tick it and the pencil (or the + card) to write. Plain has nothing to tick."; opacity: 0.7; wrapMode: Text.Wrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 20 }
        QQC2.SpinBox { id: t; from: 10; to: 32; Kirigami.FormData.label: "Text size while writing:" }
        StyleBox { id: st; canRound: false }
        QQC2.CheckBox { id: dn; text: "Dense dots (Plain only; the others always are)" }
        QQC2.CheckBox { id: g; text: "Show unlit dots" }
        QQC2.SpinBox { id: o; from: 0; to: 100; stepSize: 10; Kirigami.FormData.label: "Background %:" }
    }
}
