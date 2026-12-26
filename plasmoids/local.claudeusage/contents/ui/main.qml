import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    // warnings keep their own red whatever the accent colour (framework-dots-accent only rewrites the theme's orange shades)
    readonly property color warn: "#ff3d2e"
    // Claude Code and Codex, each from its own local files (claude-usage reads both)
    readonly property var blank: ({ output: 0, input: 0, cached: 0, limits: {}, age: null, last: null })
    property var all: ({ claude: blank, codex: blank })
    property real now: Date.now() / 1000
    readonly property string cmd: "$HOME/.local/bin/claude-usage"
    readonly property var names: ({ claude: "Claude Code", codex: "Codex" })
    // Which to show: the ones used in the last 5 hours (both, side by side, if you use both); otherwise the one used
    // last; Claude if neither has been used yet
    readonly property var used: ["claude", "codex"].filter(k => all[k] && all[k].last).sort((a, b) => all[b].last - all[a].last)
    readonly property var shown: { var r = used.filter(k => now - all[k].last < 5 * 3600); return r.length ? r : used.length ? [used[0]] : ["claude"] }
    readonly property var listed: used.length ? used : ["claude"]          // the pop-up: every one with any use, latest first

    function pct(t, k) { var l = (all[t] || blank).limits[k]; return l && l.used_percentage !== undefined ? l.used_percentage : -1 }
    function shortText(t) { return pct(t, "five_hour") >= 0 ? Math.round(pct(t, "five_hour")) + "%" : fmt((all[t] || blank).output) }
    function fmt(n) { return n >= 999500 ? (n / 1e6).toFixed(1) + "M" : n >= 1e3 ? Math.round(n / 1e3) + "K" : String(n) }
    function resetText(t, k) {
        var l = (all[t] || blank).limits[k]; if (!l || !l.resets_at) return ""
        var m = Math.max(0, Math.round((l.resets_at - now) / 60)), h = Math.floor(m / 60), d = Math.floor(h / 24)
        return "resets in " + (d > 0 ? d + "d " + (h % 24) + "h" : h > 0 ? h + "h " + (m % 60) + "m" : m + "m")
    }

    toolTipMainText: shown.map(t => names[t]).join(" and ")
    toolTipSubText: shown.map(t => (shown.length > 1 ? names[t] + ": " : "") + (pct(t, "five_hour") >= 0 ? "5-hour limit " + shortText(t) + " used" : fmt(all[t].output) + " output tokens today")).join("\n")

    P5Support.DataSource {
        id: exec
        engine: "executable"
        interval: 60000
        connectedSources: [root.cmd]
        onNewData: (s, d) => { try { var j = JSON.parse(d.stdout); if (j.claude) root.all = j; root.now = Date.now() / 1000 } catch (e) {} }
    }

    readonly property var spark: [".....#.....", ".#...#...#.", "..#..#..#..", "...#.#.#...", "....###....", "###########", "....###....", "...#.#.#...", "..#..#..#..", ".#...#...#.", ".....#....."]
    readonly property var prompt: ["...........", ".##........", "..##.......", "...##......", "....##.....", "...##......", "..##.......", ".##........", "...........", ".....#####.", "..........."]
    readonly property var glyphs: ({ claude: spark, codex: prompt })

    compactRepresentation: MouseArea {
        // in a bar on the side of the screen things go under each other, shrunk if they're still too wide
        readonly property bool upright: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property real fit: upright ? Math.max(0.2, Math.min(1, (width - 4) / Math.max(1, row.width))) : 1
        readonly property real tall: row.implicitHeight * fit + Kirigami.Units.smallSpacing * 2
        Layout.minimumHeight: upright ? tall : 0; Layout.preferredHeight: upright ? tall : -1; Layout.maximumHeight: upright ? tall : Infinity
        Layout.minimumWidth: upright ? 0 : row.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: upright ? -1 : Layout.minimumWidth
        Layout.maximumWidth: upright ? Infinity : Layout.minimumWidth
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded
        Grid {
            id: row
            columns: parent.upright ? 1 : Math.max(1, root.shown.length); horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter; scale: parent.fit
            anchors.centerIn: parent
            spacing: 10
            Repeater {
                model: root.shown
                Grid {
                    required property string modelData
                    columns: row.parent.upright ? 1 : 2; horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
                    spacing: 5
                    Item {
                        width: 22; height: 22
                        Repeater {
                            model: 121
                            Rectangle {
                                required property int index
                                visible: root.glyphs[modelData][Math.floor(index / 11)][index % 11] === "#"
                                x: (index % 11) * 2 + 0.15; y: Math.floor(index / 11) * 2 + 0.15
                                width: 1.7; height: 1.7; radius: 0.85
                                color: Kirigami.Theme.highlightColor
                            }
                        }
                    }
                    Text {
                        text: root.shortText(modelData)
                        font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pointSize: 13
                        color: root.pct(modelData, "five_hour") >= 80 ? root.warn : Kirigami.Theme.textColor
                    }
                }
            }
        }
    }

    component Meter: ColumnLayout {
        property string title
        property string tool
        property string key
        readonly property real value: root.pct(tool, key)
        visible: value >= 0
        spacing: 4
        RowLayout {
            PC.Label { text: title; Layout.fillWidth: true }
            Text { text: Math.round(value) + "%"; font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pointSize: 16; color: Kirigami.Theme.textColor }
        }
        Item {
            implicitWidth: 30 * 9; implicitHeight: 27
            Repeater {
                model: 90
                Rectangle {
                    required property int index
                    readonly property int col: Math.floor(index / 3)
                    readonly property int lit: value <= 0 ? 0 : Math.max(1, Math.round(Math.min(100, value) / 100 * 30))
                    x: col * 9 + 1; y: (index % 3) * 9 + 1; width: 7; height: 7; radius: 3.5
                    color: col < lit && value >= 80 ? root.warn : col < lit && col === lit - 1 ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                    opacity: col < lit ? 1 : 0.18
                }
            }
        }
        PC.Label { text: root.resetText(tool, key); opacity: 0.6; font: Kirigami.Theme.smallFont }
    }

    fullRepresentation: Item {
        LayoutMirroring.enabled: false; LayoutMirroring.childrenInherit: true      // the same way round in every language: only some of it would flip
        Layout.preferredWidth: col.implicitWidth + 32
        Layout.preferredHeight: col.implicitHeight + 32
        Layout.minimumWidth: Layout.preferredWidth
        Layout.minimumHeight: Layout.preferredHeight
        ColumnLayout {
            id: col
            anchors.centerIn: parent
            spacing: 14
            Repeater {
                model: root.listed
                ColumnLayout {
                    id: sec
                    required property string modelData
                    required property int index
                    readonly property var u: root.all[modelData] || root.blank
                    spacing: 14
                    Rectangle { visible: sec.index > 0; Layout.fillWidth: true; implicitHeight: 1; color: Kirigami.Theme.textColor; opacity: 0.15 }
                    Kirigami.Heading { text: root.names[sec.modelData]; level: 3 }
                    Meter { title: "5-hour limit"; tool: sec.modelData; key: "five_hour" }
                    Meter { title: "Weekly limit"; tool: sec.modelData; key: "seven_day" }
                    PC.Label {
                        visible: root.pct(sec.modelData, "five_hour") < 0 && root.pct(sec.modelData, "seven_day") < 0
                        text: sec.modelData === "claude" ? "Limits appear once the status line\nis on and Claude has replied." : "Limits appear once Codex has replied."
                        opacity: 0.6
                    }
                    GridLayout {
                        columns: 2; columnSpacing: 24
                        PC.Label { text: "Output today"; Layout.fillWidth: true } PC.Label { text: root.fmt(sec.u.output) }
                        PC.Label { text: "Input today" } PC.Label { text: root.fmt(sec.u.input) }
                        PC.Label { text: "Cache reads" } PC.Label { text: root.fmt(sec.u.cached) }
                    }
                    PC.Label {
                        visible: sec.u.age !== null
                        text: "Limits updated " + (sec.u.age < 60 ? "just now" : sec.u.age < 3600 ? Math.round(sec.u.age / 60) + "m ago" : Math.round(sec.u.age / 3600) + "h ago")
                        opacity: 0.6; font: Kirigami.Theme.smallFont
                    }
                }
            }
        }
    }
}
