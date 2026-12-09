import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.workspace.dbus as DBus
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC

// The tray side of framework-dots-dictate: hidden until you press Super+H, then a dotted level meter that moves with your
// voice, and a sweep while the speech turns into text. Click it for its pop-up, or to finish while it listens. In live mode a bubble under it
// shows the words as you say them.
PlasmoidItem {
    id: root
    property string phase: "idle"         // idle, listening, working, or off (the helper isn't running)
    property var levels: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property int sweep: 0
    property string mode: "accurate"      // or live
    property string said: ""              // live: the words so far
    property Item anchorItem: null
    readonly property var mic: ["....###....", "...#...#...", "...#...#...", "...#...#...", "...#...#...", "...#...#...", ".#..###..#.", "..#.....#..", "...#####...", ".....#.....", "...#####..."]

    function call(member, done, args) {
        DBus.SessionBus.asyncCall({ service: "org.frameworkdots.Dictate", path: "/Dictate", iface: "org.frameworkdots.Dictate", member: member, arguments: args || [] },
                                  done || (() => {}), () => { root.phase = "off" })
    }
    Timer {
        interval: root.phase === "listening" ? 70 : root.phase === "working" ? 120 : 1000
        running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.call("Status", r => {
            var v = {}
            try { v = JSON.parse(String(r && r.value !== undefined ? r.value : r)) } catch (e) { return }
            var s = v.state, lv = Number(v.level) || 0
            root.phase = s; root.mode = v.mode || "accurate"; root.said = v.text || ""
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
    toolTipSubText: phase === "listening" ? "Listening. Tap Super+H (or click here) to finish." : phase === "working" ? "Writing it down…" : "Press Super+H and talk. Hold it, or tap it to start and stop."

    // the tray only uses the drawing below when there's a pop-up too; this one opens from the tray's hidden-icons list
    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 16
        spacing: Kirigami.Units.largeSpacing
        PC.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; text: root.toolTipSubText }
        PC.Switch {
            text: "Live text"
            checked: root.mode === "live"
            enabled: root.phase === "idle"
            onToggled: { root.mode = checked ? "live" : "accurate"; root.call("SetMode", null, [new DBus.string(root.mode)]) }
        }
        PC.Label {
            Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.6; font: Kirigami.Theme.smallFont
            text: root.mode === "live" ? "Shows your words as you talk and finishes sooner. English, and a little less accurate."
                                       : "Writes it all once you finish. Most accurate, and any language."
        }
        PC.Button {
            Layout.alignment: Qt.AlignHCenter
            text: root.phase === "listening" ? "Finish" : "Start dictating"
            enabled: root.phase === "idle" || root.phase === "listening"
            onClicked: { root.expanded = false; root.call("Toggle") }
        }
    }
    // live mode: the words so far, in a bubble under the tray icon that never takes the keyboard from your app
    PlasmaCore.Dialog {
        visible: root.mode === "live" && (root.phase === "listening" || root.phase === "working") && !!root.anchorItem
        visualParent: root.anchorItem
        location: Plasmoid.location
        type: PlasmaCore.Dialog.Tooltip
        flags: Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
        mainItem: Item {
            width: Math.min(words.implicitWidth, Kirigami.Units.gridUnit * 26)
            height: words.height
            PC.Label {
                id: words
                width: parent.width
                wrapMode: Text.Wrap
                text: root.said ? root.said.slice(-280) : root.phase === "listening" ? "Listening…" : "Writing it down…"
                opacity: root.said ? 1 : 0.6
            }
        }
    }
    compactRepresentation: MouseArea {
        Component.onCompleted: root.anchorItem = this
        Layout.minimumWidth: icon.implicitWidth; Layout.minimumHeight: icon.implicitHeight
        // while it listens a click finishes; otherwise it opens the pop-up (Live text, Start)
        onClicked: root.phase === "listening" ? root.call("Toggle") : (root.expanded = !root.expanded)
        DotIcon {
            id: icon
            anchors.centerIn: parent
            pitch: Math.max(1.6, Math.min(parent.width, parent.height) / 11)
            rows: root.phase === "listening" ? root.meter() : root.phase === "working" ? root.working() : root.mic
            color: root.phase === "listening" ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
        }
    }
}
