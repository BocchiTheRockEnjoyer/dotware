import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
KCM.SimpleKCM {
    id: page
    property alias cfg_label: l.text
    property string cfg_date        // 2027-02-14
    property string cfg_time        // 18:00, or nothing for the whole day
    property string cfg_since       // when the date was set (ms), where the track of dots starts
    property alias cfg_grid: g.checked
    property alias cfg_dense: dn.checked
    property alias cfg_boardStyle: st.value
    property alias cfg_backOpacity: o.value
    function two(n) { return String(n).padStart(2, "0") }
    function changed() {
        d.value = Math.min(d.value, d.to)
        cfg_date = y.value + "-" + two(m.currentIndex + 1) + "-" + two(d.value)
        cfg_time = at.checked ? two(h.value) + ":" + two(mi.value) : ""
        cfg_since = String(Date.now())
    }
    Component.onCompleted: {
        var soon = new Date(Date.now() + 30 * 86400000), p = cfg_date ? cfg_date.split("-").map(Number) : [soon.getFullYear(), soon.getMonth() + 1, soon.getDate()]
        y.value = p[0]; m.currentIndex = p[1] - 1; d.value = p[2]
        at.checked = cfg_time !== ""
        if (cfg_time) { h.value = Number(cfg_time.split(":")[0]); mi.value = Number(cfg_time.split(":")[1]) }
        if (!cfg_date) changed()        // so the date you see is the one you get
    }
    Kirigami.FormLayout {
        QQC2.TextField { id: l; Kirigami.FormData.label: "Counting down to:"; placeholderText: "Lisbon"; maximumLength: 40 }
        RowLayout {
            Kirigami.FormData.label: "Date:"
            QQC2.SpinBox { id: d; from: 1; to: new Date(y.value, m.currentIndex + 1, 0).getDate(); editable: true; onValueModified: page.changed() }
            QQC2.ComboBox { id: m; model: Array.from({ length: 12 }, (_, i) => Qt.locale().standaloneMonthName(i)); onActivated: page.changed() }
            QQC2.SpinBox { id: y; from: 2000; to: 2199; editable: true; textFromValue: v => String(v); onValueModified: page.changed() }
        }
        RowLayout {
            QQC2.CheckBox { id: at; text: "At a time"; onToggled: page.changed() }
            QQC2.SpinBox { id: h; from: 0; to: 23; value: 12; enabled: at.checked; editable: true; textFromValue: v => page.two(v); onValueModified: page.changed() }
            QQC2.Label { text: ":" }
            QQC2.SpinBox { id: mi; from: 0; to: 59; stepSize: 5; enabled: at.checked; editable: true; textFromValue: v => page.two(v); onValueModified: page.changed() }
        }
        StyleBox { id: st }
        QQC2.CheckBox { id: dn; text: "Dense dots (four times as many, finer letters)" }
        QQC2.CheckBox { id: g; text: "Show unlit dots" }
        QQC2.SpinBox { id: o; from: 0; to: 100; stepSize: 10; Kirigami.FormData.label: "Background %:" }
    }
}
