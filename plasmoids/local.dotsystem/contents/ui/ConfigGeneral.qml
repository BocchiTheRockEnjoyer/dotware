import QtQuick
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
    property alias cfg_dense: dn.checked
    property alias cfg_boardStyle: st.value
    property alias cfg_backOpacity: o.value
    Kirigami.FormLayout {
        QQC2.CheckBox { id: c; text: "Processor"; Kirigami.FormData.label: "Show:" }
        QQC2.CheckBox { id: m; text: "Memory" }
        QQC2.CheckBox { id: t; text: "Temperature" }
        QQC2.CheckBox { id: gp; text: "Graphics" }
        QQC2.CheckBox { id: n; text: "Network" }
        QQC2.SpinBox { id: e; from: 1; to: 60; Kirigami.FormData.label: "A new column every (seconds):" }
        StyleBox { id: st }
        QQC2.CheckBox { id: dn; text: "Dense dots (four times as many, finer letters)" }
        QQC2.CheckBox { id: g; text: "Show unlit dots" }
        QQC2.SpinBox { id: o; from: 0; to: 100; stepSize: 10; Kirigami.FormData.label: "Background %:" }
    }
}
