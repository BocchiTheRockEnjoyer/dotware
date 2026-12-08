import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page
    property string cfg_fontStyle
    property alias cfg_backOpacity: back.value
    property alias cfg_hideIdle: idle.checked
    property alias cfg_offset: offset.value
    property alias cfg_withDisc: disc.checked
    property bool cfg_withDiscDefault
    property string cfg_fontStyleDefault; property int cfg_backOpacityDefault; property bool cfg_hideIdleDefault; property int cfg_offsetDefault

    QQC2.ComboBox {
        Kirigami.FormData.label: "Lettering:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "Dots (FD Dots)", value: "dots" }, { text: "Serif italic (Newsreader)", value: "serif" }, { text: "Plain (your system font)", value: "plain" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_fontStyle))
        onActivated: page.cfg_fontStyle = currentValue
    }
    RowLayout { Kirigami.FormData.label: "Quiet the wallpaper behind:"; QQC2.Slider { id: back; from: 0; to: 100; stepSize: 5; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 } QQC2.Label { text: back.value + "%" } }
    QQC2.CheckBox { id: idle; Kirigami.FormData.label: "When nothing plays:"; text: "Hide" }
    QQC2.CheckBox { id: disc; Kirigami.FormData.label: "Wallpaper:"; text: "With Black hole → Disc, show only in the disc" }
    RowLayout { Kirigami.FormData.label: "Timing:"; QQC2.SpinBox { id: offset; from: -5000; to: 5000; stepSize: 250 } QQC2.Label { text: "ms (more shows lines later)"; opacity: 0.7 } }
    QQC2.Label { text: "Resize the widget to change the size of the words.\nLyrics come from lrclib.net, a free lyrics library: the song's title, artist and length are sent there.\nSongs without timed lyrics there show nothing."; opacity: 0.7; wrapMode: Text.Wrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 24 }
}
