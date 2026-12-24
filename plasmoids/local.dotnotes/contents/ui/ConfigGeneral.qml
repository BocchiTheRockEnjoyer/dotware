import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
KCM.SimpleKCM {
    property alias cfg_textSize: t.value
    property alias cfg_grid: g.checked
    property alias cfg_dense: dn.checked
    property alias cfg_boardStyle: st.value
    property alias cfg_backOpacity: o.value
    property string cfg_text
    property string cfg_textDefault
    Kirigami.FormLayout {
        QQC2.SpinBox { id: t; from: 10; to: 32; Kirigami.FormData.label: "Text size:" }
        StyleBox { id: st; canRound: false }
        QQC2.CheckBox { id: dn; text: "Dense dots (four times as many)" }
        QQC2.CheckBox { id: g; text: "Show unlit dots" }
        QQC2.SpinBox { id: o; from: 0; to: 100; stepSize: 10; Kirigami.FormData.label: "Background %:" }
    }
}
