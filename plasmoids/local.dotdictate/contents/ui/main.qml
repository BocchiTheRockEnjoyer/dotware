import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.workspace.dbus as DBus
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC

// The tray side of framework-dots-dictate: hidden until you press Super+H, then a dotted level meter that moves with your
// voice, and a sweep while the speech turns into text. Click it to start or finish too.
PlasmoidItem {
    id: root
    property string phase: "idle"         // idle, listening, working, or off (the helper isn't running)
    property var levels: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property int sweep: 0
    readonly property var mic: ["....###....", "...#...#...", "...#...#...", "...#...#...", "...#...#...", "...#...#...", ".#..###..#.", "..#.....#..", "...#####...", ".....#.....", "...#####..."]

    function call(member, done) {
        DBus.SessionBus.asyncCall({ service: "org.frameworkdots.Dictate", path: "/Dictate", iface: "org.frameworkdots.Dictate", member: member, arguments: [] },
                                  done || (() => {}), () => { root.phase = "off" })
    }
    Timer {
        interval: root.phase === "listening" ? 70 : root.phase === "working" ? 120 : 1000
        running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.call("Status", r => {
            var v = String(r && r.value !== undefined ? r.value : r).split(" "), s = v[0], lv = Number(v[1]) || 0     // "listening 0.42"
            root.phase = s
            if (s === "listening") root.levels = root.levels.slice(1).concat([lv])
            else root.levels = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
            if (s === "working") root.sweep = (root.sweep + 1) % 14
        })
    }

    // 11 columns: the newest loudness on the right, the meter grows from the middle row out
    function meter() {
        var rows = []
        for (var y = 0; y < 11; y++) {
            var r = ""
            for (var x = 0; x < 11; x++) r += Math.abs(y - 5) <= Math.round(levels[x] * 5) ? "#" : "."
            rows.push(r)
        }
        return rows
    }
    function working() {
        return mic.map((r, y) => r.split("").map((c, x) => c === "#" && Math.abs(x + y / 2 - sweep + 1) < 1.5 ? "." : c).join(""))
    }

    Plasmoid.status: phase === "listening" || phase === "working" ? PlasmaCore.Types.NeedsAttentionStatus
                   : phase === "off" ? PlasmaCore.Types.HiddenStatus : PlasmaCore.Types.PassiveStatus
    Plasmoid.icon: "audio-input-microphone"
    toolTipMainText: "Dictation"
    toolTipSubText: phase === "listening" ? "Listening. Tap Super+H (or click) to finish." : phase === "working" ? "Writing it down…" : "Press Super+H and talk. Hold it, or tap it to start and stop."

    // the tray only uses the drawing below when there's a pop-up too; this one opens from the tray's hidden-icons list
    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 16
        spacing: Kirigami.Units.largeSpacing
        PC.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; text: root.toolTipSubText }
        PC.Button {
            Layout.alignment: Qt.AlignHCenter
            text: root.phase === "listening" ? "Finish" : "Start dictating"
            enabled: root.phase === "idle" || root.phase === "listening"
            onClicked: { root.expanded = false; root.call("Toggle") }
        }
    }
    compactRepresentation: MouseArea {
        Layout.minimumWidth: icon.implicitWidth; Layout.minimumHeight: icon.implicitHeight
        onClicked: root.call("Toggle")
        DotIcon {
            id: icon
            anchors.centerIn: parent
            pitch: Math.max(1.6, Math.min(parent.width, parent.height) / 11)
            rows: root.phase === "listening" ? root.meter() : root.phase === "working" ? root.working() : root.mic
            color: root.phase === "listening" ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
        }
    }
}
