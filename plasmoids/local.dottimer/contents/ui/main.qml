import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC
import org.kde.kirigami as Kirigami
import org.kde.notification
import org.kde.notificationmanager as NM
import org.kde.plasma.plasma5support as P5Support
import org.kde.taskmanager as TaskManager

// Three tools in one widget, each on its own tab: Focus (work/break rounds), Timer (count down any
// length) and Stopwatch (with laps). They run independently; the bar shows whichever one is going.
// A fourth tab, Today, is screen time: which apps had your attention today, counted while the screen is unlocked.
// Dot Search can start and stop them ("timer 10m tea", "focus 50", "stopwatch") through the "remote" setting.
PlasmoidItem {
    id: root
    property int tab: 0                       // 0 focus, 1 timer, 2 stopwatch, 3 today
    property real now: Date.now()

    // Focus
    // the focus lengths and the break, from Dot Settings (kept to sensible bounds)
    readonly property var lengths: [Plasmoid.configuration.focusShort, Plasmoid.configuration.focusMid, Plasmoid.configuration.focusLong].map(m => Math.max(1, Math.min(240, m || 25)))
    readonly property int breakLen: Math.max(1, Math.min(60, Plasmoid.configuration.breakMin || 5))
    property int fMinutes: lengths[1]
    property bool fBreak: false
    property bool fRunning: false
    property real fEnd: 0
    property real fPaused: fMinutes * 60      // seconds left while paused
    readonly property real fTotal: fMinutes * 60
    readonly property real fLeft: fRunning ? (fEnd - now) / 1000 : fPaused
    readonly property bool fActive: fRunning || fPaused < fTotal

    // The tally: finished focus rounds per day (kept for a month), shown under the focus timer as a week of dot columns
    readonly property var log: { try { var l = JSON.parse(Plasmoid.configuration.focusLog || "{}"); return l && typeof l === "object" ? l : {} } catch (e) { return {} } }
    property string today: day(new Date())
    function day(d) { return Qt.formatDate(d, "yyyy-MM-dd") }
    function logRound(minutes) {
        var l = {}, cut = day(new Date(Date.now() - 31 * 86400000)), k = day(new Date())
        for (var x in log) if (x >= cut) l[x] = log[x]
        var e = l[k] || [0, 0]; l[k] = [e[0] + 1, e[1] + minutes]
        Plasmoid.configuration.focusLog = JSON.stringify(l); today = k
    }
    // the last seven days, oldest first: { n rounds, m minutes, letter, today }
    readonly property var week: {
        var out = [], t = new Date(today + "T12:00:00")
        for (var i = 6; i >= 0; i--) {
            var d = new Date(t.getTime() - i * 86400000), e = log[day(d)] || [0, 0]
            out.push({ n: e[0], m: e[1], letter: Qt.formatDate(d, "ddd").charAt(0), today: i === 0 })
        }
        return out
    }
    // days in a row with at least one round, up to today (or yesterday, if today has none yet)
    readonly property int streak: {
        var n = 0, t = new Date(today + "T12:00:00"), i = (log[today] || [0])[0] > 0 ? 0 : 1
        while ((log[day(new Date(t.getTime() - i * 86400000))] || [0])[0] > 0) { n++; i++ }
        return n
    }
    function minutesText(m) { return m >= 60 ? Math.floor(m / 60) + " h" + (m % 60 ? " " + m % 60 + " min" : "") : m + " min" }
    readonly property string tally: {
        var e = log[today] || [0, 0]
        var s = e[0] ? e[0] + (e[0] === 1 ? " round" : " rounds") + " today \u00b7 " + minutesText(e[1]) : "No rounds yet today"
        return s + (streak > 1 ? " \u00b7 " + streak + "-day streak" : "")
    }

    // Screen time: once a minute, a minute for the app whose window is active, unless the screen is locked (or the gap
    // since the last count says the laptop was asleep). Kept in memory and saved every five minutes; a week is kept.
    TaskManager.TasksModel { id: tasks; groupMode: TaskManager.TasksModel.GroupDisabled }
    readonly property string activeApp: {
        var i = tasks.activeTask; if (!i || !i.valid) return ""
        return tasks.data(i, TaskManager.AbstractTasksModel.AppName) || tasks.data(i, TaskManager.AbstractTasksModel.AppId) || ""
    }
    property var usage: { try { var l = JSON.parse(Plasmoid.configuration.screenLog || "{}"); return l && typeof l === "object" ? l : {} } catch (e) { return {} } }
    property double lastCount: Date.now()
    property int unsaved: 0
    function countScreen(locked) {
        var t = Date.now(), gap = t - lastCount; lastCount = t
        if (!Plasmoid.configuration.screenTime || locked || !activeApp || gap > 150000) return
        var k = day(new Date()), l = usage, d = l[k] || {}
        d[activeApp] = (d[activeApp] || 0) + Math.round(gap / 1000); l[k] = d
        usage = l; usageChanged(); today = k
        if (++unsaved >= 5) saveScreen()
    }
    function saveScreen() {
        var l = {}, cut = day(new Date(Date.now() - 7 * 86400000))
        for (var x in usage) if (x >= cut) l[x] = usage[x]
        Plasmoid.configuration.screenLog = JSON.stringify(l); unsaved = 0
    }
    Component.onDestruction: if (unsaved) saveScreen()
    P5Support.DataSource {
        id: lockCheck
        engine: "executable"
        readonly property string cmd: "busctl --user call org.freedesktop.ScreenSaver /ScreenSaver org.freedesktop.ScreenSaver GetActive 2>/dev/null"
        interval: 60000
        connectedSources: Plasmoid.configuration.screenTime ? [cmd] : []
        onNewData: (src, d) => root.countScreen(/true/.test(d.stdout || ""))
    }
    // today's apps, most used first: [{ name, s }]
    readonly property var todayApps: { var d = usage[today] || {}, out = []; for (var a in d) out.push({ name: a, s: d[a] }); return out.sort((x, y) => y.s - x.s) }
    readonly property int todayTotal: todayApps.reduce((n, a) => n + a.s, 0)
    function hm(s) { var m = Math.round(s / 60); return m >= 60 ? Math.floor(m / 60) + "h " + (m % 60) + "m" : m + " min" }

    // Dot Search's commands: only ones less than half a minute old (an old one is still saved after a restart)
    property double remoteDone: 0
    Connections {
        target: Plasmoid.configuration
        function onRemoteChanged() { root.remote(Plasmoid.configuration.remote) }
    }
    function remote(text) {
        var c; try { c = JSON.parse(text || "{}") } catch (e) { return }
        if (!c.at || c.at <= remoteDone || Date.now() - c.at > 30000) return
        remoteDone = c.at
        if (c.do === "timer") { tSet(c.min); tLabel = c.label || ""; tToggle(); tab = 1 }
        else if (c.do === "focus") { fSet(c.min, !!c.brk); fToggle(); tab = 0 }
        else if (c.do === "stopwatch") { if (!sRunning) sToggle(); tab = 2 }
        else if (c.do === "stop") {
            if (c.what === "timer") tSet(tMinutes)
            else if (c.what === "focus") fSet(lengths[1], false)
            else if (c.what === "stopwatch" && sRunning) sToggle()
        }
    }

    // Timer
    property string tLabel: ""                // what it's for ("tea"), from Dot Search
    property real tMinutes: 10                // can be part of one: Dot Search's "timer 30s"
    property bool tRunning: false
    property real tEnd: 0
    property real tPaused: tMinutes * 60
    readonly property real tTotal: tMinutes * 60
    readonly property real tLeft: tRunning ? (tEnd - now) / 1000 : tPaused
    readonly property bool tActive: tRunning || tPaused < tTotal

    // Stopwatch
    property bool sRunning: false
    property real sStart: 0
    property real sBanked: 0                  // ms from earlier runs before the last pause
    property var laps: []                     // [{ n, split, total }] newest first, in ms
    readonly property real sElapsed: sBanked + (sRunning ? now - sStart : 0)
    readonly property bool sActive: sRunning || sElapsed > 0

    readonly property var names: ["Focus", "Timer", "Stopwatch", "Today"]
    readonly property var glyphs: [
        ["###########", ".#.......#.", ".#.......#.", "..#.....#..", "...#...#...", "....#.#....", "...#...#...", "..#.....#..", ".#.......#.", ".#.......#.", "###########"],
        ["...#####...", "..#.....#..", ".#...#...#.", "#....#....#", "#....#....#", "#....###..#", "#.........#", "#.........#", ".#.......#.", "..#.....#..", "...#####..."],
        ["....###....", ".....#.....", "...#####...", "..#.....#..", ".#...#...#.", ".#...#...#.", ".#...##..#.", ".#.......#.", ".#.......#.", "..#.....#..", "...#####..."]
    ]
    function running(m) { return !![fRunning, tRunning, sRunning][m] }
    function active(m) { return !![fActive, tActive, sActive][m] }
    // the one the bar shows: the open tab if it's in use, otherwise the first one that is
    readonly property int shown: active(tab) ? tab : fActive ? 0 : tActive ? 1 : sActive ? 2 : tab < 3 ? tab : 0
    function shownText(m) { return m === 0 ? fmt(fLeft) : m === 1 ? fmt(tLeft) : fmtWatch(sElapsed, false) }

    function fmt(s) {
        s = Math.max(0, Math.ceil(s))
        var h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, sec = String(s % 60).padStart(2, "0")
        return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + sec : Math.floor(s / 60) + ":" + sec
    }
    function fmtWatch(ms, tenths) {
        var s = Math.floor(ms / 1000), h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, sec = String(s % 60).padStart(2, "0")
        if (h > 0) return h + ":" + String(m).padStart(2, "0") + ":" + sec
        return m + ":" + sec + (tenths ? "." + Math.floor(ms / 100) % 10 : "")
    }
    function tick() { now = Date.now() }

    function fSet(m, brk) { fRunning = false; fMinutes = m; fBreak = brk; fPaused = m * 60 }
    function fToggle() { tick(); if (fRunning) { fPaused = fLeft; fRunning = false } else { if (fPaused <= 0) fPaused = fTotal; fEnd = now + fPaused * 1000; fRunning = true } }
    function tSet(m) { tRunning = false; tMinutes = Math.max(1 / 60, Math.min(600, m)); tPaused = tMinutes * 60; tLabel = "" }
    function tToggle() { tick(); if (tRunning) { tPaused = tLeft; tRunning = false } else { if (tPaused <= 0) tPaused = tTotal; tEnd = now + tPaused * 1000; tRunning = true } }
    function sToggle() { tick(); if (sRunning) { sBanked = sElapsed; sRunning = false } else { sStart = now; sRunning = true } }
    function sLap() { tick(); var t = sElapsed, prev = laps.length ? laps[0].total : 0; laps = [{ n: laps.length + 1, split: t - prev, total: t }].concat(laps) }
    function sReset() { sRunning = false; sBanked = 0; laps = [] }
    function toggle(m) { if (m === 0) fToggle(); else if (m === 1) tToggle(); else sToggle() }
    // The focus round and the timer, saved for the window glow's progress ring (Dot Glow reads them every few seconds)
    function publish() {
        var c = Plasmoid.configuration
        c.focusEnd = String(fRunning ? Math.round(fEnd) : 0); c.focusTotal = Math.round(fTotal); c.focusLeft = Math.round(Math.max(0, fPaused))
        c.focusRunning = fRunning; c.focusBreak = fBreak
        c.timerEnd = String(tRunning ? Math.round(tEnd) : 0); c.timerTotal = Math.round(tTotal); c.timerLeft = Math.round(Math.max(0, tPaused)); c.timerRunning = tRunning
    }
    onTRunningChanged: publish()
    onTPausedChanged: publish()
    onTMinutesChanged: publish()
    onFRunningChanged: publish()
    onFPausedChanged: publish()
    onFMinutesChanged: publish()
    onFBreakChanged: publish()

    // Quiet focus: a focus round turns on Do Not Disturb until its end, and the break (or stopping) turns it off again,
    // but only if it was this that turned it on. Ending at the round's end means it lapses by itself if Plasma restarts.
    NM.Settings { id: nm; live: true }
    property bool quietByUs: false
    readonly property bool wantQuiet: Plasmoid.configuration.focusQuiet && fRunning && !fBreak
    function inhibited() { var t = nm.notificationsInhibitedUntil; return !!t && !isNaN(t.getTime()) && t.getTime() > Date.now() }
    function quiet() {
        if (wantQuiet && (quietByUs || !inhibited())) { nm.notificationsInhibitedUntil = new Date(fEnd + 1000); nm.save(); quietByUs = true }
        else if (!wantQuiet && quietByUs) { if (inhibited()) { nm.notificationsInhibitedUntil = undefined; nm.save() } quietByUs = false }
    }
    onWantQuietChanged: quiet()

    // Focus dimming: during a focus round the other windows fade a little (the Dot Focus Dim effect, switched through
    // its setting in kwinrc). Also switched off when the widget starts, in case Plasma restarted mid-round.
    readonly property bool wantDim: Plasmoid.configuration.focusDim && fRunning && !fBreak
    function dim(on) {
        sh.run("kwriteconfig6 --file kwinrc --group Effect-framework_dots_focusdim --key Active " + (on ? "true" : "false")
             + "; busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects loadEffect s framework_dots_focusdim >/dev/null 2>&1"
             + "; busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects reconfigureEffect s framework_dots_focusdim >/dev/null 2>&1; true")
    }
    P5Support.DataSource { id: sh; engine: "executable"; onNewData: (src, d) => disconnectSource(src); function run(c) { connectSource(c) } }
    onWantDimChanged: dim(wantDim)
    Component.onCompleted: dim(false)
    function notify(title, text) { note.title = title; note.text = text; note.sendEvent() }

    toolTipMainText: active(shown) ? names[shown] + (shown === 0 && fBreak ? " · Break" : "") : "Focus · Timer · Stopwatch"
    toolTipSubText: active(shown) ? shownText(shown) + (running(shown) ? "" : " · paused") : "Middle-click to start"

    // Each tick lands just after the next whole second (or tenth, while the stopwatch is on screen) of
    // whatever is on display, so every second shows for exactly a second instead of 0.5 to 1.5.
    readonly property bool anyRunning: fRunning || tRunning || sRunning
    readonly property bool fine: expanded && tab === 2 && sRunning
    function nextDelay() {
        var step = fine ? 100 : 1000
        var m = running(shown) ? shown : fRunning ? 0 : tRunning ? 1 : 2
        var ms = m === 2 ? step - sElapsed % step : ((m === 0 ? fLeft : tLeft) * 1000) % step || step
        return Math.max(20, Math.round(ms) + 10)
    }
    function schedule() { if (!anyRunning) { ticker.stop(); return } tick(); ticker.interval = nextDelay(); ticker.restart() }
    onAnyRunningChanged: schedule()
    onFineChanged: schedule()
    onShownChanged: schedule()
    onFEndChanged: { schedule(); publish(); if (wantQuiet) quiet() }
    onTEndChanged: { schedule(); publish() }
    onSStartChanged: schedule()
    Timer {
        id: ticker
        repeat: false
        onTriggered: {
            root.schedule()
            if (root.fRunning && root.fLeft <= 0) {
                var was = root.fBreak
                if (!was) root.logRound(root.fMinutes)
                var e = root.log[root.today] || [1, root.fMinutes]
                root.notify(was ? "Break over" : "Focus done", was ? "Ready for another round?"
                            : "Round " + e[0] + " today, " + root.minutesText(e[1]) + (root.streak > 1 ? ", day " + root.streak + " in a row" : "") + ". Time for a break.")
                root.fSet(was ? root.lengths[1] : root.breakLen, !was)
            }
            if (root.tRunning && root.tLeft <= 0) {
                root.notify(root.tLabel ? "Time for " + root.tLabel : "Timer done", root.fmt(root.tTotal) + " is up.")
                root.tSet(root.tMinutes)
            }
        }
    }
    Notification { id: note; componentName: "plasma_workspace"; eventId: "notification"; iconName: "clock" }
    onExpandedChanged: { if (root.expanded) today = day(new Date()); if (root.expanded && tab < 3 && !active(tab) && shown !== tab) tab = shown }

    compactRepresentation: MouseArea {
        Layout.minimumWidth: row.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: m => { if (m.button === Qt.MiddleButton) root.toggle(root.shown); else root.expanded = !root.expanded }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 5
            DotIcon { rows: root.glyphs[root.shown]; color: root.running(root.shown) ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor; anchors.verticalCenter: parent.verticalCenter }
            Text { visible: root.active(root.shown); text: root.shownText(root.shown); font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pointSize: 13; color: Kirigami.Theme.textColor; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    fullRepresentation: Item {
        Layout.preferredWidth: col.implicitWidth + 24
        Layout.preferredHeight: col.implicitHeight + 24
        Layout.minimumWidth: Layout.preferredWidth
        Layout.minimumHeight: Layout.preferredHeight

        component BigTime: Text { font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pointSize: 30; color: Kirigami.Theme.textColor; Layout.alignment: Qt.AlignHCenter }
        component Caption: PC.Label { opacity: 0.6; Layout.alignment: Qt.AlignHCenter }

        ColumnLayout {
            id: col
            anchors.centerIn: parent
            spacing: 10

            // Tabs: the open one is full strength with accent dots under it; a dot beside a name means it's running
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 18
                Repeater {
                    model: root.names
                    MouseArea {
                        id: tabItem
                        required property int index
                        required property string modelData
                        readonly property bool open: root.tab === index
                        implicitWidth: lbl.implicitWidth + (live.visible ? live.width + 5 : 0)
                        implicitHeight: lbl.implicitHeight + 8
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true
                        onClicked: root.tab = index
                        PC.Label { id: lbl; text: tabItem.modelData; opacity: tabItem.open ? 1 : tabItem.containsMouse ? 0.8 : 0.5 }
                        Rectangle { id: live; visible: root.running(tabItem.index) && !tabItem.open; width: 5; height: 5; radius: 2.5; color: Kirigami.Theme.highlightColor; x: lbl.implicitWidth + 5; anchors.verticalCenter: lbl.verticalCenter }
                        Row {
                            visible: tabItem.open
                            anchors.horizontalCenter: lbl.horizontalCenter; y: lbl.implicitHeight + 3
                            spacing: 3
                            Repeater { model: 3; Rectangle { width: 4; height: 4; radius: 2; color: Kirigami.Theme.highlightColor } }
                        }
                    }
                }
            }

            // the pages, each centred; the box is as big as the biggest so switching tabs doesn't resize the popup
            Item {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: Math.max(p0.implicitWidth, p1.implicitWidth, p2.implicitWidth, p3.implicitWidth)
                implicitHeight: Math.max(p0.implicitHeight, p1.implicitHeight, p2.implicitHeight, p3.implicitHeight)

                // Focus
                ColumnLayout {
                    id: p0; visible: root.tab === 0; anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.top
                    spacing: 8
                    Caption { text: (root.fBreak ? "Break" : "Work") + (root.fActive && !root.fRunning ? " · paused" : "") }
                    BigTime { text: root.fmt(root.fLeft) }
                    DotBar { cols: 26; rows: 4; pitch: 8; value: 1 - root.fLeft / root.fTotal; Layout.alignment: Qt.AlignHCenter }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        PC.Button { text: root.fRunning ? "Pause" : root.fActive ? "Resume" : "Start"; onClicked: root.fToggle() }
                        PC.Button { text: "Reset"; enabled: root.fActive; onClicked: root.fSet(root.fMinutes, root.fBreak) }
                    }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        Repeater {
                            model: root.lengths
                            PC.ToolButton { required property int modelData; text: modelData + " min"; checked: !root.fBreak && root.fMinutes === modelData; onClicked: root.fSet(modelData, false) }
                        }
                        PC.ToolButton { text: "Break " + root.breakLen; checked: root.fBreak && root.fMinutes === root.breakLen; onClicked: root.fSet(root.breakLen, true) }
                    }
                    // the week's rounds: a column of dots a day (one per round, up to six), today in the accent colour
                    Row {
                        visible: Plasmoid.configuration.showWeek
                        Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 4
                        spacing: 12
                        Repeater {
                            model: root.week
                            Column {
                                required property var modelData
                                spacing: 3
                                Repeater {
                                    model: 6
                                    Grid {
                                        id: round
                                        required property int index
                                        readonly property bool lit: 5 - index < modelData.n
                                        columns: Plasmoid.configuration.dense ? 2 : 1; spacing: 0.75
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        opacity: lit ? 1 : 0.15
                                        Repeater {
                                            model: round.columns * round.columns
                                            Rectangle {
                                                width: round.columns === 2 ? 2.125 : 5; height: width; radius: width / 2
                                                color: round.lit && modelData.today ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                                            }
                                        }
                                    }
                                }
                                PC.Label {
                                    text: modelData.letter; font: Kirigami.Theme.smallFont
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    opacity: modelData.today ? 0.9 : 0.45
                                }
                            }
                        }
                    }
                    Caption { visible: Plasmoid.configuration.showWeek; text: root.tally; font: Kirigami.Theme.smallFont }
                }

                // Timer
                ColumnLayout {
                    id: p1; visible: root.tab === 1; anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.top
                    spacing: 8
                    Caption { text: (root.tLabel ? root.tLabel + " \u00b7 " : "") + (root.tRunning ? "Ends at " + Qt.formatTime(new Date(root.tEnd), Qt.locale().timeFormat(Locale.ShortFormat)) : root.tActive ? "Paused" : "Set a time") }
                    BigTime { text: root.fmt(root.tLeft) }
                    DotBar { cols: 26; rows: 4; pitch: 8; value: 1 - root.tLeft / root.tTotal; Layout.alignment: Qt.AlignHCenter }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        PC.Button { text: root.tRunning ? "Pause" : root.tActive ? "Resume" : "Start"; onClicked: root.tToggle() }
                        PC.Button { text: "Reset"; enabled: root.tActive; onClicked: root.tSet(root.tMinutes) }
                    }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        PC.ToolButton { text: "−"; enabled: !root.tActive && root.tMinutes > 1; onClicked: root.tSet(Math.ceil(root.tMinutes) - 1); PC.ToolTip.text: "1 minute less"; PC.ToolTip.visible: hovered; PC.ToolTip.delay: 600 }
                        Repeater {
                            model: [5, 10, 30, 60]
                            PC.ToolButton { required property int modelData; text: modelData < 60 ? modelData + " min" : "1 h"; checked: root.tMinutes === modelData; onClicked: root.tSet(modelData) }
                        }
                        PC.ToolButton { text: "+"; enabled: !root.tActive; onClicked: root.tSet(Math.floor(root.tMinutes) + 1); PC.ToolTip.text: "1 minute more"; PC.ToolTip.visible: hovered; PC.ToolTip.delay: 600 }
                    }
                }

                // Stopwatch: the bar sweeps once a minute
                ColumnLayout {
                    id: p2; visible: root.tab === 2; anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.top
                    spacing: 8
                    Caption { text: !root.sActive ? "Ready" : (root.laps.length ? "Lap " + (root.laps.length + 1) : "Running") + (root.sRunning ? "" : " · paused") }
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        readonly property bool tenths: root.sElapsed < 3600000
                        BigTime { id: watchMain; text: root.fmtWatch(root.sElapsed, false) }
                        Item {
                            visible: parent.tenths; width: 12; height: watchMain.height
                            Rectangle { width: 5; height: 5; radius: 2.5; color: Kirigami.Theme.textColor; x: 3; y: watchMain.baselineOffset - height }
                        }
                        BigTime { visible: parent.tenths; text: Math.floor(root.sElapsed / 100) % 10; opacity: 0.55 }
                    }
                    DotBar { cols: 26; rows: 4; pitch: 8; value: (root.sElapsed % 60000) / 60000; Layout.alignment: Qt.AlignHCenter }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        PC.Button { text: root.sRunning ? "Pause" : root.sActive ? "Resume" : "Start"; onClicked: root.sToggle() }
                        PC.Button {
                            text: root.sRunning ? "Lap" : "Reset"
                            enabled: root.sActive
                            onClicked: root.sRunning ? root.sLap() : root.sReset()
                        }
                    }
                    // newest three laps: number, that lap's time, running total
                    GridLayout {
                        Layout.alignment: Qt.AlignHCenter
                        columns: 3; columnSpacing: 22; rowSpacing: 1
                        visible: root.laps.length > 0
                        Repeater {
                            model: root.laps.slice(0, 3).reduce((out, l) => out.concat(["Lap " + l.n, root.fmtWatch(l.split, true), root.fmtWatch(l.total, true)]), [])
                            PC.Label {
                                required property string modelData
                                required property int index
                                text: modelData; font: Kirigami.Theme.smallFont
                                opacity: index % 3 === 1 ? 0.9 : 0.55
                                Layout.alignment: index % 3 === 0 ? Qt.AlignLeft : Qt.AlignRight
                            }
                        }
                    }
                }

                // Today: screen time, the apps that had your attention, most first, as dot bars
                ColumnLayout {
                    id: p3; visible: root.tab === 3; anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.top
                    spacing: 6
                    Caption { text: Plasmoid.configuration.screenTime ? "Screen time today" : "Screen time is off" }
                    BigTime { text: { var m = Math.round(root.todayTotal / 60); return m < 60 ? m + " min" : Math.floor(m / 60) + "h " + (m % 60) + "m" } opacity: Plasmoid.configuration.screenTime ? 1 : 0.4 }
                    Repeater {
                        model: root.todayApps.slice(0, 5)
                        RowLayout {
                            required property var modelData
                            spacing: 10; Layout.alignment: Qt.AlignHCenter
                            PC.Label { text: modelData.name; elide: Text.ElideRight; Layout.preferredWidth: 80; font: Kirigami.Theme.smallFont }
                            DotBar { cols: 12; rows: 1; pitch: 8; value: modelData.s / Math.max(1, root.todayApps[0].s); Layout.alignment: Qt.AlignVCenter }
                            PC.Label { text: root.hm(modelData.s); Layout.preferredWidth: 60; horizontalAlignment: Text.AlignRight; font: Kirigami.Theme.smallFont; opacity: 0.7 }
                        }
                    }
                    Caption { visible: Plasmoid.configuration.screenTime && root.todayApps.length === 0; text: "Nothing counted yet" }
                    Caption { text: "Counted while unlocked.\nStays on this computer."; font: Kirigami.Theme.smallFont; horizontalAlignment: Text.AlignHCenter }
                    PC.CheckBox {
                        Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 4
                        text: "Count screen time"; font: Kirigami.Theme.smallFont
                        checked: Plasmoid.configuration.screenTime
                        onToggled: Plasmoid.configuration.screenTime = checked
                    }
                }
            }
        }
    }
}
