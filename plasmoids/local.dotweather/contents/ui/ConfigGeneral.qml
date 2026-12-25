import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
KCM.SimpleKCM {
    property alias cfg_city: city.text
    property alias cfg_fahrenheit: f.checked
    property alias cfg_bothUnits: b.checked
    property string cfg_layout
    property alias cfg_animate: a.checked
    property alias cfg_grid: g.checked
    property alias cfg_dense: dn.checked
    property alias cfg_boardStyle: st.value
    property alias cfg_backOpacity: o.value
    Kirigami.FormLayout {
        QQC2.TextField { id: city; Kirigami.FormData.label: "City:"; placeholderText: "City name" }
        QQC2.CheckBox { id: f; text: "Use °F" }
        QQC2.CheckBox { id: b; text: "Take turns between °F and °C" }
        QQC2.CheckBox { id: a; text: "Animate the weather" }
        QQC2.ComboBox {
            readonly property var names: ["classic", "hours", "strip", "range", "scene", "week", "words", "tiles"]
            Kirigami.FormData.label: "Layout:"
            model: ["Classic", "Hours: the next twelve as a graph", "Strip: now and three later times", "Range: between the low and high", "Scene: a little landscape", "Week: today and four more days", "Words: what's coming", "Tiles: high, low and rain"]
            currentIndex: Math.max(0, names.indexOf(cfg_layout))
            onActivated: i => cfg_layout = names[i]
        }
        QQC2.Label { text: "The layouts other than Classic always use fine dots. Clicking any of them shows the five days. The Round board style has its own."; opacity: 0.7; wrapMode: Text.Wrap; width: Kirigami.Units.gridUnit * 20 }
        StyleBox { id: st }
        QQC2.CheckBox { id: dn; text: "Dense dots (four times as many, finer letters)" }
        QQC2.CheckBox { id: g; text: "Show unlit dots" }
        QQC2.SpinBox { id: o; from: 0; to: 100; stepSize: 10; Kirigami.FormData.label: "Background %:" }
        QQC2.Label { text: "Your city is sent to open-meteo.com."; opacity: 0.6 }
    }
}
