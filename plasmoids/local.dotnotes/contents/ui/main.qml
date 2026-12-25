import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "DotFont.js" as DotFont
import "Layouts.js" as Layouts

// Notes on an LED board, one to a line: a checklist, a receipt, sticky notes or a garden (Layouts.js), where clicking a note
// ticks it and the pencil opens the text; or "plain", just the text. It's all one text, saved as you go, so every layout
// shows the same notes. A ticked one starts with [x].
PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    readonly property var cfg: Plasmoid.configuration
    readonly property string layout: cfg.layout === "plain" || Layouts.heights[cfg.layout] ? cfg.layout : "list"
    readonly property bool plain: layout === "plain"
    readonly property bool dense: cfg.dense || !plain
    readonly property int cols: dense ? 128 : 64
    readonly property int rows: plain ? (dense ? 62 : 31) : Layouts.heights[layout]

    readonly property var ticked: /^\s*\[[xX]\]\s*/
    readonly property var notes: cfg.text.split("\n").map((t, i) => ({ text: Layouts.plain(t.replace(ticked, "").replace(/^\s*(\[ ?\]|[-*•])\s+/, "")), done: ticked.test(t), line: i })).filter(n => n.text)
    property int first: 0           // the note at the top, in a list too long for the board
    property int over: -1           // the note under the pointer
    property bool editing: false
    property string today: ""
    property var dots: []
    property var hits: []
    function build() {
        var t = new Array(cols * rows).fill(0), w = cols, h = rows
        function put(x, y, s) { if (x >= 0 && y >= 0 && x < w && y < h) t[y * w + x] = s }
        if (plain) hits = []
        else if (editing) {
            DotFont.write(put, Layouts.fine, "ONE TO A LINE", 6, h - 12, 3); DotFont.write(put, Layouts.fine, "DONE", 99, h - 12, 2)
            hits = [{ x: 90, y: h - 17, w: 38, h: 17, close: true }]
        } else {
            if (first >= notes.length) first = 0
            hits = Layouts.draw(layout, put, { notes: notes, first: first, over: over, date: today })
        }
        dots = t
    }
    function later() { Qt.callLater(build) }
    onNotesChanged: later()
    onLayoutChanged: { first = 0; editing = false; later() }
    onDenseChanged: later()
    onFirstChanged: later()
    onOverChanged: if (layout === "garden") later()
    onEditingChanged: later()
    onTodayChanged: later()
    Component.onCompleted: build()
    Timer {
        interval: 60000; repeat: true; running: root.layout === "receipt"; triggeredOnStart: true
        onTriggered: root.today = Layouts.plain(Qt.locale().toString(new Date(), "ddd d MMM"))
    }
    function toggle(note) {
        var l = cfg.text.split("\n"), i = note.line
        l[i] = note.done ? l[i].replace(ticked, "") : "[x] " + l[i].replace(/^\s*\[ ?\]\s*/, "")
        cfg.text = l.join("\n")
    }
    Plasmoid.contextualActions: [PlasmaCore.Action {
        text: "Remove Ticked Notes"; icon.name: "edit-clear-list"
        visible: !root.plain && !root.editing && root.notes.some(n => n.done)
        onTriggered: root.cfg.text = root.cfg.text.split("\n").filter(t => !root.ticked.test(t)).join("\n")
    }]

    fullRepresentation: Item {
        id: full
        Layout.preferredWidth: 416
        Layout.preferredHeight: 270
        Layout.minimumWidth: 200
        Layout.minimumHeight: 100
        BoardLook { id: look }      // the scheme-following board colours (BoardLook.qml)
        BoardFace { id: face; anchors.fill: parent; cols: root.cols; rows: root.rows; dense: root.dense; canRound: false; dots: root.dots }
        Item {
            id: board
            anchors.centerIn: parent
            width: face.pitch * root.cols; height: face.pitch * root.rows
            Rectangle { anchors.fill: parent; visible: area.activeFocus; color: "transparent"; radius: face.pitch * (root.dense ? 4.4 : 2.2); border.width: 1.5; border.color: Kirigami.Theme.highlightColor }
            MouseArea {
                id: mouse
                anchors.fill: parent
                enabled: !root.plain; hoverEnabled: true
                function at(m) { var x = m.x / face.pitch, y = m.y / face.pitch; return root.hits.find(h => x >= h.x && x < h.x + h.w && y >= h.y && y < h.y + h.h) || null }
                property var spot: null
                cursorShape: spot ? Qt.PointingHandCursor : Qt.ArrowCursor
                onPositionChanged: m => { spot = at(m); root.over = spot && spot.note !== undefined ? spot.note : -1 }
                onExited: { spot = null; root.over = -1 }
                onPressed: m => m.accepted = !!at(m)
                onClicked: m => {
                    var h = at(m); if (!h) return
                    if (h.close) area.finish()
                    else if (h.edit) area.start()
                    else if (h.to !== undefined) root.first = h.to
                    else if (root.notes[h.note]) root.toggle(root.notes[h.note])
                }
                onWheel: w => {
                    var go = root.hits.find(h => h.to !== undefined), step = root.layout === "sticky" ? 5 : 1
                    if (!go) { w.accepted = false; return }
                    if (w.angleDelta.y < 0 && go.more) root.first += step; else if (w.angleDelta.y > 0) root.first = Math.max(0, root.first - step)
                }
            }
            QQC2.ScrollView {
                anchors { fill: parent; margins: face.pitch * (root.dense ? 4 : 2); bottomMargin: face.pitch * (root.plain ? (root.dense ? 4 : 2) : 16) }
                visible: root.plain || root.editing
                QQC2.TextArea {
                    id: area
                    placeholderText: root.plain ? "CLICK TO WRITE A NOTE" : ""
                    placeholderTextColor: Qt.rgba(look.ink.r, look.ink.g, look.ink.b, 0.35)
                    font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pointSize: root.cfg.textSize
                    color: look.ink
                    selectionColor: Kirigami.Theme.highlightColor
                    selectedTextColor: look.dark ? "#141414" : "#ffffff"
                    wrapMode: TextEdit.Wrap
                    background: null
                    function load() { if (text !== root.cfg.text) text = root.cfg.text }
                    function keep() { save.stop(); if (root.cfg.text !== text) root.cfg.text = text }
                    function start() { load(); root.editing = true; forceActiveFocus(); cursorPosition = length }
                    function finish() { if (!root.editing) return; keep(); root.editing = false }
                    Component.onCompleted: load()
                    Connections { target: root.cfg; function onTextChanged() { if (!area.activeFocus) area.load() } }
                    // saved a moment after you stop typing, and when you click away
                    onTextChanged: if (activeFocus) save.restart()
                    onActiveFocusChanged: if (!activeFocus) { keep(); finish() }
                    Keys.onEscapePressed: e => { if (root.editing) finish(); else e.accepted = false }
                    Timer { id: save; interval: 800; onTriggered: area.keep() }
                }
            }
        }
    }
}
