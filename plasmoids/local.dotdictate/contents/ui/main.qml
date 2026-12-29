import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.workspace.dbus as DBus
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC

// The tray side of framework-dots-dictate: hidden until you press Super+H, then a dotted level meter that moves with your
// voice, and a sweep while the speech turns into text. Click it for its pop-up (mode, start), or to finish while it
// listens. In live mode a bubble under it shows the words as you say them.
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
        // (handing asyncCall the two functions is newer than Plasma 6.3)
        const reply = DBus.SessionBus.asyncCall({ service: "org.frameworkdots.Dictate", path: "/Dictate", iface: "org.frameworkdots.Dictate", member: member, arguments: args || [] })
        reply.finished.connect(() => { if (reply.isError) root.phase = "off"; else if (done) done(reply); reply.destroy() })
    }
    Timer {
        interval: root.phase === "listening" ? 70 : root.phase === "working" ? 120 : 1000
        running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.call("Status", r => {
            var v = {}
            try { v = JSON.parse(String(r && r.value !== undefined ? r.value : r)) } catch (e) { return }
            var s = v.state, lv = Number(v.level) || 0
            root.phase = s; root.mode = v.mode || "accurate"; root.said = v.text || ""; root.model = v.model || ""; root.fan = Number(v.fan) || 0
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
    readonly property color ink: Kirigami.Theme.textColor
    readonly property var page: ["..#######..", "..#.....##.", "..#.###..#.", "..#......#.", "..#.#####.#", "..#.......#", "..#.####..#", "..#.......#", "..#.#####.#", "..#.......#", "..#########"]
    readonly property var bubble: ["...........", ".#########.", "#.........#", "#.........#", "#..#.#.#..#", "#.........#", "#.........#", ".##.######.", "..#........", ".#.........", "..........."]
    property string model: ""
    property int fan: 0
    function setMode(m) { if (root.phase !== "idle") return; root.mode = m; root.call("SetMode", null, [new DBus.string(m)]) }

    fullRepresentation: Item {
        LayoutMirroring.enabled: false; LayoutMirroring.childrenInherit: true      // the same way round in every language: only some of it would flip
        Layout.preferredWidth: col.width + 28           // the column is a fixed 300; its implicit width counts wrapped lines unwrapped
        Layout.preferredHeight: col.implicitHeight + 24
        Layout.minimumWidth: Layout.preferredWidth; Layout.maximumWidth: Layout.preferredWidth
        Layout.minimumHeight: Layout.preferredHeight; Layout.maximumHeight: Layout.preferredHeight
        ColumnLayout {
            id: col
            anchors.centerIn: parent
            width: 300
            spacing: 12
            // the big microphone: the level meter while you talk, a sweep while it writes
            RowLayout {
                spacing: 14
                Rectangle {
                    implicitWidth: 64; implicitHeight: 64; radius: 14
                    color: root.phase === "listening" ? Kirigami.Theme.highlightColor : Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.07)
                    border.width: 1; border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.phase === "listening" ? 0 : 0.2)
                    Behavior on color { ColorAnimation { duration: 150 } }
                    DotIcon {
                        anchors.centerIn: parent; pitch: 4
                        rows: root.phase === "listening" ? root.meter() : root.phase === "working" ? root.working() : root.mic
                        color: root.phase === "listening" ? "#141414" : root.ink
                    }
                }
                ColumnLayout {
                    spacing: 3; Layout.fillWidth: true
                    Text {
                        text: root.phase === "listening" ? "LISTENING" : root.phase === "working" ? "WRITING" : root.phase === "off" ? "OFF" : "DICTATION"
                        font.family: "FD Dots"; font.pointSize: 15; color: root.phase === "listening" ? Kirigami.Theme.highlightColor : root.ink
                    }
                    PC.Label {
                        Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.65; font: Kirigami.Theme.smallFont
                        text: root.phase === "listening" ? "Tap Super+H to finish" : root.phase === "working" ? "Turning your words into text" : root.phase === "off" ? "The dictation helper isn't running" : "Super+H anywhere. Hold it while you talk, or tap to start and stop"
                    }
                }
            }
            RowLayout {
                spacing: 8; Layout.fillWidth: true
                Tile { Layout.fillWidth: true; Layout.preferredWidth: 1; ink: root.ink; label: "Accurate"; glyph: root.page; active: root.mode !== "live"; opacity: root.phase === "idle" || active ? 1 : 0.35; onClicked: root.setMode("accurate") }
                Tile { Layout.fillWidth: true; Layout.preferredWidth: 1; ink: root.ink; label: "Live"; glyph: root.bubble; active: root.mode === "live"; opacity: root.phase === "idle" || active ? 1 : 0.35; onClicked: root.setMode("live") }
            }
            PC.Label {
                Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.75
                text: root.mode === "live" ? "Shows your words in a bubble as you talk, and finishes sooner. English only, a little less accurate."
                                           : "Writes it all once you finish. The most accurate, in any language."
            }
            // start or finish
            Rectangle {
                id: go
                Layout.fillWidth: true; implicitHeight: 44; radius: 12
                readonly property bool can: root.phase === "idle" || root.phase === "listening"
                color: root.phase === "listening" ? Kirigami.Theme.highlightColor : Qt.rgba(root.ink.r, root.ink.g, root.ink.b, goArea.containsMouse && go.can ? 0.16 : 0.09)
                border.width: 1; border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.phase === "listening" ? 0 : 0.2)
                opacity: go.can ? 1 : 0.5
                Behavior on color { ColorAnimation { duration: 120 } }
                Text {
                    anchors.centerIn: parent
                    text: root.phase === "listening" ? "FINISH" : root.phase === "working" ? "WRITING…" : "START"
                    font.family: "FD Dots"; font.pointSize: 12; color: root.phase === "listening" ? "#141414" : root.ink
                }
                MouseArea { id: goArea; anchors.fill: parent; hoverEnabled: true; enabled: go.can; cursorShape: Qt.PointingHandCursor
                    onClicked: { root.expanded = false; root.call("Toggle") } }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.ink; opacity: 0.14 }
            PC.Label {
                Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.5; font: Kirigami.Theme.smallFont
                text: [root.model ? "Whisper " + root.model.replace(/^ggml-/, "").replace(/\.bin$/, "").replace(/-q\d.*$/, "").replace(/\.en$/, " (English)") : "",
                       "on this computer, nothing sent online", root.fan ? "fan head start " + root.fan + "%" : ""].filter(x => x).join(" · ")
            }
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
            width: Math.min(Math.ceil(words.implicitWidth) + 2, Kirigami.Units.gridUnit * 26)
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
