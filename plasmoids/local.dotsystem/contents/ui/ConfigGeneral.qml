import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
KCM.SimpleKCM {
    property alias cfg_showCpu: c.checked
    property alias cfg_showMemory: m.checked
    property alias cfg_showTemp: t.checked
    property alias cfg_showGpu: gp.checked
    property alias cfg_showNetwork: n.checked
    property alias cfg_every: e.value
    property alias cfg_grid: g.checked
    property string cfg_layout
    property alias cfg_boardStyle: st.value
    property alias cfg_backOpacity: o.value
    Kirigami.FormLayout {
        QQC2.ComboBox {
            readonly property var names: ["city", "numbers", "dials", "chip", "small"]
            Kirigami.FormData.label: "Layout:"
            model: ["City: a building for each core", "Numbers: big figures and bars", "Dials: two rings", "Chip: your processor", "Small: one line"]
            currentIndex: Math.max(0, names.indexOf(cfg_layout))
            onActivated: i => cfg_layout = names[i]
        }
        QQC2.Label { text: "The Round board style has its own. Small shows the first three you pick below."; opacity: 0.7; wrapMode: Text.Wrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 20 }
        QQC2.CheckBox { id: c; text: "Processor"; Kirigami.FormData.label: "Show:" }
        QQC2.CheckBox { id: m; text: "Memory" }
        QQC2.CheckBox { id: t; text: "Temperature" }
        QQC2.CheckBox { id: gp; text: "Graphics" }
        QQC2.CheckBox { id: n; text: "Network" }
        QQC2.SpinBox { id: e; from: 1; to: 60; Kirigami.FormData.label: "New readings every (seconds):" }
        StyleBox { id: st }
        QQC2.CheckBox { id: g; text: "Show unlit dots" }
        QQC2.SpinBox { id: o; from: 0; to: 100; stepSize: 10; Kirigami.FormData.label: "Background %:" }
    }
}
