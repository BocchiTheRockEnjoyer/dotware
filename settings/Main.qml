// Dot Settings: one window for the parts of Dotware that used to need a terminal. Each switch runs
// `framework-dots-settings set ...`, which writes the same setting the installer does and applies it straight away.
// What Plasma already has a good page for (the wallpaper, widgets, shortcuts, Alt+Tab, fonts) is explained here,
// with a button that opens the right page, rather than copied.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

QQC2.ApplicationWindow {
    id: app
    title: "Dot Settings"
    width: 900; height: 640
    minimumWidth: 720; minimumHeight: 480
    visible: false                    // shown once named, below
    color: Kirigami.Theme.backgroundColor
    font.family: "Space Mono"

    readonly property color ink: Kirigami.Theme.textColor
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property bool lightNow: Kirigami.Theme.backgroundColor.hslLightness > 0.5
    readonly property color accentText: lightNow ? Qt.darker(accent, 1.55) : accent      // for words: the plain accent is hard to read on light grey
    readonly property string tool: '"$HOME/.local/bin/framework-dots-settings"'
    property var s: ({})              // the current settings, from `framework-dots-settings get`
    property bool loaded: false
    property int busy: 0
    property string message: ""
    property int page: 0
    // updates: the newest version on GitHub, and the one installed (asked for when the Updates page first opens)
    property var upd: ({})
    property string updState: ""        // "", "checking", "updating", "error"
    property string updError: ""
    readonly property bool updNewer: !!upd.latest && upd.latest !== upd.installed
    function checkUpdates() {
        updState = "checking"; updError = ""
        run(tool + " update check", (code, out, err) => {
            var o = {}; out.split("\n").forEach(l => { var i = l.indexOf("="); if (i > 0) o[l.slice(7, i)] = l.slice(i + 1) })
            upd = o; updState = code === 0 ? "" : "error"; updError = code === 0 ? "" : (err.trim() || "Couldn't reach GitHub.")
        })
    }
    function updateNow() {
        updState = "updating"; updError = ""
        run(tool + " update now", (code, out, err) => {
            if (code !== 0) { updState = "error"; updError = err.trim() || "The update didn't finish."; return }
            // the new version may bring a new Dot Settings: open that one on this page
            run("setsid " + tool + " open Updates >/dev/null 2>&1 &", () => reopened.start())
        })
    }
    onPageChanged: {
        if (pages[page] === "Updates" && !upd.latest && updState === "") checkUpdates()
        if (pages[page] === "Doctor") checkHealth()
        if (pages[page] === "Looks") loadLooks()
    }

    // the Looks page: every look, [{ name, ready, set: { key: value } }]
    property var looks: []
    function loadLooks() {
        run(tool + " look json", (code, out) => { try { looks = JSON.parse(out) } catch (e) { looks = [] } })
        run(tool + " look rules", (code, out) => { try { var r = JSON.parse(out); rules = r.rules; ruleOn = r.on } catch (e) {} })
    }
    // the looks that switch by themselves: [{ when: "18:00-23:00" | "monitor" | "battery", look: name }], and the one on now
    property var rules: []
    property var ruleOn: null
    function setRules(list) { rules = list; look("rules", JSON.stringify(list)) }
    function setRule(i, change) { setRules(rules.map((r, n) => n === i ? Object.assign({}, r, change) : r)) }
    function quote(t) { return "'" + String(t).replace(/'/g, "'\\''") + "'" }
    // is this look the one on now? (what isn't on this computer doesn't count, nor the mode while it switches by itself)
    function lookOn(l) {
        return loaded && Object.keys(l.set).every(k => s[k] === undefined || s[k] === "none" || (k === "mode" && s["mode.auto"] !== "off" && s["mode.auto"] !== "none")
                                                       || s[k].toLowerCase() === l.set[k].toLowerCase())
    }
    function look(verb, name, done) {
        busy++; message = ""
        run(tool + " look " + verb + (name ? " " + quote(name) : ""), (code, out, err) => {
            busy--
            message = err.trim() || (code !== 0 ? "That didn't work." : "")
            refresh(); loadLooks(); if (done && code === 0) done(out.trim())
        })
    }

    // the Doctor page: framework-dots-doctor's checks, one per line: status, what, found, fix
    property var health: []
    property bool checking: false
    function checkHealth() {
        checking = true
        run(tool + " doctor", (code, out) => {
            health = out.split("\n").filter(l => l.indexOf("\t") > 0).map(l => l.split("\t"))
            checking = false
        })
    }
    function healthFix(fix) {
        if (fix === "reinstall") { page = pages.indexOf("Updates"); updateNow() }
        else if (fix === "plasma") run("systemctl --user restart plasma-plasmashell", () => checkHealth())
        else if (fix.indexOf("unit:") === 0) run("systemctl --user restart '" + fix.slice(5).replace(/'/g, "") + "'", () => checkHealth())
        else if (fix.indexOf("fx:") === 0) run(fix.slice(3).split(",").filter(x => /^[a-z]+$/.test(x)).map(x => tool + " set fx." + x + " on").join("; ") || "true", () => checkHealth())
        else if (fix === "script:gaps") run(tool + " set gaps on", () => checkHealth())
        else if (fix === "krunner") run("systemctl --user daemon-reload; systemctl --user try-restart plasma-krunner; true", () => checkHealth())
        else if (fix === "fonts") run("fc-cache -f \"$HOME/.local/share/fonts\"", () => checkHealth())
        else if (fix === "charge") run(tool + " charge-apply", () => checkHealth())
        else if (fix === "extras") page = pages.indexOf("Updates")
    }
    readonly property var healthColour: ({ ok: "#7fb069", warn: "#f6aa3c", bad: "#ed4646" })      // the title bar buttons' colours

    // extras that need the password once (system-extras.sh): what's missing here, and which ones are ticked
    property var xMissing: []
    property var xPick: ({})
    property string xState: ""          // "", "installing", "error", "done"
    property string xMsg: ""
    readonly property var xText: ({
        dictation: ["Dictation", "Installs whisper-cpp, ydotool and wl-clipboard, for Super+H."],
        typing: ["Let dictation type", "A udev rule, so ydotool can type the words into the window you're using."],
        fan: ["Let dictation start the fan", "A udev rule that gives your account this Framework laptop's fan speed, and nothing else."],
        glass: ["Glass Dolphin", "Installs Kvantum, for Dolphin's frosted-glass sidebar and toolbar."],
        titlebars: ["Dotted title bars", "Installs KDE's Aurorae engine, and switches the dotted title bars on."],
        charge: ["Battery charge limit", "A udev rule, so the battery pop-up can stop charging at 80%. On a Framework laptop, also a kernel option that turns on the kernel's standard charge limit."],
        speakers: ["EasyEffects", "Installs EasyEffects, for speaker presets."],
        fastfetch: ["fastfetch", "Installs the program that shows your computer's details in the terminal."],
        touchpad: ["Haptic touchpad", "A udev rule, so Dot Settings can set the touchpad's click force and haptic strength."]
    })
    function checkExtras() {
        run(tool + " extras check", (code, out) => {
            var m = out.replace(/^extras\.missing=/, "").trim(); xMissing = m ? m.split(/\s+/) : []
        })
    }
    function installExtras(list) {
        var items = list || xMissing.filter(k => xPick[k] !== false)
        if (!items.length) return
        xState = "installing"; xMsg = ""
        run(tool + " extras install " + items.join(" "), (code, out, err) => {
            xState = code === 0 ? "done" : "error"
            xMsg = code === 0 ? "Done." : (err.trim() || "That didn't work.")
            checkExtras(); refresh()
        })
    }

    // ---- running commands ----
    P5Support.DataSource {
        id: sh
        engine: "executable"
        property var cbs: ({})
        onNewData: (src, d) => {
            var cb = cbs[src]; delete cbs[src]; disconnectSource(src)
            if (cb) cb(d["exit code"], String(d.stdout || ""), String(d.stderr || ""))
        }
    }
    function run(cmd, cb) { var c = cmd; while (sh.cbs[c] !== undefined) c += " "; sh.cbs[c] = cb || null; sh.connectSource(c) }
    function refresh() {
        var at = onScreen
        run(tool + at + " get", (code, out) => {
            if (at !== onScreen) return          // you've picked another screen since
            var silent = "Plasma isn't answering. This window tries again by itself."
            if (code !== 0) { message = silent; return }
            if (message === silent) message = ""
            var o = {}
            out.split("\n").forEach(l => { var i = l.indexOf("="); if (i > 0) o[l.slice(0, i)] = l.slice(i + 1) })
            s = o; loaded = true
        })
    }
    function set(key, value, done) {
        busy++; message = ""
        run(tool + (key === "wallpaper" || key.indexOf("wp.") === 0 ? onScreen : "") + " set " + key + " " + quote(value), (code, out, err) => {
            busy--
            if (code !== 0) message = err.trim() || "That didn't work."
            refresh(); if (done) done(code)
        })
    }
    Timer { id: reopened; interval: 1200; onTriggered: Qt.quit() }      // once the new window is up
    function kcm(name) { run("systemsettings " + name + " >/dev/null 2>&1 &") }
    function on(key) { return s[key] === "on" }
    Component.onCompleted: {
        // Wayland names a window by its program (qml) and organisation; this makes it framework.dots.qml, which the
        // Dot Settings menu entry claims (StartupWMClass), so it gets its own name and icon in the dock
        Qt.application.domain = "dots.framework"; Qt.application.name = "Dot Settings"
        visible = true
        refresh(); checkExtras(); loadLooks()
        // `framework-dots-settings open Colours` opens on that section
        var a = Qt.application.arguments, i = pages.indexOf(a[a.length - 1])
        if (i >= 0) page = i
    }

    TextEdit { id: clip; visible: false }
    function copy(t) { clip.text = t; clip.selectAll(); clip.copy(); message = "Copied: " + t }

    // ---- pieces ----
    readonly property var glyphs: ({
        open:   ["...####", ".....##", "....#.#", "...#..#", "..#....", ".#.....", "#......"],
        copy:   ["#####..", "#...#..", "#.#####", "#.#...#", "###...#", "..#...#", "..#####"],
        edit:   [".....##", "....###", "...###.", "..###..", ".###...", "##.....", "#......"],
        folder: ["###....", "#..####", "#.....#", "#.....#", "#.....#", "#.....#", "#######"],
        picker: ["...#...", "...#...", "..###..", ".#####.", ".#####.", ".#####.", "..###.."],
        down:   ["...#...", "...#...", "#..#..#", ".#.#.#.", "..###..", "...#...", "#######"],
        up:     ["...#...", "..###..", ".#.#.#.", "#..#..#", "...#...", "...#...", "...#..."],
        bin:    ["..###..", "#######", ".#...#.", ".#.#.#.", ".#.#.#.", ".#...#.", ".#####."],
        key:    ["..###..", "..#.#..", "..###..", "...#...", "...##..", "...#...", "...##.."]
    })
    // a button with a dotted icon
    // (its words are in `label`, not `text`: KDE's button style would draw `text` a second time underneath)
    component DotButton: QQC2.Button {
        id: db
        property var glyph: []
        property string label
        implicitWidth: row.implicitWidth + 28; implicitHeight: Math.max(row.implicitHeight + 14, 32)
        Accessible.name: label
        contentItem: Item {
            RowLayout {
                id: row
                anchors.centerIn: parent; spacing: 7
                DotGlyph { visible: db.glyph.length > 0; rows: db.glyph; dot: 2.4; color: db.enabled ? app.ink : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.4); Layout.alignment: Qt.AlignVCenter }
                QQC2.Label { text: db.label; opacity: db.enabled ? 1 : 0.4; Layout.alignment: Qt.AlignVCenter }
            }
        }
    }
    // Which screen the wallpaper settings are about: -1 is all of them. Plasma numbers them; their names come from where they are.
    property int wallScreen: -1
    readonly property string onScreen: wallScreen < 0 ? "" : " --screen " + wallScreen
    readonly property var screensNow: (s.screens || "").split("|").filter(l => l !== "").map(l => {
        var [n, x, y, w, h] = l.split(" ").map(Number), it = Qt.application.screens.find(c => c.virtualX === x && c.virtualY === y)
        return { n: n, name: "Screen " + (n + 1) + (it && it.name ? " (" + it.name + ")" : "") }
    })
    onScreensNowChanged: if (wallScreen >= 0 && loaded && !screensNow.some(c => c.n === wallScreen)) { wallScreen = -1; refresh() }        // unplugged
    // My video, web pages and scenes: the ones you have in Wallpaper Engine, and a button for any other file
    readonly property bool scene: s.wallpaper === "scene"
    readonly property bool webPage: s.wallpaper === "web" || scene        // (a scene is played by a web page, and has the same settings)
    readonly property var filmKeys: ({ video: "wp.Video", web: "wp.Web", scene: "wp.Scene" })
    readonly property string filmName: scene ? "scene" : webPage ? "page" : "video"
    readonly property bool film: s.wallpaper === "video" || webPage
    property var films: []
    property bool filmsRead: false
    property string kind: "video"        // what's being chosen
    function plain(t) { return t.replace(/&/g, "&amp;").replace(/</g, "&lt;") }
    function link(p) { return p ? "file://" + p.split("/").map(encodeURIComponent).join("/") : "" }
    function pickFilm(what) {
        kind = what; films = []; filmsRead = false; filmBox.open()
        run(tool + ({ web: " webpages", scene: " scenes" }[what] || " videos"), (code, out) => {
            try { films = JSON.parse(out) } catch (e) { films = [] }
            filmsRead = true
            if (!films.length && filmBox.visible) { filmBox.close(); filmFile.open() }
        })
    }
    // the wallpaper needs a moment to find out that something can't be shown
    function setFilm(key, value) { set(key, value, code => { if (code === 0) filmLook.restart() }) }
    Timer { id: filmLook; interval: 3500; onTriggered: app.refresh() }
    Timer { interval: 20000; repeat: true; running: app.visible && app.film && app.pages[app.page] === "Desktop"; onTriggered: if (app.busy === 0) app.refresh() }
    FileDialog {
        id: filmFile
        title: ({ web: "Choose a web page", scene: "Choose a scene (scene.pkg)" })[app.kind] || "Choose a video"
        nameFilters: app.kind === "scene" ? ["Scenes (*.pkg scene.json)"] : app.kind === "web" ? ["Web pages (*.html *.htm)"] : ["Videos (*.mp4 *.m4v *.webm *.mkv *.mov *.avi *.wmv *.MP4 *.MOV)", "All files (*)"]
        onAccepted: app.setFilm(app.filmKeys[app.kind], decodeURIComponent(String(selectedFile).replace(/^file:\/\//, "")))
    }
    QQC2.Dialog {
        id: filmBox
        anchors.centerIn: parent; width: Math.min(app.width - 60, 780); height: app.height - 70
        modal: true; padding: 14
        title: !app.filmsRead ? "Looking…" : "Your Wallpaper Engine " + ({ web: "web pages (", scene: "scenes (" }[app.kind] || "videos (") + app.films.length + ")"
        contentItem: ColumnLayout {
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                QQC2.TextField { id: filmFind; placeholderText: "Find by name"; Layout.fillWidth: true }
                DotButton { label: "Another file"; glyph: app.glyphs.folder; onClicked: { filmBox.close(); filmFile.open() } }
            }
            GridView {
                id: filmGrid
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                readonly property int across: Math.max(2, Math.floor(width / 170))
                cellWidth: Math.floor(width / across); cellHeight: 146
                QQC2.ScrollBar.vertical: QQC2.ScrollBar {}
                model: app.films.filter(f => f.title.toLowerCase().indexOf(filmFind.text.trim().toLowerCase()) >= 0)
                delegate: QQC2.ItemDelegate {
                    id: fd
                    required property var modelData
                    width: filmGrid.cellWidth - 8; height: filmGrid.cellHeight - 8; padding: 5
                    Accessible.name: modelData.title
                    highlighted: app.s[app.filmKeys[app.kind]] === modelData.file
                    contentItem: ColumnLayout {
                        spacing: 4
                        Image {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            source: app.link(fd.modelData.preview); fillMode: Image.PreserveAspectCrop; clip: true
                            asynchronous: true; sourceSize.width: 320
                        }
                        QQC2.Label { text: fd.modelData.title; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 12; Layout.fillWidth: true }
                    }
                    onClicked: { filmBox.close(); app.setFilm(app.filmKeys[app.kind], modelData.file) }
                }
            }
        }
    }
    // the settings a page's or scene's maker gave it (options.py in the wallpaper): the ones that show now
    readonly property string optPage: webPage ? s[filmKeys[s.wallpaper]] || "" : ""
    property var optRows: []
    property var optValues: ({})
    property bool optChanged: false
    property string optError: ""
    onOptPageChanged: { optBox.close(); optRows = []; optValues = {}; optChanged = false; if (optPage !== "") options("list") }
    // One at a time, in order: quick clicks would overtake each other, and what's saved wouldn't be what you see
    property var optQueue: []
    property bool optBusy: false
    function options(verb, rest) { optQueue.push([optPage, verb, rest || ""]); if (!optBusy) optNext() }
    function optNext() {
        optBusy = optQueue.length > 0
        if (!optBusy) return
        var [page, verb, rest] = optQueue.shift()
        run(tool + " options " + verb + " " + quote(page) + rest, (code, out, err) => {
            var last = !optQueue.some(q => q[0] === page)
            optNext()
            if (page !== optPage) return
            if (code !== 0 || last) optError = code === 0 ? "" : err.trim() || "That didn't work."
            if (!last) return
            if (code !== 0) { optValues = Object.assign({}, optValues); return }        // the switch goes back
            var r; try { r = JSON.parse(out) } catch (e) { return }
            var v = {}; r.rows.forEach(o => v[o.key] = o.value)
            optValues = v; optChanged = r.changed
            // a new list only when others show now: it would lose your place, and the box you're typing in
            if (r.rows.map(o => o.key).join("\n") !== optRows.map(o => o.key).join("\n")) { var y = optList.contentY; optRows = r.rows; optList.contentY = Math.max(0, Math.min(y, optList.contentHeight - optList.height)) }
        })
    }
    function setOption(key, value) { options("set", " " + quote(key) + " " + quote(value)) }
    QQC2.Dialog {
        id: optBox
        anchors.centerIn: parent; width: Math.min(app.width - 60, 700); height: Math.min(app.height - 70, 190 + optList.contentHeight)
        modal: true; padding: 14
        title: "The " + app.filmName + "'s own settings"
        onOpened: { optFind.text = ""; app.options("list") }
        contentItem: ColumnLayout {
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                QQC2.TextField { id: optFind; visible: app.optRows.length > 12; placeholderText: "Find a setting"; Layout.fillWidth: true }
                QQC2.Label { visible: !optFind.visible; text: app.s["wp.Title"] || ""; textFormat: Text.PlainText; elide: Text.ElideRight; opacity: 0.6; Layout.fillWidth: true }
                DotButton { label: "Put back"; enabled: app.optChanged; onClicked: putBack.open() }
                DotButton { label: "Done"; onClicked: optBox.close() }
            }
            QQC2.Label {
                visible: text !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; color: app.optError ? app.healthColour.bad : app.healthColour.warn; textFormat: Text.PlainText
                text: app.optError || (app.s.paused === "on" ? "It's paused, because you're on battery. Changes show once it plays again." : "")
            }
            ListView {
                id: optList
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 12; boundsBehavior: Flickable.StopAtBounds
                QQC2.ScrollBar.vertical: QQC2.ScrollBar { id: optBar }
                ScrollOnly { parent: optList; anchors.fill: parent; z: 5; list: optList }
                readonly property string wanted: optFind.visible ? optFind.text.trim().toLowerCase() : ""
                model: wanted === "" ? app.optRows : app.optRows.filter(o => o.kind !== "title" && o.name.toLowerCase().indexOf(wanted) >= 0)
                delegate: RowLayout {
                    id: od
                    required property var modelData
                    readonly property var value: { var v = app.optValues[modelData.key]; return v === undefined ? modelData.value : v }
                    width: optList.width - optBar.width - 6; spacing: Kirigami.Units.largeSpacing
                    QQC2.Label {
                        Layout.fillWidth: true; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: od.modelData.name
                        readonly property bool heading: od.modelData.kind === "title"
                        font.bold: heading; color: heading ? app.accentText : app.ink; topPadding: heading ? 10 : 0
                    }
                    Loader {
                        Layout.alignment: Qt.AlignVCenter
                        sourceComponent: ({ bool: optSwitch, slider: optSlider, color: optColour, combo: optChoice, textinput: optText, file: optFile, folder: optFile })[od.modelData.kind] || null
                    }
                    Component { id: optSwitch; QQC2.Switch { Accessible.name: od.modelData.name; checked: od.value === true; onToggled: app.setOption(od.modelData.key, checked ? "on" : "off") } }
                    Component {
                        id: optSlider
                        RowLayout {
                            function show(v) { return String(Number(Number(v).toFixed(4))) }
                            QQC2.Slider {
                                id: os; implicitWidth: 180; Accessible.name: od.modelData.name
                                from: od.modelData.low; to: od.modelData.high; stepSize: od.modelData.step; value: od.value
                                onPressedChanged: if (!pressed) send()
                                onMoved: if (!pressed) later.restart()          // arrow keys
                                function send() { later.stop(); if (value !== od.value) app.setOption(od.modelData.key, String(value)) }
                                Timer { id: later; interval: 400; onTriggered: os.send() }
                            }
                            QQC2.TextField {
                                id: on; implicitWidth: 74; horizontalAlignment: Text.AlignRight; Accessible.name: od.modelData.name
                                text: parent.show(os.value)
                                onEditingFinished: { var n = Number(text.replace(",", ".")); if (text.trim() !== "" && isFinite(n) && n !== Number(parent.show(od.value))) app.setOption(od.modelData.key, String(n)); text = Qt.binding(() => parent.show(os.value)) }
                            }
                        }
                    }
                    Component {
                        id: optColour
                        QQC2.Button {
                            implicitWidth: 74; implicitHeight: 32; Accessible.name: od.modelData.name + ", " + od.value
                            Rectangle { anchors.fill: parent; anchors.margins: 7; radius: 3; color: String(od.value); border.width: 1; border.color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.35) }
                            onClicked: {
                                var key = od.modelData.key, was = String(od.value)       // (the row may be gone when the colour window closes)
                                app.run("kdialog --title 'Colour' --getcolor --default " + app.quote(was), (code, out) => {
                                    var h = out.trim(); if (code === 0 && /^#[0-9a-fA-F]{6}$/.test(h) && h.toLowerCase() !== was) app.setOption(key, h) })
                            }
                        }
                    }
                    Component {
                        id: optChoice
                        QQC2.ComboBox { implicitWidth: 220; Accessible.name: od.modelData.name; model: od.modelData.labels; currentIndex: od.value; onActivated: i => app.setOption(od.modelData.key, String(i)) }
                    }
                    Component {
                        id: optFile
                        RowLayout {
                            readonly property bool folder: od.modelData.kind === "folder"
                            QQC2.Button {
                                implicitWidth: Math.min(220, fileName.implicitWidth + 28); Accessible.name: od.modelData.name
                                contentItem: QQC2.Label { id: fileName; textFormat: Text.PlainText; elide: Text.ElideMiddle; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: od.value ? String(od.value).split("/").pop() : "Choose…" }
                                onClicked: {
                                    var key = od.modelData.key, from = od.value ? app.quote(od.value) : '"$HOME"'
                                    app.run("kdialog --title " + (parent.folder ? "'Choose a folder' --getexistingdirectory " + from
                                        : "'Choose a file' --getopenfilename " + from + " " + app.quote("Files it can use (" + od.modelData.ends.map(e => "*" + e + " *" + e.toUpperCase()).join(" ") + ")")), (code, out) => {
                                        var f = out.replace(/\n$/, ""); if (code === 0 && f) app.setOption(key, f) })
                                }
                            }
                            QQC2.Button { visible: !!od.value; text: "×"; implicitWidth: 34; Accessible.name: "Clear " + od.modelData.name; onClicked: app.setOption(od.modelData.key, "") }
                        }
                    }
                    Component {
                        id: optText
                        QQC2.TextField { implicitWidth: 260; maximumLength: 2000; Accessible.name: od.modelData.name; text: String(od.value); onEditingFinished: if (text !== String(od.value)) app.setOption(od.modelData.key, text) }
                    }
                }
            }
        }
    }
    Kirigami.PromptDialog {
        id: putBack
        title: "Put them all back?"
        subtitle: "Every setting of this " + app.filmName + " goes back to how its maker left it. What you changed is forgotten."
        standardButtons: Kirigami.Dialog.Ok | Kirigami.Dialog.Cancel
        onAccepted: app.options("reset")
    }
    property string dropping: ""        // the look about to be deleted
    Kirigami.PromptDialog {
        id: dropLook
        title: "Delete this look?"
        subtitle: "\"" + app.dropping + "\" goes for good. How things look now stays as it is."
        standardButtons: Kirigami.Dialog.Ok | Kirigami.Dialog.Cancel
        onAccepted: app.look("delete", app.dropping)
    }
    // a dotted rule: a row of dots in the accent colour that dither out to the right, like the glow
    component DotRule: Item {
        implicitHeight: 6; Layout.fillWidth: true
        Row {
            spacing: 3
            Repeater {
                model: Math.floor(parent.parent.width / 7)
                Rectangle {
                    required property int index
                    readonly property real t: index / Math.max(1, parent.parent.width / 7)
                    readonly property real b: [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5][index % 16] / 16
                    width: 4; height: 4; radius: 2; color: app.accent
                    opacity: b > (1 - t) * 1.15 - 0.15 ? 0 : 0.9
                }
            }
        }
    }
    // Lies over something that scrolls and takes the wheel, so it only ever scrolls. KDE's sliders, choices and number boxes would
    // take it instead when they pass under the pointer, and change. Clicks go through.
    component ScrollOnly: MouseArea {
        id: so
        property Flickable list
        property real aim: 0
        acceptedButtons: Qt.NoButton
        function within(y) { return Math.max(list.originY, Math.min(y, list.originY + list.contentHeight - list.height)) }
        onWheel: w => {
            if (w.pixelDelta.y) { glide.stop(); list.contentY = within(list.contentY - w.pixelDelta.y) }        // a touchpad
            else { aim = within((glide.running ? aim : list.contentY) - w.angleDelta.y * 0.6); glide.restart() }
        }
        NumberAnimation { id: glide; target: so.list; property: "contentY"; to: so.aim; duration: 120; easing.type: Easing.OutCubic }
    }
    component Heading: QQC2.Label {
        Layout.fillWidth: true; Layout.topMargin: Kirigami.Units.largeSpacing * 2
        font.pixelSize: 13; font.bold: true; font.letterSpacing: 1.5; color: app.accentText
        text: ""
    }
    component Hint: QQC2.Label {
        Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.65; font.pixelSize: 12; textFormat: Text.StyledText
    }
    // one setting: a name and a line about it on the left, its control on the right
    component Setting: RowLayout {
        id: row
        property string name
        property string about
        default property alias control: holder.data
        Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing
        ColumnLayout {
            Layout.fillWidth: true; spacing: 2
            QQC2.Label { text: row.name; Layout.fillWidth: true; wrapMode: Text.Wrap }
            QQC2.Label { visible: row.about !== ""; text: row.about; Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.6; font.pixelSize: 12; textFormat: Text.StyledText }
        }
        Item { id: holder; implicitWidth: childrenRect.width; implicitHeight: childrenRect.height; Layout.alignment: Qt.AlignVCenter }
    }
    // a widget's own option (framework-dots-settings "w.WIDGET.KEY"); the row shows only when that widget is on a bar or the desktop
    component WSetting: Setting {
        id: ws
        property string wkey
        visible: app.loaded && app.s[wkey] !== undefined
        Toggle { key: ws.wkey }
    }
    component WChoice: Setting {
        id: wc
        property string wkey
        property var values: []
        property var names: []        // what to call them, if not the value itself
        property string unit: ""
        visible: app.loaded && app.s[wkey] !== undefined
        QQC2.ComboBox {
            model: wc.names.length ? wc.names : wc.values.map(v => v + wc.unit)
            currentIndex: wc.values.findIndex(v => String(v) === String(app.s[wc.wkey]))
            displayText: currentIndex >= 0 ? currentText : app.s[wc.wkey] === "mixed" ? "Mixed" : (app.s[wc.wkey] || "") + wc.unit
            enabled: app.busy === 0
            onActivated: i => app.set(wc.wkey, wc.values[i])
        }
    }
    component WNumber: Setting {
        id: wn
        property string wkey
        property int from: 1
        property int to: 240
        visible: app.loaded && app.s[wkey] !== undefined
        RowLayout {
            spacing: 6
            QQC2.SpinBox {
                id: sb
                from: wn.from; to: wn.to; editable: true
                value: Number(app.s[wn.wkey]) || wn.from
                onValueModified: wait.restart()
                Timer { id: wait; interval: 700; onTriggered: app.set(wn.wkey, sb.value) }    // once you stop clicking
            }
            QQC2.Label { text: "min"; opacity: 0.65 }
        }
    }
    component Toggle: QQC2.Switch {
        property string key
        checked: app.on(key)
        enabled: app.loaded && app.busy === 0
        onToggled: app.set(key, checked ? "on" : "off")
    }
    // Where to change something in Plasma, and a button that opens that page
    component PlasmaPage: Setting {
        id: pp
        property string kcmName
        property string button: "Open"
        DotButton { label: pp.button; glyph: app.glyphs.open; onClicked: app.kcm(pp.kcmName) }
    }
    component Steps: ColumnLayout {
        property var lines: []
        Layout.fillWidth: true; spacing: 3
        Repeater {
            model: parent.lines
            RowLayout {
                required property string modelData
                required property int index
                Layout.fillWidth: true; spacing: 8
                Rectangle { width: 5; height: 5; radius: 2.5; color: app.accent; Layout.alignment: Qt.AlignTop; Layout.topMargin: 7 }
                QQC2.Label { text: modelData; Layout.fillWidth: true; wrapMode: Text.Wrap; textFormat: Text.StyledText; font.pixelSize: 13 }
            }
        }
    }

    // ---- layout: sections on the left, the open one on the right ----
    readonly property var pages: ["Looks", "Power", "Windows", "Colours", "Desktop", "Bar", "Dictation", "Terminal", "Shortcuts", "Touchpad", "Updates", "Doctor"]
    // 11 by 11, like the bar's icons
    readonly property var icons: [
        // two cards, one behind the other
        ["...########", "...#......#", "...#......#", "########..#", "#......#..#", "#......#..#", "#......#..#", "#......####", "#......#...", "#......#...", "########..."],
        // a battery
        ["....###....", "..#######..", "..#.....#..", "..#.....#..", "..#.....#..", "..#.###.#..", "..#.###.#..", "..#.###.#..", "..#.###.#..", "..#.....#..", "..#######.."],
        // a window
        ["###########", "#.......#.#", "###########", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "###########"],
        // a drop of colour
        [".....#.....", ".....#.....", "....###....", "...#####...", "..#######..", "..#######..", ".#########.", ".#########.", ".#########.", "..#######..", "...#####..."],
        // a screen
        ["###########", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "###########", ".....#.....", ".....#.....", "...#####..."],
        // the bar and a pop-up
        ["###########", "###########", "...........", "....#######", "....#.....#", "....#.....#", "....#.....#", "....#.....#", "....#.....#", "....#.....#", "....#######"],
        // a microphone
        ["....###....", "....###....", "....###....", "....###....", ".#..###..#.", ".#..###..#.", ".#.......#.", "..#.....#..", "...#####...", ".....#.....", "...#####..."],
        // a terminal
        ["###########", "#.........#", "#.........#", "#.#.......#", "#..#......#", "#...#.....#", "#..#......#", "#.#..####.#", "#.........#", "#.........#", "###########"],
        // a keyboard
        ["...........", "###########", "#.........#", "#.#.#.#.#.#", "#.........#", "#.#.#.#.#.#", "#.........#", "#..#####..#", "#.........#", "###########", "..........."],
        // a touchpad
        ["###########", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "###########", "#....#....#", "#....#....#", "###########"],
        // an arrow down
        [".....#.....", ".....#.....", ".....#.....", ".....#.....", ".#...#...#.", "..#..#..#..", "...#.#.#...", "....###....", ".....#.....", "...........", "###########"],
        // a first-aid cross
        ["....###....", "....###....", "....###....", "....###....", "###########", "###########", "###########", "....###....", "....###....", "....###....", "....###...."]
    ]

    RowLayout {
        anchors.fill: parent; spacing: 0
        Rectangle {
            Layout.fillHeight: true; Layout.preferredWidth: 210
            color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.04)
            ColumnLayout {
                anchors { fill: parent; margins: Kirigami.Units.largeSpacing * 1.5 }
                spacing: 4
                QQC2.Label { text: "DOT SETTINGS"; font.pixelSize: 15; font.bold: true; font.letterSpacing: 2 }
                DotRule { Layout.bottomMargin: Kirigami.Units.largeSpacing }
                Repeater {
                    model: app.pages
                    QQC2.ItemDelegate {
                        id: tab
                        required property string modelData
                        required property int index
                        Layout.fillWidth: true
                        visible: modelData !== "Touchpad" || (app.s.touchpad || "none") !== "none"
                        text: modelData
                        highlighted: app.page === index
                        contentItem: RowLayout {
                            spacing: 10
                            Item {
                                implicitWidth: 22; implicitHeight: 22; Layout.alignment: Qt.AlignVCenter
                                DotGlyph { anchors.centerIn: parent; rows: app.icons[tab.index]; dot: 1.7; color: tab.highlighted ? Kirigami.Theme.highlightedTextColor : app.ink }
                            }
                            QQC2.Label { text: tab.modelData; color: tab.highlighted ? Kirigami.Theme.highlightedTextColor : app.ink; Layout.fillWidth: true }
                        }
                        onClicked: { app.page = index; app.message = "" }
                    }
                }
                Item { Layout.fillHeight: true }
                QQC2.Label {
                    Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 11; opacity: 0.5
                    text: "Changes apply straight away. The uninstaller undoes them too."
                }
            }
        }
        Rectangle { Layout.fillHeight: true; width: 1; color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.08) }

        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 0
            Rectangle {
                visible: app.message !== ""
                Layout.fillWidth: true; implicitHeight: msg.implicitHeight + 16
                color: Qt.rgba(app.accent.r, app.accent.g, app.accent.b, 0.15)
                QQC2.Label { id: msg; anchors { fill: parent; margins: 8; leftMargin: 16 } text: app.message; wrapMode: Text.Wrap; verticalAlignment: Text.AlignVCenter }
            }
            QQC2.ScrollView {
                id: scroll
                Layout.fillWidth: true; Layout.fillHeight: true
                contentWidth: availableWidth
                contentHeight: stack.height
                ScrollOnly { parent: scroll; anchors.fill: parent; z: 5; list: scroll.contentItem }
                // A StackLayout is as tall as its tallest page, so every page used to scroll as far as the longest one.
                // It takes the open page's height instead.
                StackLayout {
                    id: stack
                    readonly property Item open: currentIndex >= 0 && currentIndex < children.length ? children[currentIndex] : null
                    width: scroll.availableWidth
                    height: open ? open.implicitHeight : 0
                    currentIndex: app.page
                    onCurrentIndexChanged: scroll.contentItem.contentY = 0      // each page opens at its top

                    // ---------------- Looks ----------------
                    Page {
                        title: "Looks"
                        Hint { text: "A look is your whole setup under one name: the colours, wallpaper, glow, gaps, animations, boards, layouts and what the bar shows. Pick one to switch to it, or type <tt>look</tt> in Dot Search." }
                        Flow {
                            Layout.fillWidth: true; Layout.topMargin: 6; spacing: 12
                            Repeater {
                                model: app.looks
                                QQC2.AbstractButton {
                                    id: card
                                    required property var modelData
                                    readonly property bool current: app.lookOn(modelData)
                                    width: 172; height: 142
                                    enabled: app.loaded && app.busy === 0; hoverEnabled: true
                                    Accessible.name: modelData.name
                                    onClicked: if (!current) app.look("use", modelData.name)
                                    background: Rectangle {
                                        radius: 6
                                        color: card.current ? Qt.rgba(app.accent.r, app.accent.g, app.accent.b, 0.14) : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, card.hovered ? 0.07 : 0.04)
                                        border.width: 1; border.color: card.current || card.visualFocus ? app.accent : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.14)
                                    }
                                    contentItem: Item {
                                        LookPicture { x: 6; y: 6; width: parent.width - 12; height: 92; set: card.modelData.set; wallpaper: app.s.wallpaper || "dots" }
                                        QQC2.Label {
                                            anchors { left: parent.left; right: bin.visible ? bin.left : parent.right; bottom: parent.bottom; margins: 10 }
                                            text: card.modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight; font.bold: card.current
                                        }
                                        QQC2.ToolButton {
                                            id: bin
                                            visible: !card.modelData.ready && (card.hovered || hovered)
                                            anchors { right: parent.right; bottom: parent.bottom; margins: 4 }
                                            width: 28; height: 28
                                            Accessible.name: "Delete " + card.modelData.name
                                            QQC2.ToolTip.visible: hovered; QQC2.ToolTip.text: "Delete"
                                            onClicked: { app.dropping = card.modelData.name; dropLook.open() }
                                            DotGlyph { anchors.centerIn: parent; rows: app.glyphs.bin; dot: 2.1 }
                                        }
                                    }
                                }
                            }
                        }
                        Setting {
                            visible: app.s["look.before"] === "yes"
                            name: "Go back"
                            about: "To how everything was before the last look you picked."
                            QQC2.Button { text: "Undo"; enabled: app.busy === 0; onClicked: app.look("undo") }
                        }
                        Heading { text: "SAVE YOURS" }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 6
                            QQC2.Label { text: "Save how everything looks now" }
                            RowLayout {
                                QQC2.TextField { id: lookName; placeholderText: "Work"; maximumLength: 40; implicitWidth: 220; onAccepted: if (keep.enabled) keep.clicked() }
                                QQC2.Button {
                                    id: keep
                                    readonly property bool again: app.looks.some(l => !l.ready && l.name.toLowerCase() === lookName.text.trim().toLowerCase())
                                    text: again ? "Replace" : "Save"
                                    enabled: app.loaded && app.busy === 0 && lookName.text.trim() !== ""
                                    onClicked: app.look("save", lookName.text, () => lookName.text = "")
                                }
                            }
                        }
                        Heading { text: "BY ITSELF" }
                        Hint {
                            text: "Looks can switch by themselves. The highest one that applies is used, and when none does, everything goes back to how it was. "
                                + "Anything you change yourself in the meantime stays."
                        }
                        Repeater {
                            model: app.rules
                            RowLayout {
                                id: rule
                                required property var modelData
                                required property int index
                                readonly property bool timed: modelData.when.indexOf(":") > 0
                                readonly property bool current: !!app.ruleOn && app.ruleOn.when === modelData.when && app.ruleOn.look === modelData.look
                                Layout.fillWidth: true; spacing: 8; enabled: app.busy === 0
                                Rectangle { width: 8; height: 8; radius: 4; color: rule.current ? app.accent : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.2); Accessible.name: rule.current ? "On now" : "Not now" }
                                QQC2.ComboBox {
                                    readonly property var values: ["times", "monitor", "battery"]
                                    model: app.s.battery === "no" ? ["Between", "With a second screen"] : ["Between", "With a monitor", "On battery"]
                                    implicitWidth: 190
                                    currentIndex: rule.timed ? 0 : values.indexOf(rule.modelData.when)
                                    onActivated: i => app.setRule(rule.index, { when: i === 0 ? "18:00-23:00" : values[i] })
                                }
                                component RuleTime: QQC2.SpinBox {       // in steps of a quarter of an hour
                                    property int part
                                    visible: rule.timed; implicitWidth: 100; from: 0; to: 95; wrap: true
                                    value: { var t = (rule.modelData.when.split("-")[part] || "0:0").split(":"); return Number(t[0]) * 4 + Math.floor(Number(t[1]) / 15) }
                                    textFromValue: v => String(Math.floor(v / 4)).padStart(2, "0") + ":" + String(v % 4 * 15).padStart(2, "0")
                                    onValueModified: ruleApply.restart()
                                }
                                RuleTime { id: fromAt; part: 0 }
                                QQC2.Label { visible: rule.timed; text: "and" }
                                RuleTime { id: toAt; part: 1 }
                                Timer {
                                    id: ruleApply; interval: 900
                                    onTriggered: if (fromAt.value !== toAt.value) app.setRule(rule.index, { when: fromAt.textFromValue(fromAt.value) + "-" + toAt.textFromValue(toAt.value) })
                                }
                                QQC2.ComboBox {
                                    Layout.fillWidth: true; Layout.minimumWidth: 110
                                    model: app.looks.map(l => l.name)
                                    currentIndex: app.looks.findIndex(l => l.name.toLowerCase() === rule.modelData.look.toLowerCase())
                                    displayText: currentIndex < 0 ? rule.modelData.look + " (gone)" : currentText
                                    onActivated: i => app.setRule(rule.index, { look: app.looks[i].name })
                                }
                                QQC2.ToolButton {
                                    visible: rule.index > 0; implicitWidth: 28; implicitHeight: 28
                                    Accessible.name: "Move up"; QQC2.ToolTip.visible: hovered; QQC2.ToolTip.text: "Move up"
                                    onClicked: { var l = app.rules.slice(); l.splice(rule.index - 1, 0, l.splice(rule.index, 1)[0]); app.setRules(l) }
                                    DotGlyph { anchors.centerIn: parent; rows: app.glyphs.up; dot: 2.1 }
                                }
                                QQC2.ToolButton {
                                    implicitWidth: 28; implicitHeight: 28
                                    Accessible.name: "Remove"; QQC2.ToolTip.visible: hovered; QQC2.ToolTip.text: "Remove"
                                    onClicked: app.setRules(app.rules.filter((r, n) => n !== rule.index))
                                    DotGlyph { anchors.centerIn: parent; rows: app.glyphs.bin; dot: 2.1 }
                                }
                            }
                        }
                        QQC2.Button {
                            text: "Add a time or place"; enabled: app.loaded && app.busy === 0 && app.looks.length > 0 && app.rules.length < 12
                            onClicked: app.setRules(app.rules.concat([{ when: "18:00-23:00", look: app.looks[app.looks.length - 1].name }]))
                        }
                        Heading { text: "SHARE" }
                        Setting {
                            name: "Your looks are small files"
                            about: "Send one to somebody, or add one you were given. A look can only change the settings above, nothing else on your computer."
                            RowLayout {
                                DotButton {
                                    label: "Add…"; glyph: app.glyphs.down; enabled: app.busy === 0
                                    onClicked: app.run("kdialog --title 'Add a look' --getopenfilename \"$HOME\" 'Dotware looks (*.json)'", (code, out) => {
                                        if (code === 0 && out.trim()) app.look("import", out.trim(), name => app.message = "Added: " + name) })
                                }
                                DotButton {
                                    label: "Open folder"; glyph: app.glyphs.folder
                                    onClicked: app.run('d="${XDG_CONFIG_HOME:-$HOME/.config}/framework-dots/looks"; mkdir -p "$d"; xdg-open "$d" >/dev/null 2>&1 &')
                                }
                            }
                        }
                    }

                    // ---------------- Power ----------------
                    Page {
                        title: "Power"
                        Hint { text: "Pick how Dotware treats your battery. Each mode sets the few things that cost power; you can still change any of them on the other pages." }
                        Repeater {
                            model: [["laptop", "Laptop", "Easy on the battery. The wallpaper runs at 20 frames a second and stops on battery, and the glow updates twice a second once settled."],
                                    ["pc", "PC", "Smoothest, for a computer that's always plugged in. The wallpaper runs at 60 frames a second and never stops for the battery, and the glow updates 8 times a second."],
                                    ["auto", "Auto", "Laptop on battery, PC when plugged in. It switches by itself a few seconds after the charger goes in or out."]]
                            QQC2.AbstractButton {
                                id: pm
                                required property var modelData
                                readonly property bool current: app.s["power.auto"] === "on" ? modelData[0] === "auto" : app.s.power === modelData[0]
                                visible: modelData[0] !== "auto" || app.s.battery !== "no"
                                Layout.fillWidth: true; implicitHeight: pmCol.implicitHeight + 28
                                enabled: app.loaded && app.busy === 0
                                hoverEnabled: true
                                onClicked: if (!current) app.set("power", modelData[0])
                                background: Rectangle {
                                    radius: 6
                                    color: pm.current ? Qt.rgba(app.accent.r, app.accent.g, app.accent.b, 0.14) : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, pm.hovered ? 0.07 : 0.04)
                                    border.width: 1; border.color: pm.current ? app.accent : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.14)
                                }
                                contentItem: RowLayout {
                                    spacing: 14
                                    Rectangle {
                                        Layout.leftMargin: 14; Layout.alignment: Qt.AlignVCenter
                                        width: 14; height: 14; radius: 7; color: "transparent"; border.width: 2; border.color: pm.current ? app.accent : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.4)
                                        Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: app.accent; visible: pm.current }
                                    }
                                    ColumnLayout {
                                        id: pmCol
                                        Layout.fillWidth: true; Layout.rightMargin: 14; spacing: 4
                                        QQC2.Label { text: pm.modelData[1]; font.bold: true }
                                        QQC2.Label { text: pm.modelData[2]; Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.65; font.pixelSize: 12 }
                                    }
                                }
                            }
                        }
                        Hint {
                            visible: app.loaded && app.s.power === "custom" && app.s["power.auto"] !== "on"
                            text: "Your settings are a mix of both right now (you changed some yourself). Pick one to set them all."
                        }
                        Hint {
                            visible: app.loaded && app.s.battery === "no" && app.s.power !== "pc"
                            text: "This computer has no battery, so PC mode suits it."
                        }
                        Setting {
                            visible: app.loaded && app.s.battery !== "no"
                            name: "60 Hz on battery"
                            about: "The built-in screen drops to 60 Hz when you unplug and goes back to its fastest when you plug in. Saves about half a watt (half an hour a charge on a Framework 13)."
                            Toggle { key: "hz60" }
                        }
                        Heading { text: "BATTERY"; visible: app.loaded && (app.s.charge || "none") !== "none" }
                        Setting {
                            visible: app.loaded && (app.s.charge || "none") !== "none"
                            name: "Stop charging at"
                            about: app.s.charge === "firmware" ? "A Framework laptop keeps this in its firmware setup: press F2 while it starts, then <b>Advanced</b> → <b>Battery Charge Limit</b>. It holds even while the laptop is off."
                                 : app.s.charge === "setup" ? "This needs a one-time setup with your password: Updates → Extras → Battery charge limit."
                                 : "Keeping the battery below full when you're mostly plugged in helps it last for years. The battery pop-up has an 80% switch too."
                            QQC2.ComboBox {
                                visible: app.s.charge !== "firmware"
                                readonly property var values: ["100", "90", "80", "70", "60"]
                                model: ["No limit", "90%", "80%", "70%", "60%"]; implicitWidth: 220
                                currentIndex: values.indexOf(String(app.s.charge))
                                displayText: currentIndex < 0 ? (app.s.charge === "setup" ? "Needs setup" : app.s.charge + "%") : currentText
                                enabled: app.loaded && app.busy === 0 && app.s.charge !== "setup"
                                onActivated: i => app.set("charge", values[i] === "100" ? "off" : values[i])
                            }
                        }
                        Heading { text: "WHAT USES POWER" }
                        Steps { lines: [
                            "<b>The moving wallpaper</b> is the biggest: about 3 W on a Framework 13 while it's showing. It pauses by itself behind windows that cover the desktop.",
                            "<b>The window glow</b> is about half a watt. Switch it off on the Windows page.",
                            "<b>Move with the beat</b> listens to the music while it plays (Desktop page).",
                            "<b>Pulse to music</b> redraws the glow on every beat while music plays, up to about 1 W (Windows page)."
                        ] }
                    }

                    // ---------------- Windows ----------------
                    Page {
                        title: "Windows"
                        Heading { text: "WINDOW GLOW" }
                        Setting {
                            name: "Glow around the window you're using"
                            about: "A band of dots in your accent colour. It flies over when you switch windows, follows a window you drag, and fills up while the Focus Timer runs. About half a watt."
                            Toggle { key: "glow" }
                        }
                        Setting {
                            name: "Updates per second"
                            about: "How often the settled glow redraws its ripple. Fewer save battery; it still moves smoothly when it flies or follows a window."
                            enabled: app.on("glow")
                            QQC2.SpinBox {
                                from: 1; to: 10; editable: true
                                value: Number(app.s["glow.fps"] || 2)
                                enabled: app.loaded && app.busy === 0
                                onValueModified: glowFpsApply.restart()
                                Timer { id: glowFpsApply; interval: 600; onTriggered: app.set("glow.fps", parent.value) }
                            }
                        }
                        Setting {
                            name: "Pulse to music"
                            about: "While music plays, the band swells with each beat. It listens to the sound going to your speakers, on this computer only. Costs up to about 1 W while music plays."
                            enabled: app.on("glow")
                            QQC2.ComboBox {
                                readonly property var values: ["off", "on", "ac"]
                                model: ["Off", "On", "Only when plugged in"]; implicitWidth: 220
                                currentIndex: Math.max(0, values.indexOf(app.s["glow.beat"] || "off"))
                                enabled: app.loaded && app.busy === 0
                                onActivated: i => app.set("glow.beat", values[i])
                            }
                        }
                        Setting {
                            name: "Gaps between tiled windows"
                            about: "For windows you tile with Super + arrow keys, so the glow has room. Tiles you set up yourself with Super+Shift+T keep their own padding."
                            Toggle { key: "gaps" }
                        }
                        Setting {
                            name: "Gap size"
                            about: "In pixels."
                            enabled: app.on("gaps")
                            QQC2.SpinBox {
                                from: 0; to: 40; editable: true
                                value: Number(app.s.gap || 10)
                                enabled: app.loaded && app.busy === 0
                                onValueModified: gapApply.restart()
                                Timer { id: gapApply; interval: 600; onTriggered: app.set("gap", parent.value) }
                            }
                        }
                        Heading { text: "ANIMATIONS" }
                        Hint { text: "Switch one off and KDE's own animation takes its place." }
                        Setting { name: "Windows form from dots and dissolve"; about: "When they open and close."; Toggle { key: "fx.dissolve" } }
                        Setting { name: "Minimize pours into the dock"; Toggle { key: "fx.minimize" } }
                        Setting { name: "Maximize breaks into dots"; about: "While a window grows or shrinks."; Toggle { key: "fx.maximize" } }
                        Setting { name: "Dot Wipe between desktops"; about: "The old windows sweep away as dots and the new ones form behind."; Toggle { key: "fx.desktops" } }
                        Heading { text: "LOOK" }
                        Setting { name: "Dotted Alt+Tab cards"; about: "Off: KDE's own switcher."; Toggle { key: "alttab" } }
                        Setting { name: "Dotted title bars"; about: "Close, maximise and minimise fill red, green and yellow on hover, in GTK 4 apps and browsers too. Off: KDE's Breeze."; Toggle { key: "titlebars" } }
                        Heading { text: "IN PLASMA'S SETTINGS" }
                        PlasmaPage { name: "Alt+Tab"; about: "Other switchers and their options."; kcmName: "kcm_kwintabbox" }
                        PlasmaPage { name: "Title bars"; about: "Other window decorations, border size, and which buttons."; kcmName: "kcm_kwindecoration" }
                        PlasmaPage { name: "Other effects"; about: "Every desktop effect, including the ones above."; kcmName: "kcm_kwin_effects" }
                    }

                    // ---------------- Colours ----------------
                    Page {
                        title: "Colours"
                        Heading { text: "ACCENT COLOUR" }
                        Hint { text: "Recolours the icons, widgets, windows, terminal looks, wallpapers and Floorp theme. Open apps like Floorp and btop need reopening." }
                        Flow {
                            Layout.fillWidth: true; Layout.topMargin: 6; spacing: 10
                            Repeater {
                                model: [["orange", "#f3531a"], ["red", "#ff3b3b"], ["pink", "#ff4fa3"], ["purple", "#a970ff"], ["blue", "#4c8dff"],
                                        ["cyan", "#22d3ee"], ["green", "#39d353"], ["lime", "#39ff14"], ["yellow", "#ffd60a"], ["white", "#f2f2f2"]]
                                QQC2.AbstractButton {
                                    id: sw
                                    required property var modelData
                                    readonly property bool current: String(app.s.accent || "").toLowerCase() === modelData[1]
                                    width: 54; height: 62; enabled: app.busy === 0
                                    hoverEnabled: true
                                    onClicked: app.set("accent", modelData[0])
                                    QQC2.ToolTip.visible: hovered; QQC2.ToolTip.text: modelData[0]
                                    contentItem: Column {
                                        spacing: 4
                                        Rectangle {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: 40; height: 40; radius: 20; color: sw.modelData[1]
                                            border.width: sw.current ? 3 : sw.hovered ? 1 : 0; border.color: app.ink
                                        }
                                        QQC2.Label { anchors.horizontalCenter: parent.horizontalCenter; text: sw.modelData[0]; font.pixelSize: 10; opacity: sw.current ? 1 : 0.6 }
                                    }
                                }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 6
                            QQC2.Label { text: "Any other colour" }
                            QQC2.Label { text: "Type it as #rrggbb, or pick it from a colour window. Very dark colours are lightened so you can see them on black."; Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.6; font.pixelSize: 12 }
                            RowLayout {
                                Layout.topMargin: 2
                                QQC2.TextField {
                                    id: hex; placeholderText: "#39ff14"; implicitWidth: 110
                                    text: app.s.accent || ""
                                    validator: RegularExpressionValidator { regularExpression: /#?[0-9a-fA-F]{0,6}/ }
                                    onAccepted: apply.clicked()
                                }
                                QQC2.Button {
                                    id: apply; text: "Use"; enabled: app.busy === 0 && /^#?[0-9a-fA-F]{6}$/.test(hex.text)
                                    onClicked: app.set("accent", hex.text.charAt(0) === "#" ? hex.text : "#" + hex.text)
                                }
                                DotButton {
                                    label: "Pick…"; glyph: app.glyphs.picker; enabled: app.busy === 0
                                    onClicked: app.run("kdialog --title 'Accent colour' --getcolor --default '" + (app.s.accent || "#f3531a") + "'", (code, out) => {
                                        var h = out.trim(); if (code === 0 && /^#[0-9a-fA-F]{6}$/.test(h)) app.set("accent", h) })
                                }
                                QQC2.Button { text: "Reset"; enabled: app.busy === 0; onClicked: app.set("accent", "reset") }
                            }
                        }
                        Setting {
                            name: "Match my wallpaper"
                            about: "When your wallpaper is your own (a picture, video, web page or scene), the accent takes its main colour, and changes again whenever you change it. Dotware's own wallpapers keep the colour you have."
                            Toggle { key: "accent.wallpaper" }
                        }
                        Heading { text: "LIGHT AND DARK" }
                        Setting {
                            name: "Mode"
                            about: "The same as the Dark/Light button in the bell. Light mode is in beta."
                            RowLayout {
                                spacing: 0
                                Repeater {
                                    model: ["dark", "light"]
                                    QQC2.Button {
                                        required property string modelData
                                        text: modelData === "dark" ? "Dark" : "Light"
                                        checkable: true; checked: app.s.mode === modelData
                                        enabled: app.busy === 0
                                        onClicked: { checked = Qt.binding(() => app.s.mode === modelData); if (app.s.mode !== modelData) app.set("mode", modelData) }
                                    }
                                }
                            }
                        }
                        Setting {
                            id: auto
                            visible: app.loaded && (app.s["mode.auto"] || "none") !== "none"
                            readonly property string now: app.s["mode.auto"] || "off"
                            readonly property bool timed: now.indexOf("-") > 0
                            name: "Switch by itself"
                            about: (now === "sun" ? "Light from sunrise and dark from sunset, for the city your clock shows the weather of (or where Plasma thinks you are)." : timed ? "Light between these times, and dark the rest of the day." : "Light by day and dark by night.")
                                   + (now === "off" ? "" : " Plasma does the switching, once you've paused for a few seconds. Night Light uses the same times. Picking Dark or Light yourself turns this off.")
                            QQC2.ComboBox {
                                readonly property var values: ["off", "sun", "07:00-19:00"]
                                model: ["Off", "At sunrise and sunset", "At set times"]; implicitWidth: 220
                                currentIndex: auto.timed ? 2 : Math.max(0, values.indexOf(auto.now))
                                enabled: app.busy === 0
                                onActivated: i => app.set("mode.auto", values[i])
                            }
                        }
                        Setting {
                            visible: auto.visible && auto.timed
                            name: "Light from, dark from"
                            RowLayout {
                                component Clock: QQC2.SpinBox {      // in steps of a quarter of an hour
                                    property int part
                                    implicitWidth: 110; from: 1 + part; to: 94 + part
                                    value: { var t = (auto.now.split("-")[part] || "0:0").split(":"); return Number(t[0]) * 4 + Math.floor(Number(t[1]) / 15) }
                                    textFromValue: v => String(Math.floor(v / 4)).padStart(2, "0") + ":" + String(v % 4 * 15).padStart(2, "0")
                                    enabled: app.busy === 0
                                    // light stays before dark. (Not as each other's from and to: those cut a time that loads before the other one has)
                                    onValueModified: { while (dayAt.value >= nightAt.value) part ? increase() : decrease(); timesApply.restart() }
                                }
                                Clock { id: dayAt; part: 0 }
                                Clock { id: nightAt; part: 1 }
                                Timer { id: timesApply; interval: 900; onTriggered: app.set("mode.auto", dayAt.textFromValue(dayAt.value) + "-" + dayAt.textFromValue(nightAt.value)) }
                            }
                        }
                        Heading { text: "APPS THAT MATCH"; visible: matchHint.visible }
                        Hint { id: matchHint; visible: apps.shown > 0; text: "On: the app follows Dotware's accent colour and light or dark. Off: Dotware leaves its colours alone, and yours are back." }
                        Repeater {
                            id: apps
                            readonly property int shown: model.filter(a => app.s["match." + a[0]] !== undefined).length
                            model: [["kitty", "kitty"], ["ghostty", "Ghostty"], ["konsole", "Konsole", "The \"Framework Dots\" profile."], ["alacritty", "Alacritty"], ["fish", "fish", "Its colours and the Dotware prompt."],
                                    ["btop", "btop"], ["bat", "bat"], ["delta", "delta", "Its whole Dotware file."], ["lazygit", "lazygit", "Its whole Dotware file."], ["eza", "eza"], ["micro", "micro"], ["nvim", "Neovim"],
                                    ["floorp", "Floorp and Firefox", "The whole browser theme. Restart the browser to see it."]]
                            Setting {
                                required property var modelData
                                visible: app.s["match." + modelData[0]] !== undefined
                                name: modelData[1]; about: modelData[2] || ""
                                Toggle { key: "match." + parent.parent.modelData[0] }
                            }
                        }
                        Heading { text: "IN PLASMA'S SETTINGS" }
                        PlasmaPage { name: "Global Theme"; about: "Dotware and Dotware Light are here too (leave the layout option unticked)."; kcmName: "kcm_lookandfeel" }
                        PlasmaPage { name: "Fonts"; about: "Space Mono everywhere, as set by the installer."; kcmName: "kcm_fonts" }
                        PlasmaPage { name: "Icons"; about: "Nothing Dots."; kcmName: "kcm_icons" }
                        PlasmaPage { name: "Pointer"; about: "The dotted pointer."; kcmName: "kcm_cursortheme" }
                    }

                    // ---------------- Desktop ----------------
                    Page {
                        title: "Desktop"
                        Heading { text: "SIZE" }
                        Setting {
                            name: "Everything on screen"
                            about: "Raises KDE's display scaling a step or two: the bar, widgets, pop-ups and your apps."
                            QQC2.ComboBox {
                                readonly property var values: ["normal", "large", "larger"]
                                model: ["Normal", "Large", "Larger"]; implicitWidth: 220
                                currentIndex: Math.max(0, values.indexOf(app.s.size || "normal"))
                                enabled: app.loaded && app.busy === 0
                                onActivated: i => app.set("size", values[i])
                            }
                        }
                        Heading { text: "WALLPAPER" }
                        Setting {
                            visible: app.screensNow.length > 1; name: "Screen"
                            about: app.wallScreen >= 0 ? "What you choose below is for this screen only."
                                 : app.s["screens.differ"] === "on" ? "Your screens have different wallpapers now. What you choose below goes to all of them." : "Pick one to give it a wallpaper of its own."
                            QQC2.ComboBox {
                                model: ["All screens"].concat(app.screensNow.map(c => c.name)); implicitWidth: 220
                                currentIndex: 1 + app.screensNow.findIndex(c => c.n === app.wallScreen); enabled: app.busy === 0
                                onActivated: i => { app.wallScreen = i < 1 ? -1 : app.screensNow[i - 1].n; app.refresh() }
                            }
                        }
                        Setting {
                            name: "Wallpaper"
                            about: app.s.wallpaper === "other" ? "Something else is on the desktop now." : app.wallScreen >= 0 ? "" : "On every screen."
                            QQC2.ComboBox {
                                readonly property var values: ["dots", "video", "web", "scene", "picture"]
                                model: ["Moving dots", "My video", "Web page", "Scene", "Black hole picture"]; implicitWidth: 220
                                currentIndex: values.indexOf(app.s.wallpaper)
                                displayText: currentIndex < 0 ? "Choose…" : currentText
                                enabled: app.busy === 0
                                onActivated: i => {
                                    var has = app.filmKeys[values[i]]
                                    if (!has || app.s[has]) app.setFilm("wallpaper", values[i])
                                    else { currentIndex = Qt.binding(() => values.indexOf(app.s.wallpaper)); app.pickFilm(values[i]) }       // none yet: choose one first
                                }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing
                            visible: app.film
                            Setting {
                                name: app.scene ? "Scene" : app.webPage ? "Web page" : "Video"; about: app.plain(app.s["wp.Title"] || "")
                                Row {
                                    spacing: 8
                                    DotButton { visible: app.optRows.length > 0; label: "Settings"; onClicked: optBox.open() }
                                    DotButton { label: "Change"; glyph: app.glyphs.folder; enabled: app.busy === 0; onClicked: app.pickFilm(app.s.wallpaper) }
                                }
                            }
                            QQC2.Label {
                                visible: (app.s["wp.VideoError"] || "") !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; color: app.healthColour.bad
                                text: app.s["wp.VideoError"] === "missing" ? "That file isn't there any more, so the dots are showing. It comes back by itself if the file does."
                                    : app.webPage ? "This " + app.filmName + " can't be shown, so the dots are showing. Try another one." : "This video can't be played, so the dots are showing. The file may be damaged, or have only sound. Try another one."
                            }
                            RowLayout {
                                visible: app.s.paused === "on" && !app.s["wp.VideoError"]; Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing
                                QQC2.Label {
                                    Layout.fillWidth: true; wrapMode: Text.Wrap; color: app.healthColour.warn
                                    text: "Paused, because you're on battery. It plays again when you plug in."
                                }
                                DotButton { label: "Play anyway"; enabled: app.busy === 0; onClicked: app.set(app.webPage ? "wp.WebPauseBattery" : "wp.VideoPauseBattery", "off") }
                            }
                            QQC2.Label {
                                visible: app.webPage && app.s["wp.WebBlank"] === "on" && app.s.paused !== "on" && !app.s["wp.VideoError"]
                                Layout.fillWidth: true; wrapMode: Text.Wrap; color: app.healthColour.warn
                                text: "This page isn't showing anything yet. " + (app.optRows.length > 0 ? "Some start with every part switched off: open Settings and turn one on. Others wait for music." : "It may be waiting for music, or need the internet.")
                            }
                            Setting {
                                name: "Look"; about: "Drawn in dots, it matches the rest of the theme."
                                QQC2.ComboBox {
                                    readonly property var values: ["plain", "dots"]
                                    model: ["As it is", "Drawn in dots"]; implicitWidth: 220
                                    currentIndex: Math.max(0, values.indexOf(app.s["wp.VideoLook"])); enabled: app.busy === 0
                                    onActivated: i => app.set("wp.VideoLook", values[i])
                                }
                            }
                            Setting {
                                name: "Dot colours"; visible: app.s["wp.VideoLook"] === "dots"
                                QQC2.ComboBox {
                                    readonly property var values: ["accent", "own"]
                                    model: ["Your accent colour", "The " + app.filmName + "'s own"]; implicitWidth: 220
                                    currentIndex: Math.max(0, values.indexOf(app.s["wp.VideoColour"])); enabled: app.busy === 0
                                    onActivated: i => app.set("wp.VideoColour", values[i])
                                }
                            }
                            Setting { name: "Sound"; about: "Plays the " + app.filmName + "'s own sound, if it has any."; Toggle { key: app.webPage ? "wp.WebSound" : "wp.VideoSound" } }
                            Setting {
                                visible: app.webPage && !app.scene; name: "Use the internet"
                                about: "Off, the page only gets its own files. Some need this to look right. Turn it on only for pages you trust: it's someone else's code, running on your computer."
                                Toggle { key: "wp.WebOnline" }
                            }
                            Setting {
                                visible: app.webPage; name: "Frames per second"
                                readonly property int cost: Number(app.s["wp.WebCost"] || -1)
                                about: cost < 0 ? "Fewer save battery. What this " + app.filmName + " costs shows here after about a minute."
                                     : cost < 15 ? "Fewer save battery. This " + app.filmName + " is light: about " + cost + "% of one processor core."
                                     : cost < 50 ? "Fewer save battery. This " + app.filmName + " uses about " + cost + "% of one processor core."
                                     : "<b>This " + app.filmName + " is heavy: about " + cost + "% of one processor core.</b> It will drain the battery and may spin up the fan. Fewer frames can help."
                                QQC2.SpinBox {
                                    from: 10; to: 60; stepSize: 5; editable: true
                                    value: Number(app.s["wp.WebFps"] || 30); enabled: app.busy === 0
                                    onValueModified: webFpsApply.restart()
                                    Timer { id: webFpsApply; interval: 600; onTriggered: app.set("wp.WebFps", parent.value) }
                                }
                            }
                            Setting { name: "Pause on battery"; about: (app.webPage ? (app.scene ? "Scenes" : "Web pages") + " can use a lot of power." : "Videos use more power than the dots.") + " They always pause behind windows that cover the desktop, and while the screen is locked."; Toggle { key: app.webPage ? "wp.WebPauseBattery" : "wp.VideoPauseBattery" } }
                            Setting {
                                visible: app.webPage && app.s["wp.WebPauseBattery"] === "off"; name: "Fewer frames on battery"
                                about: "At most 15 a second while unplugged. The cost shown above is measured while plugged in."
                                Toggle { key: "wp.WebSlowBattery" }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing
                            visible: app.s.wallpaper === "dots" || app.film
                            Setting {
                                name: "Pattern"; visible: app.s.wallpaper === "dots"
                                QQC2.ComboBox {
                                    id: pat
                                    readonly property var values: ["blackhole", "swirl", "dunes", "dive", "jet", "life"]
                                    model: ["Black hole", "Swirl", "Dunes", "Black hole → Disc", "Jet (tall screens)", "Life"]; implicitWidth: 220
                                    currentIndex: Math.max(0, values.indexOf(app.s["wp.Pattern"] || "blackhole"))
                                    enabled: app.busy === 0
                                    onActivated: i => app.set("wp.Pattern", values[i])
                                }
                            }
                            Setting {
                                name: "Frames per second"; visible: app.s.wallpaper === "dots"; about: "Fewer save battery."
                                QQC2.SpinBox {
                                    from: 10; to: 60; stepSize: 5; editable: true
                                    value: Number(app.s["wp.Fps"] || 20); enabled: app.busy === 0
                                    onValueModified: fpsApply.restart()
                                    Timer { id: fpsApply; interval: 600; onTriggered: app.set("wp.Fps", parent.value) }
                                }
                            }
                            Setting {
                                name: "Speed"; visible: !app.webPage; about: Math.round(sp.value) + "%"
                                QQC2.Slider {
                                    id: sp; from: 25; to: 200; stepSize: 5; implicitWidth: 220
                                    value: Number(app.s["wp.Speed"] || 100); enabled: app.busy === 0
                                    onPressedChanged: if (!pressed) app.set("wp.Speed", Math.round(value))
                                }
                            }
                            Setting {
                                name: "Brightness"; about: Math.round(br.value) + "%"
                                QQC2.Slider {
                                    id: br; from: 40; to: app.film && app.s["wp.VideoLook"] !== "dots" ? 100 : 250; stepSize: 5; implicitWidth: 220
                                    value: Number(app.s["wp.Brightness"] || 100); enabled: app.busy === 0
                                    onPressedChanged: if (!pressed) app.set("wp.Brightness", Math.round(value))
                                }
                            }
                            Setting { visible: app.s.wallpaper === "dots"; name: "Pause on battery"; about: "It always pauses behind windows that cover the desktop."; Toggle { key: "wp.PauseBattery" } }
                            Setting { visible: app.webPage; name: "Follow the mouse"; about: "Tells the " + app.filmName + " where your pointer is over the desktop, for the ones made to react to it. Clicks on empty desktop reach it too."; Toggle { key: "wp.ReactPointer" } }
                            Setting { visible: app.s.wallpaper === "dots" || app.webPage; name: "Move with the beat"; about: app.webPage ? "Lets " + app.filmName + "s made for it hear how loud the music is." : "Dunes, the disc, the jet and Life react to the music playing."; Toggle { key: "wp.HearMusic" } }
                            Setting {
                                visible: app.webPage; name: "Show the song playing"
                                readonly property bool shut: !app.scene && app.s["wp.WebOnline"] === "on"
                                about: shut ? "Not while this page may use the internet: it could pass on what you listen to." : "Tells " + app.filmName + "s made for it the title, artist and cover."
                                Toggle { key: "wp.WebSong"; enabled: !parent.parent.shut && app.busy === 0 }
                            }
                            Setting { name: "Lyrics"; about: "The playing song's words, drawn on the wallpaper beside the boards. More options are in the wallpaper's own settings (right-click the desktop)."; Toggle { key: "wp.Lyrics" } }
                            Setting { visible: app.s.wallpaper === "dots"; name: "Weather (beta)"; about: "Rain and snow where you are. Needs the Dot Board Weather widget with your city set."; Toggle { key: "wp.ShowWeather" } }
                        }
                        Heading { text: "WIDGETS" }
                        Setting {
                            name: "Board style"
                            about: app.s.boards === "none" ? "There are no Dot Boards on the desktop." : (app.s.boards === "mixed" ? "Your boards have different styles now. " : "") + "Bare is only the lit dots, Paper is dark dots on a light card, and Round makes circles (notes and the visualiser stay cards). For one board, right-click it and choose <b>Configure</b>."
                            enabled: app.loaded && app.s.boards !== "none"
                            QQC2.ComboBox {
                                readonly property var values: ["card", "bare", "paper", "round"]
                                model: ["Card", "Bare", "Paper", "Round"]
                                currentIndex: values.indexOf(app.s.boards || "card")
                                displayText: currentIndex < 0 ? "Mixed" : currentText
                                enabled: app.busy === 0
                                onActivated: i => app.set("boards", values[i])
                            }
                        }
                        WChoice { wkey: "w.dotweather.layout"; name: "Weather board"; about: "Its layout. Clicking the board shows the days ahead."; values: ["classic", "hours", "strip", "range", "scene", "week", "words", "tiles"]; names: ["Classic", "Hours", "Strip", "Range", "Scene", "Week", "Words", "Tiles"] }
                        WChoice { wkey: "w.dotnotes.layout"; name: "Notes board"; about: "Its layout. Plain is just your text, with nothing to tick."; values: ["list", "receipt", "sticky", "garden", "plain"]; names: ["Checklist", "Receipt", "Sticky notes", "Garden", "Plain"] }
                        WChoice { wkey: "w.dotsystem.layout"; name: "System board"; about: "Its layout. City and Chip draw your own processor."; values: ["city", "numbers", "dials", "chip", "small"]; names: ["City", "Numbers", "Dials", "Chip", "Small"] }
                        WChoice { wkey: "w.dotphone.layout"; name: "Phone board"; about: "Its layout. Split has one big Ring button."; values: ["classic", "phone", "dial", "list", "split"]; names: ["Classic", "Phone", "Dial", "List", "Split"] }
                        Setting {
                            name: "Dense dots on every board"
                            about: app.s.dense === "none" ? "There are no Dot Boards on the desktop." : app.s.dense === "mixed" ? "On some boards now. Four times the dots: finer dots, digits and letters." : "Four times the dots: finer dots, digits and letters."
                            enabled: app.s.dense !== "none"
                            Toggle { key: "dense" }
                        }
                        Setting {
                            name: "Dense dots in the bar"
                            about: app.s["dense.bar"] === "mixed" ? "On in some widgets now. Finer meters, graphs and covers in the bar and its pop-ups." : "Finer meters, graphs and covers in the bar and its pop-ups."
                            visible: app.loaded && app.s["dense.bar"] !== undefined && app.s["dense.bar"] !== "none"
                            Toggle { key: "dense.bar" }
                        }
                        Setting { name: "Dim other windows during focus rounds"; about: "The windows you're not using fade a little while a Focus Timer round runs, so the one you're working in stands out."; Toggle { key: "focusdim" } }
                        Setting { name: "Quiet during focus rounds"; about: "The Focus Timer turns on Do Not Disturb while a focus round runs, and off again for the break."; Toggle { key: "quiet" } }
                        Setting { name: "KDE's own bell in the tray"; about: "The Dotware bell does the same and more. Pop-ups appear either way."; Toggle { key: "bell" } }
                        Steps { lines: [
                            "<b>Add one:</b> right-click the desktop, <b>Add Widgets</b>, and search for <b>Dot</b>.",
                            "<b>Move them:</b> right-click the desktop and choose <b>Enter Edit Mode</b>.",
                            "<b>Each widget's own options:</b> right-click the widget and choose <b>Configure</b>."
                        ] }
                        Heading { text: "DOT SEARCH" }
                        Setting {
                            name: "Typing on the desktop opens Dot Search"
                            about: "Instead of KRunner, which stays installed. Alt+Space opens Dot Search either way."
                            Toggle { key: "search" }
                        }
                        Setting {
                            name: "Learns what you open"
                            about: "What you open after typing something comes first the next time you type the same start. It stays on this computer and fades over a few weeks."
                            QQC2.Button {
                                text: "Forget it all"
                                onClicked: app.run('python3 "$HOME/.local/bin/framework-dots-picks" forget', code => app.message = code === 0 ? "Dot Search forgot what you've opened." : "That didn't work.")
                            }
                        }
                        Setting {
                            name: "Slack channels and people"
                            about: "One per line: a name, then the link from Slack's <b>Copy link</b>."
                            DotButton {
                                label: "Edit list"; glyph: app.glyphs.edit
                                onClicked: app.run('f="${XDG_CONFIG_HOME:-$HOME/.config}/framework-dots/slack-links"; mkdir -p "$(dirname "$f")"; [ -e "$f" ] || printf "# name  link from Slack (Copy link)\\n" > "$f"; xdg-open "$f" >/dev/null 2>&1 &')
                            }
                        }
                        Setting {
                            name: "Phone contacts from a .vcf file"
                            about: "For when KDE Connect can't sync them. Export them from your phone and put the file in this folder."
                            DotButton {
                                label: "Open folder"; glyph: app.glyphs.folder
                                onClicked: app.run('d="$HOME/.local/share/framework-dots/contacts"; mkdir -p "$d"; xdg-open "$d" >/dev/null 2>&1 &')
                            }
                        }
                        Heading { text: "WHAT DOT SEARCH DOES"; visible: app.loaded && app.s["w.dotlauncher.searchClip"] !== undefined }
                        WSetting { wkey: "w.dotlauncher.searchFiles"; name: "All your files"; about: "Any file or folder in your home, by name. <tt>pic beach</tt>, <tt>pdf invoice</tt> or <tt>folder music</tt> shows only that kind, <tt>yesterday</tt> or <tt>pdf last month</tt> what changed then." }
                        WSetting { wkey: "w.dotlauncher.searchInside"; name: "Inside files"; about: "<tt>in: poster</tt> finds notes, PDFs and documents with that word in them. Keys and password files are never opened." }
                        WSetting { wkey: "w.dotlauncher.searchClip"; name: "Clipboard"; about: "<tt>clip</tt> lists what you've copied lately." }
                        WSetting { wkey: "w.dotlauncher.searchMoney"; name: "Money"; about: "<tt>10 usd in eur</tt>. The only one that goes online: it fetches the European Central Bank's daily rates when you type money." }
                        WSetting { wkey: "w.dotlauncher.searchAnswers"; name: "Quick answers"; about: "<tt>ip</tt>, <tt>disk</tt>, <tt>uptime</tt>, <tt>battery</tt>, <tt>memory</tt>, <tt>cpu</tt>, <tt>version</tt>, <tt>wifi</tt>." }
                        WSetting { wkey: "w.dotlauncher.searchQuit"; name: "Quit programs"; about: "<tt>quit firefox</tt> asks it to close." }
                        WSetting { wkey: "w.dotlauncher.searchWindows"; name: "Open windows"; about: "<tt>win</tt> lists the windows on every desktop." }
                        WSetting { wkey: "w.dotlauncher.searchTimers"; name: "Timers"; about: "<tt>timer 10m tea</tt>, <tt>focus</tt>, <tt>stopwatch</tt> on the Focus Timer." }
                        WSetting { wkey: "w.dotlauncher.searchLooks"; name: "Looks"; about: "<tt>look night</tt> switches to a look you saved." }
                        WSetting { wkey: "w.dotlauncher.searchQuiet"; name: "Do Not Disturb"; about: "<tt>quiet 1h</tt>, <tt>quiet until 3pm</tt>." }
                        WSetting { wkey: "w.dotlauncher.searchContacts"; name: "Phone contacts"; about: "<tt>call</tt> and <tt>text</tt>, through KDE Connect." }
                        WSetting { wkey: "w.dotlauncher.searchHistory"; name: "Last searches"; about: "The Up arrow brings back what you searched for, before you type. Kept on this computer." }
                        WSetting { wkey: "w.dotlauncher.appsEmpty"; name: "Apps before you type"; about: "The ones you use most, in a row." }
                        WSetting { wkey: "w.dotlauncher.preview"; name: "Preview"; about: "The picture, the first lines of a file or what's in a folder, beside the results. Keys, password files and hidden files are never opened." }
                        WSetting { wkey: "w.dotlauncher.recentEmpty"; name: "Recent files before you type"; about: "The latest files and folders, when Dot Search opens." }
                        WChoice { wkey: "w.dotlauncher.siteRows"; values: [0, 1, 2, 3]; name: "Site searches under the results"; about: "YouTube, Amazon, GitHub… Their keywords (<tt>yt lofi</tt>) work either way." }
                    }

                    // ---------------- Bar ----------------
                    Page {
                        title: "Bar"
                        Hint { text: "What the pop-ups in the bar show. Anything a pop-up or a widget's own <b>Configure</b> already changes stays there. A section shows only when its widget is on a bar or the desktop." }
                        Heading { text: "APP MENU"; visible: app.loaded && app.s.appmenu !== undefined }
                        WChoice { wkey: "appmenu"; name: "Menu"; about: "What the first button in the bar and the Super key open. KDE's own is always there to go back to."; values: ["dot", "kde"]; names: ["Dot Menu", "KDE's own"] }
                        WChoice { wkey: "w.dotmenu.layout"; name: "Layout"; about: "Rail has the categories down the side, Search first your recent apps, and Index every app from A to Z."; values: ["rail", "search", "index", "lists", "small"]; names: ["Rail", "Search first", "Index", "Two lists", "Small"] }
                        WSetting { wkey: "w.dotmenu.showUser"; name: "Your picture and name"; about: "Who's logged in. Clicking it opens your account settings." }
                        WSetting { wkey: "w.dotmenu.showRecent"; name: "Recent apps"; about: "In Rail and Search first." }
                        Heading { text: "BATTERY"; visible: app.loaded && app.s["w.dotbatterypercent.showGraph"] !== undefined }
                        WChoice { wkey: "w.dotbatterypercent.layout"; name: "Pop-up layout"; about: "Dial leaves out the graph. Small has only the charge and the buttons."; values: ["tiles", "cell", "dial", "small"]; names: ["Tiles", "Cell", "Dial", "Small"] }
                        WSetting { wkey: "w.dotbatterypercent.showGraph"; name: "Charge graph"; about: "The last 24 hours." }
                        WSetting { wkey: "w.dotbatterypercent.showWeek"; name: "This week"; about: "Your average draw on battery, and how long a charge lasts at it." }
                        WSetting { wkey: "w.dotbatterypercent.showSleep"; name: "Last sleep"; about: "What the last sleep cost." }
                        WSetting { wkey: "w.dotbatterypercent.showBusiest"; name: "Busiest now"; about: "What's using the processor; click it for more." }
                        WChoice { wkey: "w.dotbatterypercent.busiestCount"; values: [3, 5, 8]; name: "How many busiest"; about: "When you open the list."; enabled: app.on("w.dotbatterypercent.showBusiest") }
                        WSetting { wkey: "w.dotbatterypercent.showHealth"; name: "Health and cycles"; about: "What a full charge still holds, and how many you've used." }
                        WSetting { wkey: "w.dotbatterypercent.warnGlow"; name: "Low battery glow"; about: "The window glow pulses red once when the battery runs low." }
                        WChoice { wkey: "w.dotbatterypercent.warnLevel"; values: [5, 10, 15, 20]; unit: "%"; name: "Low battery at"; about: "For the glow." ; enabled: app.on("w.dotbatterypercent.warnGlow") }
                        WSetting { wkey: "w.dotbatterypercent.trackSleep"; name: "Measure what sleeping costs"; about: "Notes the battery every 30 seconds to work out each sleep's cost, for <b>Last sleep</b> and the Doctor." }
                        Heading { text: "CLOCK AND WEATHER"; visible: app.loaded && (app.s.temps || "none") !== "none" }
                        Setting {
                            name: "Temperatures"
                            about: "In the clock's pop-up and on the weather board. With both, the pop-up shows them side by side and the board takes turns."
                            visible: app.loaded && (app.s.temps || "none") !== "none"
                            QQC2.ComboBox {
                                readonly property var values: ["c", "f", "both"]
                                model: ["°C", "°F", "Both"]
                                currentIndex: values.indexOf(app.s.temps)
                                displayText: currentIndex < 0 ? "Mixed" : currentText
                                enabled: app.busy === 0
                                onActivated: i => app.set("temps", values[i])
                            }
                        }
                        Setting {
                            name: "Clock"
                            about: "12 or 24 hours, in the bar, the widgets, the pop-ups and Dot Search. <b>Same as KDE</b> follows Plasma's <b>Region &amp; Language</b>."
                            visible: app.loaded && (app.s.clock || "none") !== "none"
                            QQC2.ComboBox {
                                readonly property var values: ["auto", "12", "24"]
                                model: ["Same as KDE", "12-hour", "24-hour"]
                                currentIndex: values.indexOf(app.s.clock)
                                displayText: currentIndex < 0 ? "Mixed" : currentText
                                enabled: app.busy === 0
                                onActivated: i => app.set("clock", values[i])
                            }
                        }
                        WSetting { wkey: "w.dotclock.showDate"; name: "Date in the bar"; about: "Next to the time. The date's look comes from Plasma's <b>Region &amp; Language</b>." }
                        WSetting { wkey: "w.dotclock.showSun"; name: "The sun's path"; about: "In the pop-up: sunrise, sunset and where the sun is now." }
                        WSetting { wkey: "w.dotclock.showHours"; name: "Next 12 hours"; about: "In the pop-up: the temperature and the chance of rain." }
                        WSetting { wkey: "w.dotclock.showDays"; name: "Seven-day forecast"; about: "In the pop-up." }
                        WSetting { wkey: "w.dotclock.showWind"; name: "Wind"; about: "Speed and direction, in the pop-up." }
                        WSetting { wkey: "w.dotclock.showHumidity"; name: "Humidity"; about: "In the pop-up." }
                        WSetting { wkey: "w.dotclock.showUv"; name: "UV"; about: "Today's highest, in the pop-up." }
                        WSetting { wkey: "w.dotclock.showPressure"; name: "Air pressure"; about: "In the pop-up." }
                        Heading { text: "FOCUS TIMER"; visible: app.loaded && app.s["w.dottimer.focusMid"] !== undefined }
                        WChoice { wkey: "w.dottimer.layout"; name: "Pop-up layout"; about: "Big time and Small leave out the picture. Small also leaves out the week."; values: ["candle", "dial", "hourglass", "big", "small"]; names: ["Candle", "Dial", "Hourglass", "Big time", "Small"] }
                        WNumber { wkey: "w.dottimer.focusShort"; name: "Short round" }
                        WNumber { wkey: "w.dottimer.focusMid"; name: "Usual round"; about: "The one it starts with." }
                        WNumber { wkey: "w.dottimer.focusLong"; name: "Long round" }
                        WNumber { wkey: "w.dottimer.breakMin"; to: 60; name: "Break" }
                        WSetting { wkey: "w.dottimer.showWeek"; name: "The week's rounds"; about: "How many you finished each day, and your streak." }
                        Heading { text: "WI-FI"; visible: app.loaded && app.s["w.dotnetwork.showBand"] !== undefined }
                        WSetting { wkey: "w.dotnetwork.showBand"; name: "Band switch"; about: "2.4, 5 or 6 GHz, when your network has more than one." }
                        WSetting { wkey: "w.dotnetwork.showVpn"; name: "VPN name"; about: "At the top while one is connected." }
                        Heading { text: "NOTIFICATION CENTER"; visible: app.loaded && app.s["w.dotcenter.tileWifi"] !== undefined }
                        WSetting { wkey: "w.dotcenter.tileWifi"; name: "Wi-Fi button" }
                        WSetting { wkey: "w.dotcenter.tileBluetooth"; name: "Bluetooth button" }
                        WSetting { wkey: "w.dotcenter.tileQuiet"; name: "Quiet button"; about: "Do Not Disturb." }
                        WSetting { wkey: "w.dotcenter.tileNight"; name: "Night button"; about: "Night Light." }
                        WSetting { wkey: "w.dotcenter.tileDark"; name: "Dark button"; about: "Light and dark mode." }
                        Heading { text: "SYSTEM MONITOR"; visible: app.loaded && app.s["w.dotsysmon.showCpu"] !== undefined }
                        WChoice { wkey: "w.dotsysmon.layout"; name: "Pop-up layout"; about: "Chip draws your own processor, with a block for each core. Small keeps to the main numbers."; values: ["tiles", "dials", "chip", "skyline", "small"]; names: ["Tiles", "Dials", "Chip", "Skyline", "Small"] }
                        WSetting { wkey: "w.dotsysmon.showCpu"; name: "Processor" }
                        WSetting { wkey: "w.dotsysmon.showCores"; name: "Each core"; about: "In Tiles, Chip and Skyline." }
                        WSetting { wkey: "w.dotsysmon.showMemory"; name: "Memory" }
                        WSetting { wkey: "w.dotsysmon.showGpu"; name: "Graphics" }
                        WSetting { wkey: "w.dotsysmon.showDisk"; name: "Disk" }
                        WSetting { wkey: "w.dotsysmon.showStats"; name: "Network, power, fan and uptime" }
                        WSetting { wkey: "w.dotsysmon.showBusiest"; name: "Busiest" }
                    }

                    // ---------------- Dictation ----------------
                    Page {
                        title: "Dictation"
                        Heading { text: "DICTATION" }
                        Hint { text: "Press <b>Super+H</b> anywhere and talk. Tap it to start and again to finish, or hold it while you talk. Speech is turned into text on this computer; nothing is sent online." }
                        Hint {
                            visible: app.loaded && app.s.dict === "yes" && app.s["dict.whisper"] !== "yes"
                            opacity: 1; color: app.accentText
                            text: "It needs the <b>whisper-cpp</b> package (and <b>ydotool</b>). On Arch and CachyOS: sudo pacman -S whisper-cpp"
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing
                            visible: app.s.dict === "yes"
                            Setting {
                                name: "Mode"
                                about: "<b>Accurate</b> reads it all once you finish: best with names, accents and other languages. <b>Live</b> writes as you talk, in English, with a smaller model."
                                QQC2.ComboBox {
                                    model: ["Accurate", "Live"]; implicitWidth: 150
                                    currentIndex: app.s["dict.mode"] === "live" ? 1 : 0
                                    enabled: app.busy === 0
                                    onActivated: i => app.set("dict.mode", ["accurate", "live"][i])
                                }
                            }
                            Setting {
                                name: "Language"
                                about: "Detected by itself, or pick one. Live mode is always English."
                                QQC2.ComboBox {
                                    id: lang
                                    readonly property var codes: ["auto", "en", "de", "fr", "es", "it", "nl", "pt", "pl", "sv", "ja", "zh", "ko", "hi", "ar", "ru"]
                                    readonly property var names: ["Detect", "English", "German", "French", "Spanish", "Italian", "Dutch", "Portuguese", "Polish", "Swedish", "Japanese", "Chinese", "Korean", "Hindi", "Arabic", "Russian"]
                                    readonly property string cur: app.s["dict.language"] || "auto"
                                    model: codes.indexOf(cur) >= 0 ? names : names.concat([cur])
                                    currentIndex: codes.indexOf(cur) >= 0 ? codes.indexOf(cur) : names.length
                                    implicitWidth: 150; enabled: app.busy === 0
                                    onActivated: i => { if (i < codes.length) app.set("dict.language", codes[i]) }
                                }
                            }
                            Setting {
                                name: "Stay cool"
                                about: "Power-saver mode while it works: about half the speed, but hardly any heat."
                                QQC2.Switch {
                                    checked: app.s["dict.cool"] === "yes"; enabled: app.busy === 0
                                    onToggled: app.set("dict.cool", checked ? "yes" : "no")
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing
                                visible: app.s["dict.fanaccess"] !== "none"           // only on a Framework laptop
                                Heading { text: "FAN" }
                                Hint { text: "On a Framework laptop the fan can start while you talk, so it's already moving when the CPU gets hot. Afterwards the laptop's own fan curve takes over again." }
                                Setting {
                                    visible: app.s["dict.fanaccess"] === "no"
                                    name: "Let dictation set the fan"
                                    about: app.xState === "installing" ? "Waiting for your password…"
                                         : app.xState === "error" ? app.xMsg
                                         : "Asks for your password once. It only gives your account access to the fan speed."
                                    DotButton { label: "Allow"; glyph: app.glyphs.key; enabled: app.xState !== "installing"; onClicked: app.installExtras(["fan"]) }
                                }
                                Setting {
                                    name: "Start the fan while listening"
                                    enabled: app.s["dict.fanaccess"] === "yes"
                                    QQC2.Switch {
                                        checked: app.s["dict.fan"] !== "no"; enabled: app.busy === 0 && parent.parent.enabled
                                        onToggled: app.set("dict.fan", checked ? "40" : "no")
                                    }
                                }
                                Setting {
                                    name: "Fan speed"
                                    about: "In percent."
                                    enabled: app.s["dict.fanaccess"] === "yes" && app.s["dict.fan"] !== "no"
                                    QQC2.SpinBox {
                                        from: 20; to: 100; stepSize: 10; editable: true
                                        value: app.s["dict.fan"] === "no" ? 40 : Number(app.s["dict.fan"] || 40)
                                        enabled: app.busy === 0 && parent.parent.enabled
                                        onValueModified: fanApply.restart()
                                        Timer { id: fanApply; interval: 600; onTriggered: app.set("dict.fan", parent.value) }
                                    }
                                }
                            }
                            Heading { text: "SHORTCUT" }
                            PlasmaPage { name: "Change Super+H"; about: "Under <b>Dotware</b> (KDE calls Super \"Meta\" there)."; kcmName: "kcm_keys" }
                        }
                        Hint { visible: app.loaded && app.s.dict !== "yes"; text: "Dictation isn't installed. Run the installer again to add it." }
                    }

                    // ---------------- Terminal ----------------
                    Page {
                        title: "Terminal"
                        Heading { text: "FASTFETCH" }
                        Hint { text: "The system summary that fastfetch shows when you open a terminal." }
                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: app.s.fastfetch !== "edited" && app.s.fastfetch !== "none" && app.s["fastfetch.styles"] === "yes"
                            Repeater {
                                model: [["dots", "Dots", "Big logo and the full list."],
                                        ["compact", "Compact", "Small logo and the essentials."],
                                        ["minimal", "Minimal", "No logo, a short dotted list."]]
                                QQC2.RadioButton {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    text: modelData[1] + "  ·  " + modelData[2]
                                    checked: app.s.fastfetch === modelData[0]
                                    enabled: app.busy === 0
                                    onClicked: app.set("fastfetch", modelData[0])
                                }
                            }
                        }
                        Heading { text: "LOGO" }
                        Hint { text: "Your system's own, or a dotted one of your laptop's brand. It keeps its own colours until you pick an accent colour." }
                        Flow {
                            Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing
                            Repeater {
                                model: [["os", "Your system"], ["framework", "Framework"], ["tuxedo", "TUXEDO"], ["system76", "System76"], ["thinkpad", "ThinkPad"]]
                                QQC2.RadioButton {
                                    required property var modelData
                                    text: modelData[1]
                                    checked: app.s["fastfetch.logo"] === modelData[0]
                                    enabled: app.busy === 0 && ["dots", "compact"].indexOf(app.s.fastfetch) >= 0
                                    onClicked: app.set("fastfetch.logo", modelData[0])
                                }
                            }
                        }
                        Hint {
                            visible: app.loaded && (app.s.fastfetch === "edited" || app.s.fastfetch === "none" || app.s["fastfetch.styles"] !== "yes")
                            text: app.s.fastfetch === "edited" ? "Your fastfetch config has your own changes, so it's left alone."
                                : "The terminal looks aren't installed. Run the installer again and say yes to them."
                        }
                        Heading { text: "COLOURS" }
                        Hint { text: "Ghostty, kitty, Konsole, Alacritty, btop, bat, delta, lazygit and the fish prompt follow the accent colour and light/dark mode by themselves. To keep your own colours in one, see Colours → Apps that match." }
                        Heading { text: "SUPER+T" }
                        Hint { text: "Opens a terminal: Ghostty if you have it, then kitty, otherwise Konsole." }
                        PlasmaPage { name: "Change which terminal or key"; about: "Search for the terminal's name in Shortcuts."; kcmName: "kcm_keys" }
                    }

                    // ---------------- Shortcuts ----------------
                    Page {
                        title: "Shortcuts"
                        Heading { text: "DOTWARE KEYS" }
                        GridLayout {
                            columns: 2; columnSpacing: 24; rowSpacing: 8; Layout.fillWidth: true; Layout.topMargin: 4
                            Repeater {
                                model: [["Super", "App menu"], ["Alt+Space", "Dot Search"], ["Super+T", "Terminal"], ["Super+Shift+T", "Edit tiles (KDE's, moved)"],
                                        ["Super+H", "Dictation"], ["Super + arrows", "Tile the window (with gaps)"], ["Super+Alt+arrows", "Jump to the window that way"],
                                        ["Alt+Tab", "Switch windows"], ["Alt+`", "Windows of the same app"]]
                                delegate: Item {
                                    required property var modelData
                                    Layout.columnSpan: 2; Layout.fillWidth: true; implicitHeight: 26
                                    Rectangle {
                                        id: key; height: 24; width: keyText.implicitWidth + 16; radius: 4
                                        color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.07); border.width: 1; border.color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.18)
                                        QQC2.Label { id: keyText; anchors.centerIn: parent; text: modelData[0]; font.pixelSize: 12 }
                                    }
                                    QQC2.Label { x: 190; anchors.verticalCenter: key.verticalCenter; text: modelData[1] }
                                }
                            }
                        }
                        Hint { text: "The keyboard icon in the top bar lists the rest." }
                        PlasmaPage { name: "Change any of them"; about: "KDE calls Super \"Meta\" there."; kcmName: "kcm_keys" }
                    }
                    // ---------------- Touchpad ----------------
                    Page {
                        title: "Touchpad"
                        Heading { text: "HAPTIC TOUCHPAD" }
                        Setting {
                            visible: app.s.touchpad === "setup"
                            name: "Needs a one-time setup"
                            about: "Your password once, for a udev rule that lets you change the touchpad's feel without it."
                            DotButton {
                                label: app.xState === "installing" ? "Setting up…" : "Set up"; glyph: app.glyphs.down
                                enabled: app.xState !== "installing"
                                onClicked: app.installExtras(["touchpad"])
                            }
                        }
                        Setting {
                            name: "Click force"
                            about: "How hard you press for a click."
                            QQC2.ComboBox {
                                model: ["Light", "Medium", "Firm"]; implicitWidth: 220
                                currentIndex: Number(app.s["touchpad.click"] || 0) - 1
                                displayText: currentIndex < 0 ? "Touchpad's own" : currentText
                                enabled: app.loaded && app.busy === 0 && app.s.touchpad === "ok"
                                onActivated: i => app.set("touchpad.click", i + 1)
                            }
                        }
                        Setting {
                            name: "Haptic strength"
                            about: !app.s["touchpad.haptic"] ? "The click you feel. Touchpad's own until you move it."
                                 : hap.value === 0 ? "Off: no click you can feel" : Math.round(hap.value) + "%"
                            QQC2.Slider {
                                id: hap; from: 0; to: 100; stepSize: 5; implicitWidth: 220
                                value: Number(app.s["touchpad.haptic"] || 50)
                                enabled: app.loaded && app.busy === 0 && app.s.touchpad === "ok"
                                onPressedChanged: if (!pressed) app.set("touchpad.haptic", Math.round(value))
                            }
                        }
                        Hint { text: "The touchpad forgets these when it loses power, so Dotware sets them again after you log in and after the laptop wakes." }
                        Heading { text: "IN PLASMA'S SETTINGS" }
                        PlasmaPage { name: "Pointer speed, tap to click and scrolling"; kcmName: "kcm_touchpad" }
                    }
                    // ---------------- Updates ----------------
                    Page {
                        title: "Updates"
                        Setting {
                            name: "New here?"; about: "A minute's look round: Dot Search, looks, the bar, dictation and the desktop."
                            QQC2.Button { text: "Take the tour"; onClicked: app.run("setsid " + app.tool + " tour >/dev/null 2>&1 &") }
                        }
                        Hint { text: "Dotware updates from GitHub. Updating keeps everything you chose here, and doesn't need a log out." }
                        Setting {
                            name: app.updState === "checking" ? "Looking for a newer version…"
                                : app.updState === "updating" ? "Updating…"
                                : !app.upd.latest ? "Not checked yet"
                                : app.upd.installed === "unknown" ? "A version is available"
                                : app.updNewer ? "A newer version is available" : "You have the newest version"
                            about: app.updState === "updating" ? "About a minute. The bar may blink while it reloads; this window reopens when it's done."
                                 : app.updState === "error" ? app.updError
                                 : !app.upd.latest ? ""
                                 : app.upd.installed === "unknown" ? "This copy doesn't say which version it is, so updating once makes sure. Newest: " + app.upd.title
                                 : app.updNewer ? "Newest: " + app.upd.title + " (" + String(app.upd.date || "").slice(0, 10) + ")"
                                 : "Installed " + String(app.upd.date || "").slice(0, 10) + ": " + app.upd.title
                            RowLayout {
                                spacing: 8
                                QQC2.BusyIndicator { running: visible; visible: app.updState === "checking" || app.updState === "updating"; implicitWidth: 28; implicitHeight: 28 }
                                QQC2.Button { text: "Check again"; enabled: app.updState !== "checking" && app.updState !== "updating"; visible: !app.updNewer || app.updState === "updating"; onClicked: app.checkUpdates() }
                                DotButton {
                                    label: "Update now"; glyph: app.glyphs.down
                                    visible: app.updNewer && app.updState !== "updating"
                                    enabled: app.updState === "" || app.updState === "error"
                                    onClicked: app.updateNow()
                                }
                            }
                        }
                        Hint { text: "Or from a terminal: <tt>framework-dots-settings update now</tt>. What changed is on the project's GitHub page."; textFormat: Text.StyledText }
                        Setting { name: "Check everything after updating"; about: "The Doctor looks once the update is done, and tells you only if something needs a look."; Toggle { key: "doctor.notify" } }
                        Setting {
                            name: "Use this setup on another computer"; about: "Copies one command that installs Dotware there with the choices you have here. Your city and the extras that need a password aren't in it."
                            DotButton { label: "Copy command"; glyph: app.glyphs.copy
                                onClicked: app.run(app.tool + " setup", (code, out, err) => { if (code !== 0 || !out.trim()) { app.message = err.trim() || "Couldn't make the command."; return }
                                    clip.text = out.trim(); clip.selectAll(); clip.copy(); app.message = "Copied. Paste it into a terminal on the other computer." }) }
                        }
                        Setting {
                            name: "Remove Dotware"; about: "Opens a window that shows what goes and what comes back. Nothing happens until you say so there."
                            QQC2.Button { text: "Remove…"; onClicked: app.run(app.tool + " remove", (code, out, err) => { if (code !== 0) app.message = err.trim() }) }
                        }
                        Heading { text: "EXTRAS" }
                        Hint {
                            text: app.xMissing.length ? "These need your password once. Tick the ones you want, then Install."
                                : "Everything extra is installed: dictation, typing, the glass Dolphin and the dotted title bars."
                        }
                        Repeater {
                            model: app.xMissing
                            delegate: Setting {
                                required property string modelData
                                name: (app.xText[modelData] || [modelData])[0]
                                about: (app.xText[modelData] || ["", ""])[1]
                                QQC2.CheckBox {
                                    checked: app.xPick[modelData] !== false; enabled: app.xState !== "installing"
                                    onToggled: { var o = Object.assign({}, app.xPick); o[modelData] = checked; app.xPick = o }
                                }
                            }
                        }
                        Setting {
                            visible: app.xMissing.length > 0 || app.xState !== ""
                            name: app.xState === "installing" ? "Installing…" : app.xState === "error" ? "That didn't finish" : app.xState === "done" ? "Done" : ""
                            about: app.xState === "installing" ? "KDE asks for your password; packages can take a minute." : app.xMsg
                            RowLayout {
                                spacing: 8
                                QQC2.BusyIndicator { running: visible; visible: app.xState === "installing"; implicitWidth: 28; implicitHeight: 28 }
                                DotButton {
                                    label: "Install"; glyph: app.glyphs.down
                                    visible: app.xMissing.length > 0
                                    enabled: app.xState !== "installing" && app.xMissing.some(k => app.xPick[k] !== false)
                                    onClicked: app.installExtras()
                                }
                            }
                        }
                    }
                    // ---------------- Doctor ----------------
                    Page {
                        title: "Doctor"
                        Hint { text: "Checks that every part of Dotware is installed and running. It only looks; nothing changes unless you press a fix." }
                        RowLayout {
                            spacing: 8
                            QQC2.Button { text: app.checking ? "Checking…" : "Check again"; enabled: !app.checking; onClicked: app.checkHealth() }
                            DotButton {
                                label: "Copy report"; glyph: app.glyphs.copy
                                enabled: !app.checking
                                onClicked: app.run(app.tool + " doctor --report", (code, out) => { clip.text = out; clip.selectAll(); clip.copy(); app.message = "Copied the report. Paste it into a bug report on GitHub." })
                            }
                            QQC2.BusyIndicator { running: app.checking; visible: app.checking; implicitWidth: 28; implicitHeight: 28 }
                        }
                        Repeater {
                            model: app.health
                            delegate: RowLayout {
                                required property var modelData
                                readonly property string status: modelData[0]
                                Layout.fillWidth: true; spacing: 12
                                Layout.leftMargin: modelData[1] === "" ? 22 : 0          // a detail under the check before it
                                Rectangle {
                                    width: 9; height: 9; radius: 4.5; Layout.alignment: Qt.AlignTop; Layout.topMargin: 5
                                    color: app.healthColour[status] || Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.3)
                                    visible: modelData[1] !== ""
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 1
                                    QQC2.Label { visible: modelData[1] !== ""; text: modelData[1]; Layout.fillWidth: true; wrapMode: Text.Wrap }
                                    QQC2.Label { text: modelData[2]; Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.65; font.pixelSize: 12; textFormat: Text.PlainText }
                                }
                                QQC2.Button {
                                    readonly property string fix: modelData[3] || ""
                                    visible: fix !== "" && status !== "ok"
                                    text: fix === "reinstall" ? "Reinstall" : fix === "plasma" ? "Start Plasma" : fix === "extras" ? "Open" : fix.indexOf("unit:") === 0 ? "Restart" : "Fix"
                                    onClicked: app.healthFix(fix)
                                }
                            }
                        }
                        Hint {
                            visible: !app.checking && app.health.length > 0
                            text: app.health.some(h => h[0] === "bad" || h[0] === "warn") ? "Stuck? Press <b>Copy report</b> and paste it into an issue on the project's GitHub page."
                                : "Everything looks right."
                        }
                    }
                }
            }
        }
    }

    // one section's page
    component Page: Item {
        id: pg
        property string title
        default property alias content: col.data
        implicitHeight: col.implicitHeight + Kirigami.Units.largeSpacing * 5
        ColumnLayout {
            id: col
            x: Kirigami.Units.largeSpacing * 3; y: Kirigami.Units.largeSpacing * 2
            width: Math.min(720, pg.width - Kirigami.Units.largeSpacing * 6)
            spacing: Kirigami.Units.largeSpacing
            QQC2.Label { text: pg.title; font.pixelSize: 22; font.bold: true }
        }
    }
}
