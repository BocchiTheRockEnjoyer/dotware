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
    readonly property bool updLeave: updNewer && upd.onearly === "on" && upd.early !== "on"      // on an early version, with them switched off
    readonly property bool updBusy: updState === "checking" || updState === "updating" || updState === "back"
    readonly property string early: s.early || ""
    onEarlyChanged: if (upd.latest && !updBusy) checkUpdates()
    function checkUpdates() {
        updState = "checking"; updError = ""
        run(tool + " update check", (code, out, err) => {
            var o = {}; out.split("\n").forEach(l => { var i = l.indexOf("="); if (i > 0) o[l.slice(7, i)] = l.slice(i + 1) })
            upd = o; updState = code === 0 ? "" : "error"; updError = code === 0 ? "" : (err.trim() || "Couldn't reach GitHub.")
        })
    }
    function updateNow(back) {
        updState = back ? "back" : "updating"; updError = ""
        run(tool + (back ? " update back" : " update now"), (code, out, err) => {
            if (code !== 0) { updState = "error"; updError = err.trim() || (back ? "Going back didn't finish." : "The update didn't finish."); return }
            // the new version may bring a new Dot Settings: open that one on this page
            run("setsid " + tool + " open --replace Updates >/dev/null 2>&1 &", () => reopened.start())
        })
    }
    onPageChanged: {
        scroll.contentItem.contentY = 0      // each page opens at its top
        missingWall = null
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
        var file = s["wp." + { video: "Video", web: "Web", scene: "Scene" }[s.wallpaper]]     // the very one it remembers
        return loaded && (!l.files || !l.files.length || l.files.indexOf(file) >= 0) && Object.keys(l.set).every(k => s[k] === undefined || s[k] === "none" || (k === "mode" && s["mode.auto"] !== "off" && s["mode.auto"] !== "none")
                                                       || s[k].toLowerCase() === l.set[k].toLowerCase())
    }
    // the Workshop wallpaper the last look named that isn't here: { id, title }
    property var missingWall: null
    function look(verb, name, done) {
        busy++; message = ""; if (verb !== "rules") missingWall = null
        run(tool + " look " + verb + (name ? " " + quote(name) : ""), (code, out, err) => {
            busy--
            var gone = out.split("\n").find(l => l.startsWith("missing.wallpaper="))
            if (gone) try { missingWall = JSON.parse(gone.slice(18)); err = err.split("\n").filter(l => !l.startsWith("The wallpaper \u201c")).join("\n") } catch (e) {}
            message = err.trim() || (code !== 0 ? "That didn't work." : "")
            refresh(); loadLooks(); if (done && code === 0) done(out.trim())
        })
    }

    // back up and move (the Updates page): what the last save, load or undo said
    property string bkSaid: ""
    property bool bkBusy: false
    function backup(args) {
        busy++; bkBusy = true; bkSaid = ""; message = ""
        run(tool + " backup " + args, (code, out, err) => {
            busy--; bkBusy = false
            bkSaid = (out.trim() + "\n" + err.trim()).trim() || "That didn't work."
            refresh(); loadLooks()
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
    // safe mode (Plasma kept crashing): what's off because of it, and putting that back
    readonly property string safe: s.safe === undefined || s.safe === "off" ? "" : s.safe
    function safeOff() {
        busy++; message = ""
        run(tool + " safe off", (code, out, err) => {
            busy--; if (code !== 0) message = err.trim() || "That didn't work."
            refresh(); if (pages[page] === "Doctor") checkHealth()
        })
    }
    // Report a problem: GitHub's bug form, filled in. Nothing is sent from here: the browser opens the address, and
    // nothing is posted until you press the button on GitHub
    property var problem: null          // { distro, plasma, session, gpu, doctor }, once it's read
    function reportUrl(what, info, report) {
        // GitHub refuses addresses over about 8 KB, so the report, then your words, are shortened to fit.
        // (cut between characters before encoding, so never inside a %XX)
        function chars(t) { return (String(t).match(/[\uD800-\uDBFF][\uDC00-\uDFFF]|[\s\S]/g) || []).filter(c => !/^[\uD800-\uDFFF]$/.test(c)) }
        function field(k, v) { return v ? "&" + k + "=" + encodeURIComponent(v) : "" }
        var url = "https://github.com/BocchiTheRockEnjoyer/dotware/issues/new?template=bug.yml"
        var w = chars(what), r = chars(report)
        for (var k of ["distro", "plasma", "session", "gpu"]) url += field(k, chars(info[k] || "").slice(0, 100).join(""))
        function build(nw, nr) {
            return url + field("what", w.slice(0, nw).join("") + (nw < w.length ? "\n(cut to fit)" : ""))
                       + field("doctor", r.slice(0, nr).join("") + (nr < r.length ? "\n(cut to fit)" : ""))
        }
        function most(n, fits) {          // the longest length up to n that fits
            var low = 0
            while (low < n) { var mid = Math.ceil((low + n) / 2); if (fits(mid)) low = mid; else n = mid - 1 }
            return low
        }
        var max = 6499, nr = most(r.length, n => build(w.length, n).length <= max)
        if (build(w.length, nr).length <= max) return build(w.length, nr)
        return build(most(w.length - 1, n => build(n, nr).length <= max), nr)      // your words alone are too long
    }
    function healthFix(fix) {
        if (fix === "reinstall") { page = pages.indexOf("Updates"); updateNow() }
        else if (fix === "plasma") run("systemctl --user restart plasma-plasmashell", () => checkHealth())
        else if (fix.indexOf("unit:") === 0) run("systemctl --user restart '" + fix.slice(5).replace(/'/g, "") + "'", () => checkHealth())
        else if (fix.indexOf("fx:") === 0) run(fix.slice(3).split(",").filter(x => /^[a-z]+$/.test(x)).map(x => tool + " set fx." + x + " on").join("; ") || "true", () => checkHealth())
        else if (fix === "scripts") run(tool + " scripts-start", () => checkHealth())
        else if (fix === "krunner") run("systemctl --user daemon-reload; systemctl --user try-restart plasma-krunner; true", () => checkHealth())
        else if (fix === "fonts") run("fc-cache -f \"$HOME/.local/share/fonts\"", () => checkHealth())
        else if (fix === "charge") run(tool + " charge-apply", () => checkHealth())
        else if (fix === "safe") safeOff()
        else if (fix === "extras") page = pages.indexOf("Updates")
    }
    readonly property var healthColour: ({ ok: "#7fb069", warn: lightNow ? "#7a4300" : "#f6aa3c", bad: "#ed4646" })      // the title bar buttons' colours

    // extras that need the password once (system-extras.sh): what's missing here, and which ones are ticked
    property var xMissing: []
    property var xPick: ({})
    property string xState: ""          // "", "installing", "error", "done"
    property string xMsg: ""
    readonly property var xText: ({
        dictation: ["Dictation", "Installs whisper-cpp, ydotool and wl-clipboard, for Super+H. The first use downloads about 570 MB."],
        speech: ["Dictation's speech program", "Your distro has no package for <b>whisper.cpp</b>, so this builds it here from its makers' code. It takes a few minutes and the computer gets busy."],
        typing: ["Let dictation type", "A udev rule, so ydotool can type the words into the window you're using."],
        fan: ["Let dictation start the fan", "A udev rule that gives your account this Framework laptop's fan speed, and nothing else."],
        glass: ["Glass Dolphin", "Installs Kvantum, for Dolphin's frosted-glass sidebar and toolbar."],
        titlebars: ["Dotted title bars", "Installs KDE's Aurorae engine, and switches the dotted title bars on."],
        charge: ["Battery charge limit", "A udev rule, so the battery pop-up can stop charging at 80%. On a Framework laptop, also a kernel option that turns on the kernel's standard charge limit."],
        speakers: ["EasyEffects", "Installs EasyEffects, for speaker presets."],
        beat: ["Hear your music", "Installs Qt WebSockets, which the wallpaper and the window glow need to move to the music. On Fedora it comes with a lot of developer files."],
        qml: ["Dot Settings' window", "Installs Qt's qml program, which opens it."],
        mp4: ["MP4 videos", "Swaps in Cisco's MP4 (H.264) decoder, from your distro's own repository. It's left out at first, so most videos can't play as wallpapers."],
        web: ["Web page and scene wallpapers", "Adds Qt WebEngine, which plays them, and ffmpeg, for pictures of your videos."],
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
        if (s.nixos === "yes") { nixExtras(items); return }
        xState = "installing"; xMsg = ""
        run(tool + " extras install " + items.join(" "), (code, out, err) => {
            xState = code === 0 ? "done" : "error"
            xMsg = code === 0 ? (out.indexOf("Restart the computer") >= 0 ? "Restart the computer to finish." : "The extras are in.") : (err.trim() || "That didn't work.")
            checkExtras(); refresh()
        })
    }

    function nixExtras(items) {
        run(tool + " extras nix " + items.join(" "), (code, out, err) => {
            if (code !== 0) { message = err.trim() || "That didn't work."; return }
            nixText.text = out.trim(); nixBox.open()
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
    // the keys that turn pages, when nothing else wants them (Home and End move the cursor while you type)
    function turn(e) {
        var l = scroll.contentItem, by = l.height * 0.85, to = { [Qt.Key_PageDown]: roller.goal + by, [Qt.Key_PageUp]: roller.goal - by, [Qt.Key_End]: l.contentHeight, [Qt.Key_Home]: l.originY }[e.key]
        if (to !== undefined && !(e.modifiers & ~Qt.KeypadModifier)) { roller.jump(to); e.accepted = true }
    }
    // a drop-down; while it's closed those keys would pick its first or last one, unseen
    component DropDown: QQC2.ComboBox { id: dropDown; Keys.onPressed: e => { e.accepted = false; if (!dropDown.popup.visible) app.turn(e) } }
    function run(cmd, cb) { var c = cmd; while (sh.cbs[c] !== undefined) c += " "; sh.cbs[c] = cb || null; sh.connectSource(c) }
    property int asks: 0              // counts up with each reading and each change: an answer from before the last one is old
    function refresh() {
        var at = onScreen, n = ++asks
        run(tool + at + " get", (code, out) => {
            if (at !== onScreen || n !== asks) return          // you've picked another screen or changed something since
            var silent = "Plasma isn't answering. This window tries again by itself."
            if (code !== 0) { message = silent; again.restart(); return }
            if (message === silent) message = ""
            var o = {}
            out.split("\n").forEach(l => { var i = l.indexOf("="); if (i > 0) o[l.slice(0, i)] = l.slice(i + 1) })
            s = o; loaded = true
            if (o.shuffle !== undefined) loadFavs()
            if (o.playlists !== undefined && o.playlists !== playlistsText) { playlistsText = o.playlists; try { playlists = JSON.parse(o.playlists) } catch (e) { playlists = [] } }
        })
    }
    function set(key, value, done) {
        busy++; asks++; message = ""
        run(tool + (key === "wallpaper" || key.indexOf("wp.") === 0 ? onScreen : "") + " set " + key + " " + quote(value), (code, out, err) => {
            busy--
            if (code !== 0) message = err.trim() || "That didn't work."
            refresh(); if (done) done(code)
        })
    }
    // Light or dark, whoever switched it: KDE leaves an open window one switch behind until it's told again (see mode() in framework-dots-settings)
    readonly property int scheme: Application.styleHints.colorScheme
    onSchemeChanged: if (loaded) catchUp.restart()
    Timer {
        id: catchUp; interval: 400
        onTriggered: app.run("busctl --user emit /KIconLoader org.kde.KIconLoader iconChanged i 0; busctl --user emit /KGlobalSettings org.kde.KGlobalSettings notifyChange ii 0 0", () => { if (app.busy === 0) app.refresh() })
    }
    onActiveChanged: if (active && loaded && busy === 0) refresh()      // shuffle may have changed the wallpaper meanwhile
    readonly property int plugged: Qt.application.screens.length
    onPluggedChanged: if (loaded) again.restart()
    Timer { id: again; interval: 3000; onTriggered: if (app.busy === 0) app.refresh(); else restart() }      // once Plasma has settled, or answers again
    // Opened again while open: that `framework-dots-settings` writes its number and a section into this pipe and
    // raises the window itself. cat sleeps until then, and goes when the window does.
    property int waits: 0
    function listen() {
        // (numbered: the same command again, from inside its own answer, would get that answer again)
        run('[ -p "$FD_SETTINGS_PIPE" ] && exec setpriv --pdeathsig TERM cat "$FD_SETTINGS_PIPE" # ' + ++waits, (code, out) => {
            if (code !== 0) return
            out.trim().split("\n").forEach(l => {
                var at = l.indexOf(" ")
                goTo(l.slice(at + 1)); if (loaded && busy === 0) refresh()
                run('rm -f "$FD_SETTINGS_PIPE.' + Number(l.slice(0, at)) + '"')      // says it was heard
            })
            listen()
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
        refresh(); checkExtras(); loadLooks(); listen()
        // `framework-dots-settings open Colours` opens on that section
        var a = Qt.application.arguments
        goTo(a[a.length - 1])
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
        key:    ["..###..", "..#.#..", "..###..", "...#...", "...##..", "...#...", "...##.."],
        star:   ["...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", "#.....#"],
        film:   ["##.....", "####...", "######.", "#######", "######.", "####...", "##....."],
        list:   ["#.#####", ".......", "#.#####", ".......", "#.#####"]
    })
    // a button with a dotted icon
    // (its words are in `label`, not `text`: KDE's button style would draw `text` a second time underneath)
    component DotButton: QQC2.Button {
        id: db
        property var glyph: []
        property string label
        property color glyphColor: app.ink
        implicitWidth: row.implicitWidth + 28; implicitHeight: Math.max(row.implicitHeight + 14, 32)
        Accessible.name: label
        contentItem: Item {
            RowLayout {
                id: row
                anchors.centerIn: parent; spacing: 7
                DotGlyph { visible: db.glyph.length > 0; rows: db.glyph; dot: 2.4; color: db.enabled ? db.glyphColor : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.4); Layout.alignment: Qt.AlignVCenter }
                QQC2.Label { visible: db.label !== ""; text: db.label; opacity: db.enabled ? 1 : 0.4; Layout.alignment: Qt.AlignVCenter }
            }
        }
    }
    // Which screen the wallpaper settings are about: -1 is all of them. Plasma numbers them; their names come from where they are.
    property int wallScreen: -1
    readonly property string onScreen: wallScreen < 0 ? "" : " --screen " + wallScreen
    readonly property var screensNow: named((s.screens || "").split("|").filter(l => l !== "").map(l => {
        var [n, x, y, w, h] = l.split(" ").map(Number), it = Qt.application.screens.find(c => c.virtualX === x && c.virtualY === y)
        return { n: n, x: x, y: y, port: it && it.name ? it.name : "" }
    }))
    // "Screen 1 (laptop, left)": with two, where each one is says most
    function named(all) {
        var side = all.length === 2 && all[0].x !== all[1].x
        return all.map((c, i) => {
            var words = [/^(eDP|LVDS|DSI)/.test(c.port) ? "laptop" : c.port]
            if (all.length === 2) { var o = all[1 - i]; words.push(side ? c.x < o.x ? "left" : "right" : c.y < o.y ? "top" : "bottom") }
            words = words.filter(w => w !== "").join(", ")
            return { n: c.n, name: "Screen " + (c.n + 1) + (words ? " (" + words + ")" : "") }
        })
    }
    readonly property var screensShow: { try { return JSON.parse(s["screens.shows"] || "{}") } catch (e) { return {} } }
    onScreensNowChanged: if (wallScreen >= 0 && loaded && !screensNow.some(c => c.n === wallScreen)) { wallScreen = -1; refresh() }        // unplugged
    // My video, web pages and scenes: the ones you have in Wallpaper Engine, and a button for any other file
    readonly property bool scene: s.wallpaper === "scene"
    readonly property bool webPage: s.wallpaper === "web" || scene        // (a scene is played by a web page, and has the same settings)
    readonly property var filmKeys: ({ video: "wp.Video", web: "wp.Web", scene: "wp.Scene" })
    readonly property bool still: s.wallpaper === "video" && s["wp.Still"] === "on"      // a still picture: nothing plays
    readonly property bool lettered: s["wp.VideoLook"] === "letters"
    readonly property bool drawn: lettered || s["wp.VideoLook"] === "dots"
    readonly property string moves: still && drawn ? s["wp.VideoMove"] || "still" : ""      // unless its dots move
    readonly property bool alive: moves === "ripple" || moves === "music"
    readonly property bool moving: still || s.wallpaper === "video" && /\.(gif|webp)$/i.test(s["wp.Video"] || "")      // a picture: no sound, no parts
    readonly property string filmName: scene ? "scene" : webPage ? "page" : moving ? "picture" : "video"
    readonly property bool scenery: s.wallpaper === "dots" && ["lake", "train"].indexOf(s["wp.Pattern"]) >= 0       // patterns with seasons and weather of their own
    readonly property bool undersea: s.wallpaper === "dots" && ["reef", "deepsea"].indexOf(s["wp.Pattern"]) >= 0       // no rain falls there
    readonly property bool film: s.wallpaper === "video" || webPage
    property var films: []
    property bool filmsRead: false
    property string kind: "video"        // what's being chosen
    function plain(t) { return t.replace(/&/g, "&amp;").replace(/</g, "&lt;") }
    function link(p) { return p ? "file://" + p.split("/").map(encodeURIComponent).join("/") : "" }
    // favourite wallpapers: [{ kind, title, file, preview, there }]. A star shows at once; the commands run one at a time.
    property var favs: []
    property var favQueue: []
    readonly property int favCount: favs.filter(f => f.there).length
    readonly property string shownFile: film ? s[filmKeys[s.wallpaper]] || "" : ""
    function isFav(file) { return favs.some(f => f.file === file) }
    // playlists of favourites: [{ name, files }], and the one shuffle keeps to (none: all favourites)
    property var playlists: []
    property string playlistsText: ""
    readonly property var pool: playlists.find(p => p.name === s["shuffle.list"]) || null
    readonly property int poolCount: favs.filter(f => f.there && (!pool || pool.files.indexOf(f.file) >= 0)).length
    function playlist(args, done) {
        busy++; message = ""
        run(tool + " playlist " + args.map(quote).join(" "), (code, out, err) => {
            busy--
            if (code !== 0) message = err.trim() || "That didn't work."
            refresh(); if (done) done(code)
        })
    }
    function loadFavs(done) {
        run(tool + " fav list", (code, out) => {
            if (!favQueue.length && code === 0) try { favs = JSON.parse(out) } catch (e) {}
            if (done) done()
        })
    }
    function toggleFav(it) {
        var add = !isFav(it.file)
        favs = add ? favs.concat([Object.assign({ there: true }, it)]) : favs.filter(f => f.file !== it.file)
        favQueue.push([add, it])
        message = ""
        if (favQueue.length === 1) favNext()
    }
    function favNext() {
        var [add, it] = favQueue[0]
        run(tool + " fav " + (add ? "add " : "remove ") + quote(it.file), (code, out, err) => {
            favQueue.shift()
            if (code !== 0) {       // the star goes back
                message = err.trim() || "That didn't work."
                favs = add ? favs.filter(f => f.file !== it.file) : favs.concat([Object.assign({ there: true }, it)])
            }
            if (favQueue.length) favNext(); else if (playlists.length) refresh(); else loadFavs()      // (removing one takes it out of playlists)
        })
    }
    function shuffleNext() {
        busy++; message = ""
        run(tool + onScreen + " shuffle next", (code, out, err) => {
            busy--
            if (code !== 0) message = err.trim() || "That didn't work."
            refresh(); filmLook.restart()
        })
    }
    // how it's sorted: "fav" (favourites first), "new" or "name". Your choice shows at once
    property string sortPicked: ""
    readonly property string sortBy: sortPicked || s["picker.sort"] || "fav"
    property var filmsFound: []          // the list as it came
    property var heavy: ({})             // { file: size and frame rate }, only videos that are heavy to play
    function sorted(list) {
        if (sortBy === "name") return list.slice().sort((a, b) => a.title.localeCompare(b.title))
        if (sortBy === "new") return list.slice().sort((a, b) => (b.added || 0) - (a.added || 0))
        return kind === "fav" ? list : list.filter(f => isFav(f.file)).concat(list.filter(f => !isFav(f.file)))
    }
    // one you added yourself, off the list; its file stays
    function forget(file) {
        filmsFound = filmsFound.filter(f => f.file !== file); films = films.filter(f => f.file !== file)
        run(tool + " forget " + quote(file), (code, out, err) => { if (code !== 0) message = err.trim() || "That didn't work." })
    }
    function sortFilms(by) { sortPicked = by; films = sorted(filmsFound); run(tool + " set picker.sort " + by) }
    // asked once the list is up: the first time it takes a few seconds
    function loadHeavy() { run(tool + " heavy", (code, out) => { if (code === 0) try { heavy = JSON.parse(out) } catch (e) {} }) }
    // the list: "video", "web" or "scene" from Wallpaper Engine, or "fav". It keeps its order while it's open.
    function pickFilm(what) {
        if (what !== kind) filmFind.text = ""
        kind = what; films = []; filmsRead = false; filmBox.open()
        loadFavs(() => {
            if (kind !== what) return
            if (what === "fav") { filmsFound = favs.slice(); films = sorted(filmsFound); filmsRead = true; loadHeavy(); return }
            run(tool + ({ web: " webpages", scene: " scenes" }[what] || " videos"), (code, out) => {
                if (kind !== what) return
                var all = []; try { all = JSON.parse(out) } catch (e) {}
                filmsFound = all; films = sorted(all)
                filmsRead = true
                if (what === "video") loadHeavy()
                if (!films.length && filmBox.visible) { filmBox.close(); filmFile.open() }
            })
        })
    }
    // the wallpaper needs a moment to find out that something can't be shown
    function setFilm(key, value) { set(key, value, code => { if (code === 0) filmLook.restart() }) }
    Timer { id: filmLook; interval: 3500; onTriggered: app.refresh() }
    Timer { interval: 20000; repeat: true; running: app.visible && app.film && app.pages[app.page] === "Wallpaper"; onTriggered: if (app.busy === 0) app.refresh() }
    // ---- a file dragged onto the window becomes the wallpaper ----
    // The command decides what can be used (`drop --check`), so there is one set of rules.
    property bool dragOk: false
    property string dragSays: ""        // the file's name, or why it can't be used; "" while looking
    property int dragNumber: 0
    function fileUrls(d) {
        var found = []
        if (d.hasUrls) for (var i = 0; i < d.urls.length && found.length < 20; i++) { var u = String(d.urls[i]); if (u.indexOf("file:") === 0) found.push(u) }
        return found
    }
    function dragCheck(files) {
        var n = ++dragNumber
        dragOk = false; dragSays = files.length ? "" : "Only files on this computer can be used."
        if (files.length) run(tool + " drop --check " + files.map(quote).join(" "), (code, out, err) => {
            if (n !== dragNumber) return
            var o = null; try { o = JSON.parse(out) } catch (e) {}
            dragOk = code === 0 && o !== null
            dragSays = dragOk ? o.file.split("/").slice(o.kind === "video" ? -1 : -2).join("/") : err.trim() || "That can't be used."
        })
    }
    function dropFiles(files) {
        filmBox.close(); optBox.close(); listBox.close(); tickBox.close(); reportBox.close()
        goTo("Wallpaper")
        if (!files.length) { message = "Only files on this computer can be used."; return }
        busy++; message = ""
        run(tool + onScreen + " drop " + files.map(quote).join(" "), (code, out, err) => {
            busy--
            message = code === 0 ? out.trim() : err.trim() || "That didn't work."
            refresh(); if (code === 0) filmLook.restart()
        })
    }
    DropArea {
        id: dropIn
        property var files: []
        // above the pages; with a dialog open, in the dialogs' layer, or nothing would reach it
        readonly property Item over: app.QQC2.Overlay.overlay
        parent: over && over.visible ? over : app.contentItem.parent
        anchors.fill: parent; z: 2000000
        onEntered: drag => {
            var found = app.fileUrls(drag)
            // dragged text, a link included, is left for the text fields
            if (!drag.hasUrls || (!found.length && drag.hasText)) { drag.accepted = false; return }
            files = found; drag.accept(Qt.CopyAction)       // copy: the file stays where it is
            app.dragCheck(found)
        }
        onPositionChanged: drag => drag.accept(Qt.CopyAction)
        onDropped: drop => { drop.accept(Qt.CopyAction); app.dropFiles(files) }
        Rectangle {
            anchors.fill: parent; visible: dropIn.containsDrag
            color: Qt.rgba(app.color.r, app.color.g, app.color.b, 0.94)
            Rectangle { anchors.fill: parent; anchors.margins: 14; radius: 12; color: "transparent"; border.width: 2; border.color: app.dragOk ? app.accent : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.3) }
            ColumnLayout {
                anchors.centerIn: parent; width: parent.width - 100; spacing: 14
                DotGlyph { Layout.alignment: Qt.AlignHCenter; rows: app.glyphs.down; dot: 6; color: app.dragOk ? app.accent : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.35) }
                QQC2.Label {
                    Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; font.pixelSize: 20; font.bold: true
                    text: app.dragOk ? "Drop it to make it your wallpaper" : app.dragSays === "" ? "Looking…" : "This can't be your wallpaper"
                }
                QQC2.Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; textFormat: Text.PlainText; opacity: 0.65; text: app.dragSays }
            }
        }
    }
    FileDialog {
        id: filmFile
        title: ({ web: "Choose a web page", scene: "Choose a scene (scene.pkg)" })[app.kind] || "Choose a video or a picture"
        nameFilters: app.kind === "scene" ? ["Scenes (*.pkg scene.json)"] : app.kind === "web" ? ["Web pages (*.html *.htm)"] : ["Videos and pictures (*.mp4 *.m4v *.webm *.mkv *.mov *.avi *.wmv *.gif *.webp *.png *.jpg *.jpeg *.bmp *.avif *.jxl *.MP4 *.MOV *.GIF *.WEBP *.PNG *.JPG *.JPEG)", "All files (*)"]
        onAccepted: app.setFilm(app.filmKeys[app.kind], decodeURIComponent(String(selectedFile).replace(/^file:\/\//, "")))
    }
    QQC2.Dialog {
        id: filmBox
        anchors.centerIn: parent; width: Math.min(app.width - 60, 780); height: app.height - 70
        modal: true; padding: 14
        title: !app.filmsRead ? "Looking…" : app.kind === "fav" ? "Your favourites (" + app.favs.length + ")" : "Your " + ({ web: "web pages (", scene: "scenes (" }[app.kind] || "videos and pictures (") + app.films.length + ")"
        contentItem: ColumnLayout {
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                QQC2.TextField { id: filmFind; placeholderText: "Find by name"; Layout.fillWidth: true }
                QQC2.ComboBox {
                    id: sortBox
                    readonly property var values: ["fav", "new", "name"]
                    model: [app.kind === "fav" ? "Order added" : "Favourites first", "Newest", "Name"]; implicitWidth: 170
                    Accessible.name: "Sort"
                    // set as the list opens: choosing, and the words changing, both undo a plain binding
                    function show() { currentIndex = Qt.binding(() => values.indexOf(app.sortBy)) }
                    Component.onCompleted: show()
                    Connections { target: filmBox; function onAboutToShow() { sortBox.show() } }
                    onActivated: i => app.sortFilms(values[i])
                }
                DotButton { visible: app.kind !== "fav"; label: "Another file"; glyph: app.glyphs.folder; onClicked: { filmBox.close(); filmFile.open() } }
                DotButton { visible: app.kind === "fav" && app.s.playlists !== undefined; label: "Playlists"; onClicked: { app.message = ""; listBox.open() } }
                DotButton { visible: app.kind === "fav"; label: "Done"; onClicked: filmBox.close() }
            }
            GridView {
                id: filmGrid
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.rightMargin: -filmBar.width; clip: true       // the bar is in the window's edge
                readonly property real room: width - filmBar.width
                readonly property int across: Math.max(2, Math.floor(room / 170))
                cellWidth: Math.floor(room / across); cellHeight: 146
                QQC2.ScrollBar.vertical: Bar { id: filmBar }
                ScrollOnly { parent: filmGrid; anchors.fill: parent; z: 5; list: filmGrid }
                QQC2.Label { parent: filmGrid; anchors.centerIn: parent; visible: app.filmsRead && app.films.length > 0 && filmGrid.count === 0; text: "Nothing by that name."; opacity: 0.6 }
                model: app.films.filter(f => f.title.toLowerCase().indexOf(filmFind.text.trim().toLowerCase()) >= 0)
                delegate: QQC2.ItemDelegate {
                    id: fd
                    required property var modelData
                    required property int index
                    readonly property string what: modelData.kind || app.kind
                    readonly property bool gone: modelData.there === false
                    readonly property bool lit: app.isFav(modelData.file)
                    width: filmGrid.cellWidth - 8; height: filmGrid.cellHeight - 8; padding: 5
                    readonly property string weight: app.heavy[modelData.file] || ""
                    Accessible.name: modelData.title + (gone ? ", file is gone" : weight ? ", heavy" : "")
                    focusPolicy: Qt.StrongFocus
                    Keys.onReturnPressed: clicked()
                    highlighted: !gone && app.s[app.filmKeys[what]] === modelData.file && (app.kind !== "fav" || app.s.wallpaper === what)
                    onActiveFocusChanged: if (activeFocus) filmGrid.positionViewAtIndex(index, GridView.Contain)
                    contentItem: ColumnLayout {
                        spacing: 4
                        Rectangle {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.07)
                            Image {
                                anchors.fill: parent; opacity: fd.gone ? 0.25 : 1
                                source: app.link(fd.modelData.preview); autoTransform: true; fillMode: Image.PreserveAspectCrop; clip: true
                                asynchronous: true; sourceSize.width: 320
                            }
                            DotGlyph { anchors.centerIn: parent; visible: !fd.modelData.preview && !fd.gone; rows: app.glyphs.film; dot: 5; color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.3) }
                            QQC2.Label { anchors.centerIn: parent; visible: fd.gone; text: "File is gone"; font.pixelSize: 12; font.bold: true }
                        }
                        RowLayout {
                            spacing: 6; opacity: fd.gone ? 0.5 : 1
                            QQC2.Label { text: fd.modelData.title; textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 12; Layout.fillWidth: true }
                            QQC2.Label { visible: app.kind === "fav"; text: fd.what === "web" ? "page" : fd.what === "video" && /\.(gif|webp|png|jpe?g|bmp|avif|jxl)$/i.test(fd.modelData.file) ? "picture" : fd.what; textFormat: Text.PlainText; font.pixelSize: 10; opacity: 0.6 }
                            QQC2.Label {
                                visible: fd.weight !== "" && !fd.gone; text: "Heavy"; font.pixelSize: 10; opacity: 0.6
                                leftPadding: 4; rightPadding: 4
                                background: Rectangle { color: "transparent"; radius: 3; border.width: 1; border.color: app.ink }
                                HoverHandler { id: weighs }
                                QQC2.ToolTip.visible: weighs.hovered; QQC2.ToolTip.text: fd.weight
                            }
                        }
                    }
                    onClicked: if (!gone) { filmBox.close(); app.setFilm(app.filmKeys[what], modelData.file) }
                    QQC2.AbstractButton {
                        id: off
                        z: 2; x: 8; y: 8; width: 26; height: 26
                        visible: app.kind !== "fav" && fd.modelData.own === true
                        focusPolicy: Qt.StrongFocus; hoverEnabled: true
                        Accessible.name: "Take off this list: " + fd.modelData.title
                        QQC2.ToolTip.visible: hovered; QQC2.ToolTip.text: "Take off this list (the file stays)"
                        onClicked: app.forget(fd.modelData.file)
                        Keys.onReturnPressed: clicked()
                        onActiveFocusChanged: if (activeFocus) filmGrid.positionViewAtIndex(fd.index, GridView.Contain)
                        background: Rectangle { radius: width / 2; color: "#000000"; opacity: off.hovered || off.visualFocus ? 0.85 : 0.45; border.width: off.visualFocus ? 2 : 0; border.color: app.accent }
                        contentItem: Item { DotGlyph { anchors.centerIn: parent; rows: app.glyphs.bin; dot: 2.4; color: "#ffffff"; opacity: off.hovered || off.visualFocus ? 1 : 0.6 } }
                    }
                    // which playlists this favourite is in (only once there is one)
                    QQC2.AbstractButton {
                        id: inLists
                        z: 2; x: 8; y: 8; width: 26; height: 26
                        visible: app.kind === "fav" && app.playlists.length > 0 && fd.lit
                        focusPolicy: Qt.StrongFocus; hoverEnabled: true
                        Accessible.name: "Playlists for " + fd.modelData.title
                        QQC2.ToolTip.visible: hovered; QQC2.ToolTip.text: "Playlists"
                        onClicked: { app.message = ""; tickBox.file = fd.modelData.file; tickBox.parent = inLists; tickBox.open() }
                        Keys.onReturnPressed: clicked()
                        onActiveFocusChanged: if (activeFocus) filmGrid.positionViewAtIndex(fd.index, GridView.Contain)
                        background: Rectangle { radius: width / 2; color: "#000000"; opacity: inLists.hovered || inLists.visualFocus ? 0.85 : 0.6; border.width: inLists.visualFocus ? 2 : 0; border.color: app.accent }
                        contentItem: Item {
                            DotGlyph { anchors.centerIn: parent; rows: app.glyphs.list; dot: 2.4; color: app.playlists.some(p => p.files.indexOf(fd.modelData.file) >= 0) ? app.accent : "#ffffff" }
                        }
                    }
                    // the star, on a dark spot so it reads on any picture
                    QQC2.AbstractButton {
                        id: star
                        z: 2; x: fd.width - width - 8; y: 8; width: 26; height: 26
                        visible: app.s.shuffle !== undefined
                        focusPolicy: Qt.StrongFocus; hoverEnabled: true
                        Accessible.name: (fd.lit ? "Remove from favourites: " : "Add to favourites: ") + fd.modelData.title
                        QQC2.ToolTip.visible: hovered; QQC2.ToolTip.text: fd.lit ? "Remove from favourites" : "Add to favourites"
                        onClicked: app.toggleFav({ kind: fd.what, title: fd.modelData.title, file: fd.modelData.file, preview: fd.modelData.preview })
                        Keys.onReturnPressed: clicked()
                        onActiveFocusChanged: if (activeFocus) filmGrid.positionViewAtIndex(fd.index, GridView.Contain)
                        background: Rectangle { radius: width / 2; color: "#000000"; opacity: star.hovered || star.visualFocus ? 0.85 : fd.lit ? 0.7 : 0.45; border.width: star.visualFocus ? 2 : 0; border.color: app.accent }
                        contentItem: Item {
                            DotGlyph { anchors.centerIn: parent; rows: app.glyphs.star; dot: 2.4; color: fd.lit ? app.accent : "#ffffff"; opacity: fd.lit || star.hovered || star.visualFocus ? 1 : 0.6 }
                        }
                    }
                }
            }
            QQC2.Label { visible: app.kind === "fav" && app.filmsRead && !app.films.length; text: "Star a wallpaper to keep it here."; opacity: 0.6; Layout.fillWidth: true; wrapMode: Text.Wrap }
        }
    }
    // times in "Part to play": 1:30, 0:07.5 or 1:02:03, and back to milliseconds (-1: not a time)
    function clockText(ms) {
        var t = Math.round(ms / 100), h = Math.floor(t / 36000), m = Math.floor(t / 600) % 60, sec = (t % 600) / 10
        return (h ? h + ":" + (m < 10 ? "0" : "") : "") + m + ":" + (sec < 10 ? "0" : "") + sec
    }
    function clockRead(text) {
        var p = /^(?:(?:(\d+):)?(\d+):)?(\d+(?:[.,]\d+)?)$/.exec(text.trim())
        return p ? Math.round(((Number(p[1] || 0) * 60 + Number(p[2] || 0)) * 60 + Number(p[3].replace(",", "."))) * 1000) : -1
    }
    function partText(from, to) { return from && to ? clockText(from) + " to " + clockText(to) : from ? "From " + clockText(from) : to ? "Up to " + clockText(to) : "All of it" }
    QQC2.Dialog {
        id: partBox
        anchors.centerIn: parent; width: Math.min(app.width - 60, 640); height: Math.min(app.height - 40, implicitHeight)
        modal: true; padding: 14
        title: "Part to play"
        property string file
        property int a: 0                    // the start and the end, in ms; an end of 0 is the video's own
        property int b: 0
        readonly property var view: preview.status === Loader.Ready && !preview.item.broken ? preview.item : null
        readonly property int length: view ? view.duration : 0
        readonly property string wrong: view && view.unknown ? "This video doesn't say how long it is, so a part can't be chosen."
            : startAt.text.trim() !== "" && app.clockRead(startAt.text) < 0 || endAt.text.trim() !== "" && app.clockRead(endAt.text) < 0 ? "Write a time as minutes:seconds, such as 1:30."
            : b > 0 && b < a + 1000 ? "The end has to be at least a second after the start."
            : length > 0 && a > Math.max(0, length - 1000) ? "The start has to be at least a second before the video ends." : ""
        function start() {
            file = app.shownFile; put(Number(app.s["wp.VideoFrom"] || 0), Number(app.s["wp.VideoTo"] || 0)); open()
        }
        function put(from, to) {
            a = from; b = to
            startAt.text = app.clockText(a); endAt.text = b ? app.clockText(b) : ""
            handles()
        }
        function handles() { if (length > 0) range.setValues(Math.min(a, length), b ? Math.min(b, length) : length) }
        // (a moment later: the slider has to know the length first)
        onLengthChanged: Qt.callLater(() => { handles(); if (view && a > 0 && a < length) view.seek(a) })
        // a handle was moved: the two stay a second apart, and the picture shows that spot
        function moved(end) {
            var gap = Math.min(1000, length), x = Math.round(end ? range.second.value : range.first.value)
            x = end ? Math.max(x, a + gap) : Math.min(x, (b || length) - gap)
            if (end) put(a, x >= length - 250 ? 0 : x); else put(x < 250 ? 0 : x, b)
            view.seek(x)
        }
        function use() {
            if (app.shownFile !== file) { app.message = "The wallpaper has changed since, so nothing was saved."; close(); return }
            var from = a, to = length > 0 && b >= length - 250 ? 0 : b
            app.set("wp.VideoFrom", from, () => app.set("wp.VideoTo", to))
            close()
        }
        onOpened: startAt.forceActiveFocus()
        contentItem: ColumnLayout {
            spacing: 10
            Rectangle {
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 300; Layout.minimumHeight: 80
                color: "black"; visible: preview.status === Loader.Ready && !preview.item.broken
                Loader {
                    id: preview
                    anchors.fill: parent; active: partBox.visible; source: "PartPreview.qml"
                    onLoaded: item.file = app.link(partBox.file)
                }
            }
            QQC2.Label {
                visible: preview.status === Loader.Error || !!(preview.item && preview.item.broken); Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.65
                text: "There's no preview here (it needs Qt Multimedia), but you can still type the times."
            }
            RowLayout {
                visible: partBox.length > 0; Layout.fillWidth: true; spacing: 8
                DotButton { label: partBox.view && partBox.view.playing ? "Pause" : "Play"; onClicked: partBox.view.toggle() }
                QQC2.Slider {
                    Layout.fillWidth: true; from: 0; to: Math.max(1, partBox.length)        // (a step size would draw ticks)
                    value: partBox.view ? partBox.view.position : 0; Accessible.name: "Position in the video"
                    onMoved: partBox.view.seek(value)
                    Keys.onLeftPressed: partBox.view.seek(Math.max(0, value - 1000))
                    Keys.onRightPressed: partBox.view.seek(Math.min(to, value + 1000))
                }
                QQC2.Label { text: partBox.view ? app.clockText(Math.floor(partBox.view.position / 1000) * 1000) + " of " + app.clockText(Math.floor(partBox.length / 1000) * 1000) : "" }
            }
            RowLayout {
                visible: partBox.length > 0; Layout.fillWidth: true; spacing: 8
                QQC2.Label { text: "Part" }
                QQC2.RangeSlider {
                    id: range
                    Layout.fillWidth: true; from: 0; to: Math.max(1, partBox.length); stepSize: 500
                    first.onMoved: partBox.moved(false); second.onMoved: partBox.moved(true)
                    first.handle.Accessible.name: "Start"; second.handle.Accessible.name: "End"
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                QQC2.Label { text: "Start" }
                QQC2.TextField {
                    id: startAt; implicitWidth: 80; Accessible.name: "Start"
                    onTextEdited: { var t = text.trim() === "" ? 0 : app.clockRead(text); if (t >= 0) { partBox.a = t; partBox.handles() } }
                }
                DotButton { visible: partBox.length > 0; label: "Start here"; onClicked: { var x = partBox.view.position; partBox.put(x, partBox.b >= x + 1000 ? partBox.b : 0) } }
                Item { Layout.fillWidth: true }
                QQC2.Label { text: "End" }
                QQC2.TextField {
                    id: endAt; implicitWidth: 80; placeholderText: "the end"; Accessible.name: "End"
                    onTextEdited: { var t = text.trim() === "" ? 0 : app.clockRead(text); if (t >= 0) { partBox.b = t; partBox.handles() } }
                }
                DotButton { visible: partBox.length > 0; label: "End here"; onClicked: { var x = partBox.view.position; partBox.put(x >= partBox.a + 1000 ? partBox.a : 0, x) } }
            }
            QQC2.Label { visible: text !== ""; text: partBox.wrong; Layout.fillWidth: true; wrapMode: Text.Wrap; color: app.healthColour.warn }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                DotButton { label: "All of it"; onClicked: partBox.put(0, 0) }
                Item { Layout.fillWidth: true }
                DotButton { label: "Cancel"; onClicked: partBox.close() }
                DotButton { label: "Use"; enabled: partBox.wrong === "" && app.busy === 0; onClicked: partBox.use() }
            }
        }
    }
    QQC2.Popup {
        id: tickBox
        property string file
        y: 30; padding: 8; margins: 8      // margins: it stays inside the window
        focus: true                        // Esc closes this, not the favourites, and Tab stays in it
        contentItem: ColumnLayout {
            spacing: 2
            Repeater {
                model: app.playlists
                QQC2.CheckBox {
                    required property var modelData
                    text: modelData.name; checked: modelData.files.indexOf(tickBox.file) >= 0; enabled: app.busy === 0
                    onToggled: app.playlist([checked ? "add" : "remove", modelData.name, tickBox.file])
                }
            }
            QQC2.Label { visible: app.message !== ""; text: app.message; textFormat: Text.PlainText; color: app.healthColour.warn; wrapMode: Text.Wrap; Layout.maximumWidth: 220 }
        }
    }
    // make, rename and delete playlists
    QQC2.Dialog {
        id: listBox
        anchors.centerIn: parent; width: Math.min(app.width - 60, 460)
        modal: true; padding: 14; title: "Playlists"
        property string renaming
        property string deleting
        onOpened: { renaming = ""; deleting = ""; newList.text = "" }
        contentItem: ColumnLayout {
            spacing: 8
            QQC2.Label {
                Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.65; font.pixelSize: 12
                text: app.playlists.length ? "Put a favourite in a playlist with the list button on its picture." : "Group your favourites, such as Calm or Anime, and let shuffle keep to one group."
            }
            ListView {
                Layout.fillWidth: true; Layout.rightMargin: -listBar.width; implicitHeight: Math.min(contentHeight, 240); clip: true; spacing: 6
                model: app.playlists
                QQC2.ScrollBar.vertical: Bar { id: listBar }
                property int had: 0         // a new one goes at the end: go there, or Add seems to do nothing
                onCountChanged: { if (had && count > had) Qt.callLater(positionViewAtEnd); had = count }
                delegate: RowLayout {
                    id: pl
                    required property var modelData
                    readonly property bool editing: listBox.renaming === modelData.name
                    width: ListView.view.width - listBar.width; spacing: 8
                    function rename() {
                        var to = edit.text.trim()
                        if (to === "" || to === modelData.name) listBox.renaming = ""
                        else app.playlist(["rename", modelData.name, to], code => { if (code === 0) listBox.renaming = "" })
                    }
                    QQC2.Label { visible: !pl.editing; text: pl.modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight; Layout.fillWidth: true }
                    QQC2.Label { visible: !pl.editing; text: pl.modelData.files.filter(f => app.isFav(f)).length; opacity: 0.6; Accessible.name: text + " wallpapers" }
                    QQC2.TextField { id: edit; visible: pl.editing; text: pl.modelData.name; maximumLength: 30; Layout.fillWidth: true; Accessible.name: "New name"; onAccepted: pl.rename() }
                    DotButton { label: pl.editing ? "Save" : "Rename"; enabled: app.busy === 0; onClicked: if (pl.editing) pl.rename(); else { listBox.renaming = pl.modelData.name; edit.forceActiveFocus() } }
                    DotButton {
                        readonly property bool sure: listBox.deleting === pl.modelData.name
                        label: sure ? "Really delete?" : ""; glyph: sure ? [] : app.glyphs.bin; enabled: app.busy === 0
                        Accessible.name: "Delete the playlist " + pl.modelData.name
                        QQC2.ToolTip.visible: hovered; QQC2.ToolTip.text: "Delete (your favourites stay)"
                        onClicked: if (sure) app.playlist(["delete", pl.modelData.name]); else listBox.deleting = pl.modelData.name
                    }
                }
            }
            RowLayout {
                spacing: 8
                QQC2.TextField { id: newList; placeholderText: "New playlist"; maximumLength: 30; Layout.fillWidth: true; Accessible.name: "New playlist's name"; onAccepted: if (make.enabled) make.clicked() }
                DotButton { id: make; label: "Add"; enabled: app.busy === 0 && newList.text.trim() !== ""; onClicked: app.playlist(["new", newList.text], code => { if (code === 0) newList.text = "" }) }
                DotButton { label: "Done"; onClicked: listBox.close() }
            }
            QQC2.Label { visible: app.message !== ""; text: app.message; textFormat: Text.PlainText; color: app.healthColour.warn; wrapMode: Text.Wrap; Layout.fillWidth: true }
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
                QQC2.ScrollBar.vertical: Bar { id: optBar }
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
    QQC2.Dialog {
        id: reportBox
        anchors.centerIn: parent; width: Math.min(app.width - 60, 700); height: Math.min(app.height - 40, 640)
        modal: true; padding: 14
        title: "Report a problem"
        function start() {
            app.problem = null; reportText.text = ""; open()
            app.run(app.tool + " problem", (code, out) => {
                try { app.problem = JSON.parse(out) } catch (e) { app.problem = { doctor: "" } }
                reportText.text = app.problem.doctor
            })
        }
        onOpened: whatText.forceActiveFocus()
        // the graphics card goes along only while the report still names it
        function filled() { var p = app.problem; return { distro: p.distro, plasma: p.plasma, session: p.session, gpu: reportText.text.indexOf(p.gpu) >= 0 ? p.gpu : "" } }
        contentItem: ColumnLayout {
            spacing: 8
            QQC2.Label { text: "What happened?"; font.bold: true }
            Scroller {
                Layout.fillWidth: true; Layout.preferredHeight: 100
                QQC2.TextArea {
                    id: whatText; rightPadding: 16
                    wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; Accessible.name: "What happened?"
                    placeholderText: "What you did, what you expected, and what happened instead"
                    KeyNavigation.priority: KeyNavigation.BeforeItem; KeyNavigation.tab: reportText; KeyNavigation.backtab: cancelReport
                }
            }
            QQC2.Label { text: "The report. Read it, and delete anything you like."; Layout.fillWidth: true; wrapMode: Text.Wrap }
            Scroller {
                Layout.fillWidth: true; Layout.fillHeight: true
                QQC2.TextArea {
                    id: reportText; rightPadding: 16
                    readOnly: app.problem === null
                    wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; Accessible.name: "The report"
                    font.family: "monospace"; font.pixelSize: 11
                    placeholderText: app.problem === null ? "Checking your desktop. This takes a few seconds…" : ""
                    KeyNavigation.priority: KeyNavigation.BeforeItem; KeyNavigation.tab: openReport.enabled ? openReport : cancelReport; KeyNavigation.backtab: whatText
                }
            }
            QQC2.Label {
                Layout.fillWidth: true; wrapMode: Text.Wrap; textFormat: Text.PlainText; opacity: 0.65; font.pixelSize: 12
                visible: app.problem !== null && text !== ""
                text: { if (app.problem === null) return ""; var p = reportBox.filled(), all = [p.distro, p.plasma ? "Plasma " + p.plasma : "", p.session, p.gpu].filter(x => x)
                        return all.length ? "Also filled in: " + all.join(", ") : "" }
            }
            QQC2.Label {
                Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 12
                text: "<b>Open GitHub</b> sends this text to GitHub's form in your browser. Nobody else sees it until you post it there; after that it's public. You need a GitHub account."
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Item { Layout.fillWidth: true }
                DotButton {
                    id: openReport
                    label: "Open GitHub"; glyph: app.glyphs.open; enabled: app.problem !== null
                    onClicked: { Qt.openUrlExternally(app.reportUrl(whatText.text, reportBox.filled(), reportText.text)); reportBox.close(); app.message = "Opened GitHub in your browser. Nothing is posted until you press the button there." }
                }
                DotButton {
                    label: "Copy"; glyph: app.glyphs.copy; enabled: app.problem !== null
                    onClicked: { clip.text = (whatText.text.trim() ? whatText.text.trim() + "\n\n" : "") + reportText.text; clip.selectAll(); clip.copy(); app.message = "Copied."; reportBox.close() }
                }
                DotButton { id: cancelReport; label: "Cancel"; onClicked: reportBox.close(); KeyNavigation.tab: whatText }
            }
        }
    }
    QQC2.Dialog {
        id: nixBox
        anchors.centerIn: parent; width: Math.min(app.width - 60, 700); height: Math.min(app.height - 40, 600)
        modal: true; padding: 14
        title: "Extras on NixOS"
        contentItem: ColumnLayout {
            spacing: 10
            QQC2.Label {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: "1. Save this as <b>dotware.nix</b> beside your configuration.nix (usually in /etc/nixos). It replaces an earlier one.<br>2. Add <b>./dotware.nix</b> to the <b>imports</b> list in configuration.nix.<br>3. Run <b>sudo nixos-rebuild switch</b>, restart, and open this page again: Dotware switches on what you added."
            }
            Scroller {
                Layout.fillWidth: true; Layout.fillHeight: true
                QQC2.TextArea { id: nixText; rightPadding: 16; readOnly: true; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; font.family: "monospace"; font.pixelSize: 11; Accessible.name: "dotware.nix" }
            }
            QQC2.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.65; font.pixelSize: 12; text: "With flakes, put it in your flake's folder and run git add on it, or Nix won't see it." }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Item { Layout.fillWidth: true }
                DotButton { label: "Copy"; glyph: app.glyphs.copy; onClicked: { clip.text = nixText.text + "\n"; clip.selectAll(); clip.copy(); app.message = "Copied. Paste it into dotware.nix."; } }
                DotButton { label: "Close"; onClicked: nixBox.close() }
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
        property real pace: 0            // a touchpad's scrolling, in pixels a millisecond
        property real last: 0            // when it last moved
        property real rolled: 0          // where the rolling on has got to
        property real put: 0             // where it last left the list
        // anything else that moves the list (another page, the scroll bar, a key, the search) ends the rolling
        onRolledChanged: if (coast.running) { if (list.contentY !== put) coast.stop(); else { list.contentY = rolled; put = list.contentY } }
        // a press stops the rolling, and then goes to what's under it
        acceptedButtons: coast.running ? Qt.AllButtons : Qt.NoButton
        onPressed: m => { coast.stop(); m.accepted = false }
        readonly property real goal: glide.running ? aim : list.contentY
        function jump(y) { coast.stop(); aim = within(y); glide.restart() }
        function within(y) { return Math.max(list.originY, Math.min(y, list.originY + list.contentHeight - list.height)) }
        onWheel: w => {
            if (w.pixelDelta.y) follow(-w.pixelDelta.y, Date.now())        // a touchpad
            else if (w.angleDelta.y) { coast.stop(); aim = within((glide.running ? aim : list.contentY) - w.angleDelta.y * 0.6); glide.restart() }
            else if (!w.pixelDelta.x && !w.angleDelta.x) letGo(Date.now())        // the fingers left it
        }
        // further than the fingers went, and more so the faster they go
        function follow(by, now) {
            glide.stop(); coast.stop()
            var gap = now - last, fresh = gap > 80, speed = Math.abs(by) / Math.max(4, Math.min(gap, 30))
            var step = by * (1.5 + Math.min(1.5, speed * 0.6))
            pace = fresh || pace * step < 0 ? step / 16 : (pace + step / Math.max(4, gap)) / 2
            last = now
            list.contentY = within(list.contentY + step)
            ended.restart()
        }
        // and it rolls on, slowing down, unless they had stopped first
        function letGo(now) {
            ended.stop()
            var over = Math.min(7, Math.abs(pace) - 0.6)          // a slow scroll stops where it is
            if (now - last > 80 || over <= 0) return
            var from = list.contentY, to = within(from + (pace < 0 ? -over : over) * 220)
            if (Math.abs(to - from) < 1) return
            rolled = put = from; aim = to; coast.duration = Math.max(120, Math.min(1000, 3 * Math.abs(to - from) / Math.abs(pace))); coast.restart()
        }
        Timer { id: ended; interval: 45; onTriggered: so.letGo(Date.now()) }        // not every touchpad says when the fingers leave
        NumberAnimation { id: coast; target: so; property: "rolled"; to: so.aim; easing.type: Easing.OutCubic }
        NumberAnimation { id: glide; target: so.list; property: "contentY"; to: so.aim; duration: 120; easing.type: Easing.OutCubic }
    }
    // ---- a page is sections; a section is a box of rows, one line each ----
    readonly property color line: Qt.rgba(ink.r, ink.g, ink.b, 0.11)
    function hit(words) { var t = words.replace(/<[^>]*>/g, " ").toLowerCase(); return query.split(/\s+/).every(w => t.indexOf(w) >= 0) }
    function anyLive(list) { for (var i = 0; i < list.length; i++) if (list[i].live === true) return true; return false }
    function above(item, mark) { while (item && item[mark] !== true) item = item.parent; return item }
    // for the few words on a folded section
    function nameOf(key, names, before) { return s[key] === undefined ? "" : before + (names[s[key]] || s[key]) }
    function count(keys) { return keys.filter(k => on(k)).length }

    // the small round "?" that opens an explanation under its row
    component Help: QQC2.AbstractButton {
        id: help
        property string about
        checkable: true; hoverEnabled: true; focusPolicy: Qt.StrongFocus
        implicitWidth: 20; implicitHeight: 20
        Accessible.name: "About " + about
        background: Rectangle {
            radius: 10; color: help.checked ? app.accent : "transparent"
            border.width: 1; border.color: help.checked || help.visualFocus || help.hovered ? app.accent : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.35)
        }
        contentItem: Text { text: "?"; font.family: app.font.family; font.pixelSize: 11; color: help.checked ? Kirigami.Theme.highlightedTextColor : app.ink; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
    }
    // a line of small text under a row or a heading
    component Small: QQC2.Label {
        color: app.ink        // (not faded with a row that can't be changed now: it may say why)
        Layout.fillWidth: true; Layout.preferredWidth: 1; wrapMode: Text.Wrap; font.pixelSize: 12; textFormat: Text.StyledText
    }
    // one setting: its name, "?" for the explanation, and its control. `info` (what is so now) and `warn` are always there.
    component Setting: GridLayout {
        id: row
        property string name
        property string about
        property string info
        property string warn
        property string also          // more words the search finds it by
        property bool shown: true     // whether it applies here
        readonly property var section: app.above(parent, "isSection")
        readonly property bool live: shown && app.hit([name, about, info, warn, also, section ? section.title : ""].join(" "))
        // a wide control goes under the name, when there's no room beside it
        readonly property bool brief: info.length <= 16        // a percentage and the like sits beside the name
        readonly property bool wraps: width > 0 && holder.implicitWidth > width - Math.min(label.implicitWidth, 190) - 80
        default property alias control: holder.data
        visible: live
        Layout.fillWidth: true; columns: wraps ? 1 : 2; columnSpacing: 10; rowSpacing: 0
        Rectangle { Layout.columnSpan: row.columns; Layout.fillWidth: true; implicitHeight: 1; color: app.line }
        RowLayout {
            Layout.fillWidth: true; Layout.minimumHeight: 34; Layout.leftMargin: 14; Layout.rightMargin: row.wraps ? 14 : 0; Layout.topMargin: 4; Layout.bottomMargin: 4; spacing: 8
            QQC2.Label { id: label; text: row.name; Layout.fillWidth: true; Layout.maximumWidth: Math.ceil(implicitWidth); wrapMode: Text.Wrap }
            Help { id: more; visible: row.about !== ""; about: row.name }
            Loader {
                active: row.brief && row.info !== ""; visible: active
                sourceComponent: QQC2.Label { text: row.info; font.pixelSize: 12; color: app.ink; opacity: 0.65; textFormat: Text.PlainText }
            }
            Item { Layout.fillWidth: true }
        }
        Item {
            id: holder
            implicitWidth: childrenRect.width; implicitHeight: childrenRect.height
            Layout.alignment: Qt.AlignVCenter; Layout.leftMargin: row.wraps ? 14 : 0; Layout.rightMargin: 14; Layout.bottomMargin: row.wraps ? 8 : 0
        }
        // (made only when there is something to say: forty closed explanations would slow the window's start)
        Under { text: row.brief ? "" : row.info; Layout.columnSpan: row.columns }
        Under { text: row.warn; colour: app.healthColour.warn; strength: 1; Layout.columnSpan: row.columns }
        Under { text: more.checked && row.about !== "" ? row.about : ""; Layout.columnSpan: row.columns }
    }
    component Under: Loader {
        id: un
        property string text
        property color colour: app.ink
        property real strength: 0.65
        active: text !== ""; visible: active
        Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.leftMargin: 14; Layout.rightMargin: 14; Layout.bottomMargin: 8
        sourceComponent: Small { text: un.text; color: un.colour; opacity: un.strength }
    }
    // a widget's own option (framework-dots-settings "w.WIDGET.KEY"); the row shows only when that widget is on a bar or the desktop
    component WSetting: Setting {
        id: ws
        property string wkey
        shown: app.loaded && app.s[wkey] !== undefined
        Toggle { key: ws.wkey }
    }
    // two or three short answers are buttons side by side, longer lists a drop-down
    component WChoice: Setting {
        id: wc
        property string wkey
        property var values: []
        property var names: []        // what to call them, if not the value itself
        property string unit: ""
        readonly property var words: names.length ? names : values.map(v => v + unit)
        readonly property int at: values.findIndex(v => String(v) === String(app.s[wkey]))
        readonly property bool short_: values.length <= 3 && words.join("").length < 26
        shown: app.loaded && app.s[wkey] !== undefined
        also: words.join(" ")
        info: short_ && at < 0 && app.s[wkey] ? (app.s[wkey] === "mixed" ? "Mixed" : "Now " + app.s[wkey] + unit) : ""
        Loader {
            sourceComponent: wc.short_ ? buttons : list
            Component {
                id: buttons
                Choice { names: wc.words; current: wc.at; enabled: app.busy === 0; onPicked: i => app.set(wc.wkey, wc.values[i]) }
            }
            Component {
                id: list
                DropDown {
                    model: wc.words; implicitWidth: 170; Accessible.name: wc.name
                    currentIndex: wc.at
                    displayText: currentIndex >= 0 ? currentText : app.s[wc.wkey] === "mixed" ? "Mixed" : (app.s[wc.wkey] || "") + wc.unit
                    enabled: app.busy === 0
                    onActivated: i => app.set(wc.wkey, wc.values[i])
                }
            }
        }
    }
    component Choice: Rectangle {
        id: ch
        property var names: []
        property int current: -1
        signal picked(int i)
        implicitWidth: segs.implicitWidth + 6; implicitHeight: segs.implicitHeight + 6
        radius: 6; color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.07); opacity: enabled ? 1 : 0.45
        Row {
            id: segs
            anchors.centerIn: parent
            Repeater {
                model: ch.names
                QQC2.AbstractButton {
                    id: seg
                    required property string modelData
                    required property int index
                    readonly property bool lit: ch.current === index
                    hoverEnabled: true; focusPolicy: Qt.StrongFocus; leftPadding: 10; rightPadding: 10; implicitHeight: 26
                    text: modelData
                    Accessible.name: modelData; Accessible.checkable: true; Accessible.checked: lit
                    onClicked: if (!lit) ch.picked(index)
                    background: Rectangle {
                        radius: 4; color: seg.lit ? app.accent : seg.hovered ? Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.1) : "transparent"
                        border.width: seg.visualFocus ? 1 : 0; border.color: seg.lit ? app.ink : app.accent
                    }
                    contentItem: QQC2.Label { text: seg.modelData; font.pixelSize: 12; color: seg.lit ? Kirigami.Theme.highlightedTextColor : app.ink; verticalAlignment: Text.AlignVCenter }
                }
            }
        }
    }
    component WNumber: Setting {
        id: wn
        property string wkey
        property int from: 1
        property int to: 240
        shown: app.loaded && app.s[wkey] !== undefined
        RowLayout {
            spacing: 6
            QQC2.SpinBox {
                id: sb
                from: wn.from; to: wn.to; editable: true
                readonly property int saved: Number(app.s[wn.wkey]) || wn.from
                value: saved        // (not straight from app.s: each reading of it would take back what you're changing)
                onValueModified: wait.restart()
                Timer { id: wait; interval: 700; onTriggered: app.set(wn.wkey, sb.value) }    // once you stop clicking
            }
            QQC2.Label { text: "min"; opacity: 0.65 }
        }
    }
    component Toggle: QQC2.Switch {
        property string key
        property string to: "on"         // what turning it on sets
        checked: app.on(key)
        enabled: app.loaded && app.busy === 0
        onToggled: app.set(key, checked ? to : "off")
    }
    // Where to change something in Plasma, and a button that opens that page
    component PlasmaPage: Setting {
        id: pp
        property string kcmName
        property string button: "Open"
        DotButton { label: pp.button; glyph: app.glyphs.open; Accessible.name: pp.button + " " + pp.name; onClicked: app.kcm(pp.kcmName) }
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
    // words in a section that aren't a setting: not part of a search
    component Note: QQC2.Label {
        property bool shown: true
        readonly property bool live: shown && app.query === ""
        visible: live
        Layout.fillWidth: true; Layout.preferredWidth: 1; wrapMode: Text.Wrap; textFormat: Text.StyledText; font.pixelSize: 12
        leftPadding: 14; rightPadding: 14; topPadding: 9; bottomPadding: 9
        background: Item { Rectangle { width: parent.width; height: 1; color: app.line } }
    }
    // anything else in a section, found by `words`
    component Block: ColumnLayout {
        id: blk
        property string words
        property bool shown: true
        readonly property var section: app.above(parent, "isSection")
        readonly property bool live: shown && app.hit(words + " " + (section ? section.title : ""))
        default property alias content: inner.data
        visible: live
        Layout.fillWidth: true; spacing: 0
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: app.line }
        ColumnLayout { id: inner; Layout.fillWidth: true; Layout.margins: 10; Layout.leftMargin: 14; Layout.rightMargin: 14; spacing: 6 }
    }
    component Group: ColumnLayout {
        property bool shown: true
        Layout.fillWidth: true; visible: shown
    }
    // a heading and its box. Long ones fold, with what is set now on the right. With nothing to show, it goes.
    component Section: ColumnLayout {
        id: sec
        property string title
        property string about
        property bool fold: false
        property string now
        property bool shown: true
        readonly property bool isSection: true
        readonly property var page: app.above(parent, "isPage")
        readonly property bool folding: fold && app.query === ""
        readonly property bool live: shown && app.anyLive(body.children)
        default property alias rows: body.data
        visible: live
        Layout.fillWidth: true; spacing: 4
        RowLayout {
            visible: !sec.folding && (sec.title !== "" || app.query !== "")
            Layout.fillWidth: true; Layout.topMargin: 8; spacing: 8
            QQC2.Label {
                text: app.query === "" || !sec.page ? sec.title : sec.page.title + (sec.title !== "" && sec.title !== sec.page.title ? ", " + sec.title : "")
                Layout.fillWidth: true; Layout.maximumWidth: Math.ceil(implicitWidth); elide: Text.ElideRight
                font.pixelSize: 13; font.bold: true; color: app.accentText
            }
            Help { id: secMore; visible: sec.about !== "" && app.query === ""; about: sec.title }
            Item { Layout.fillWidth: true }
        }
        Small { visible: secMore.checked && app.query === "" && sec.about !== ""; text: sec.about; opacity: 0.65; Layout.bottomMargin: 4 }
        Rectangle {
            Layout.fillWidth: true; implicitHeight: box.implicitHeight
            radius: 8; color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.035); border.width: 1; border.color: app.line
            ColumnLayout {
                id: box
                width: parent.width; spacing: 0
                QQC2.AbstractButton {
                    id: head
                    visible: sec.folding; checkable: true; hoverEnabled: true; focusPolicy: Qt.StrongFocus
                    Layout.fillWidth: true; implicitHeight: 42; leftPadding: 14; rightPadding: 14
                    Accessible.name: sec.title + (sec.now !== "" ? ", " + sec.now : "") + (checked ? ", open" : ", folded")
                    background: Rectangle { radius: 8; color: head.hovered ? Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.05) : "transparent"; border.width: head.visualFocus ? 1 : 0; border.color: app.accent }
                    contentItem: RowLayout {
                        spacing: 12
                        QQC2.Label { text: sec.title; font.bold: true }
                        QQC2.Label { text: sec.now; Layout.fillWidth: true; Layout.preferredWidth: 1; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; font.pixelSize: 12; opacity: 0.6 }
                        Rectangle {        // the arrow: two sides of a square, on its corner
                            implicitWidth: 7; implicitHeight: 7; rotation: head.checked ? 225 : 45; color: "transparent"; Layout.rightMargin: 3
                            Rectangle { anchors.right: parent.right; width: 2; height: parent.height; color: app.ink; opacity: 0.6 }
                            Rectangle { anchors.bottom: parent.bottom; height: 2; width: parent.width - 2; color: app.ink; opacity: 0.6 }
                        }
                    }
                }
                ColumnLayout { id: body; visible: !sec.folding || head.checked; Layout.fillWidth: true; spacing: 0 }
            }
        }
    }

    // ---- layout: the pages on the left, the open one on the right ----
    readonly property var groups: [["Style", ["Looks", "Colours", "Wallpaper", "Windows"]], ["Desktop", ["Bar", "Widgets", "Dot Search"]],
                                   ["Computer", ["Power", "Touchpad", "Shortcuts", "Terminal", "Dictation"]], ["Dotware", ["Updates", "Doctor"]]]
    readonly property var pages: groups.reduce((all, g) => all.concat(g[1]), [])
    // what `framework-dots-settings open NAME` asks for ("Desktop" was the page the wallpaper was on)
    function goTo(name) {
        var i = pages.indexOf(name === "Desktop" ? "Wallpaper" : name)
        if (i >= 0) { find.text = ""; page = i }
    }
    // 11 by 11, like the bar's icons
    readonly property var icons: ({
        // two cards, one behind the other
        "Looks": ["...########", "...#......#", "...#......#", "########..#", "#......#..#", "#......#..#", "#......#..#", "#......####", "#......#...", "#......#...", "########..."],
        "Power": ["....###....", "..#######..", "..#.....#..", "..#.....#..", "..#.....#..", "..#.###.#..", "..#.###.#..", "..#.###.#..", "..#.###.#..", "..#.....#..", "..#######.."],
        "Windows": ["###########", "#.......#.#", "###########", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "###########"],
        // a drop of colour
        "Colours": [".....#.....", ".....#.....", "....###....", "...#####...", "..#######..", "..#######..", ".#########.", ".#########.", ".#########.", "..#######..", "...#####..."],
        // a picture: a sun over hills
        "Wallpaper": ["###########", "#.........#", "#......##.#", "#......##.#", "#.........#", "#...#.....#", "#..###..#.#", "#.#####.###", "###########", "###########", "..........."],
        // the bar and a pop-up
        "Bar": ["###########", "###########", "...........", "....#######", "....#.....#", "....#.....#", "....#.....#", "....#.....#", "....#.....#", "....#.....#", "....#######"],
        // boards of different sizes
        "Widgets": ["#####.#####", "#...#.#...#", "#...#.#...#", "#...#.#####", "#...#......", "#####.#####", "......#...#", "#####.#...#", "#...#.#...#", "#...#.#...#", "#####.#####"],
        // a magnifying glass
        "Dot Search": ["...####....", "..#....#...", ".#......#..", ".#......#..", ".#......#..", ".#......#..", "..#....#...", "...#####...", ".......##..", "........##.", ".........##"],
        "Dictation": ["....###....", "....###....", "....###....", "....###....", ".#..###..#.", ".#..###..#.", ".#.......#.", "..#.....#..", "...#####...", ".....#.....", "...#####..."],
        "Terminal": ["###########", "#.........#", "#.........#", "#.#.......#", "#..#......#", "#...#.....#", "#..#......#", "#.#..####.#", "#.........#", "#.........#", "###########"],
        "Shortcuts": ["...........", "###########", "#.........#", "#.#.#.#.#.#", "#.........#", "#.#.#.#.#.#", "#.........#", "#..#####..#", "#.........#", "###########", "..........."],
        "Touchpad": ["###########", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "#.........#", "###########", "#....#....#", "#....#....#", "###########"],
        // an arrow down
        "Updates": [".....#.....", ".....#.....", ".....#.....", ".....#.....", ".#...#...#.", "..#..#..#..", "...#.#.#...", "....###....", ".....#.....", "...........", "###########"],
        // a first-aid cross
        "Doctor": ["....###....", "....###....", "....###....", "....###....", "###########", "###########", "###########", "....###....", "....###....", "....###....", "....###...."]
    })
    // what's typed in the search box: every page then shows the options with those words
    property string query: ""
    Shortcut { sequences: [StandardKey.Find]; onActivated: { find.forceActiveFocus(); find.selectAll() } }
    Shortcut { sequences: [StandardKey.Cancel]; enabled: app.query !== "" && !optBox.visible && !filmBox.visible && !reportBox.visible; onActivated: find.text = "" }

    RowLayout {
        anchors.fill: parent; spacing: 0; focus: true
        Keys.onPressed: e => app.turn(e)
        Rectangle {
            Layout.fillHeight: true; Layout.preferredWidth: 190
            color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.04)
            ColumnLayout {
                anchors { fill: parent; margins: Kirigami.Units.largeSpacing; bottomMargin: 2 }
                spacing: 4
                QQC2.TextField {
                    id: find
                    Layout.fillWidth: true; placeholderText: "Search settings"
                    Accessible.name: "Search settings"
                    onTextChanged: { app.query = text.trim().toLowerCase(); scroll.contentItem.contentY = 0 }
                    Keys.onEscapePressed: text = ""
                }
                Flickable {
                    id: side
                    readonly property real edge: Kirigami.Units.largeSpacing        // the bar is in the margin, clear of the buttons
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.rightMargin: -edge; clip: true
                    contentHeight: list.implicitHeight; boundsBehavior: Flickable.StopAtBounds
                    QQC2.ScrollBar.vertical: Bar {}
                    ScrollOnly { parent: side; anchors.fill: parent; z: 5; list: side }
                    function show(item) {
                        var y = item.mapToItem(list, 0, 0).y
                        if (y < contentY) contentY = y
                        else if (y + item.height > contentY + height) contentY = y + item.height - height
                    }
                    ColumnLayout {
                        id: list
                        width: side.width - side.edge; spacing: 0
                        Repeater {
                            model: app.groups
                            ColumnLayout {
                                id: group
                                required property var modelData
                                Layout.fillWidth: true; spacing: 0
                                QQC2.Label { text: group.modelData[0]; font.pixelSize: 11; opacity: 0.55; Layout.topMargin: 6; Layout.leftMargin: 8 }
                                Repeater {
                                    model: group.modelData[1]
                                    QQC2.ItemDelegate {
                                        id: tab
                                        required property string modelData
                                        readonly property int index: app.pages.indexOf(modelData)
                                        Layout.fillWidth: true; implicitHeight: 28; topPadding: 1; bottomPadding: 1; leftPadding: 8
                                        visible: modelData !== "Touchpad" || (app.s.touchpad || "none") !== "none"
                                        text: modelData
                                        highlighted: app.page === index && app.query === ""
                                        onActiveFocusChanged: if (activeFocus) side.show(tab)
                                        onHighlightedChanged: if (highlighted && side.height > 0) side.show(tab)
                                        contentItem: RowLayout {
                                            spacing: 8
                                            Item {
                                                implicitWidth: 20; implicitHeight: 20; Layout.alignment: Qt.AlignVCenter
                                                DotGlyph { anchors.centerIn: parent; rows: app.icons[tab.modelData]; dot: 1.6; color: tab.highlighted ? Kirigami.Theme.highlightedTextColor : app.ink }
                                            }
                                            QQC2.Label { text: tab.modelData; color: tab.highlighted ? Kirigami.Theme.highlightedTextColor : app.ink; Layout.fillWidth: true }
                                        }
                                        onClicked: { find.text = ""; app.page = index; app.message = "" }
                                    }
                                }
                            }
                        }
                        QQC2.Label {
                            Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.topMargin: 6; Layout.leftMargin: 8; wrapMode: Text.Wrap; font.pixelSize: 11; opacity: 0.5
                            text: "Changes apply straight away. The uninstaller undoes them too."
                        }
                    }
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
                QQC2.Label { id: msg; anchors { fill: parent; margins: 8; leftMargin: 16 } text: app.message; textFormat: Text.PlainText; wrapMode: Text.Wrap; verticalAlignment: Text.AlignVCenter }
            }
            Rectangle {      // a look's wallpaper that isn't here: its name, and its page only when asked for
                visible: !!app.missingWall
                Layout.fillWidth: true; implicitHeight: goneRow.implicitHeight + 16
                color: Qt.rgba(app.accent.r, app.accent.g, app.accent.b, 0.15)
                RowLayout {
                    id: goneRow
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 16; rightMargin: 8 }
                    spacing: 8
                    QQC2.Label {
                        Layout.fillWidth: true; Layout.preferredWidth: 1; wrapMode: Text.Wrap; textFormat: Text.PlainText
                        text: app.missingWall ? "The wallpaper \u201c" + app.missingWall.title + "\u201d isn't on this computer, so yours stays. Everything else in the look is set." : ""
                    }
                    QQC2.Button {
                        text: "Workshop page"
                        onClicked: if (/^[0-9]{1,20}$/.test(app.missingWall.id)) app.run("xdg-open 'https://steamcommunity.com/sharedfiles/filedetails/?id=" + app.missingWall.id + "' >/dev/null 2>&1 &")
                    }
                    QQC2.Button { text: "Close"; onClicked: app.missingWall = null }
                }
            }
            Scroller {
                id: scroll
                Layout.fillWidth: true; Layout.fillHeight: true
                contentWidth: availableWidth
                contentHeight: stack.implicitHeight
                ScrollOnly { id: roller; parent: scroll; anchors.fill: parent; z: 5; list: scroll.contentItem }
                // only the open page shows, or while searching every page with something found
                ColumnLayout {
                    id: stack
                    width: scroll.availableWidth; spacing: 0
                    onImplicitHeightChanged: Qt.callLater(() => scroll.contentItem.returnToBounds())       // after something folds shut
                    QQC2.Label {
                        visible: app.query !== ""; font.pixelSize: 22; font.bold: true
                        Layout.fillWidth: true; Layout.preferredWidth: 1; wrapMode: Text.Wrap
                        Layout.topMargin: Kirigami.Units.largeSpacing * 2; Layout.leftMargin: Kirigami.Units.largeSpacing * 3
                        text: app.anyLive(stack.children) ? "Found" : "Nothing by that name. Try a shorter word."
                    }

                    // ---------------- Looks ----------------
                    Page {
                        title: "Looks"
                        about: "A look is your whole setup under one name: colours, wallpaper, glow, gaps, animations, boards, layouts and what the bar shows. Pick one to switch to it, or type <tt>look</tt> in Dot Search."
                        Section {
                            Block {
                                words: "looks look switch " + app.looks.map(l => l.name).join(" ")
                                Flow {
                                    Layout.fillWidth: true; spacing: 12
                                    Repeater {
                                        model: app.looks
                                        QQC2.AbstractButton {
                                            id: card
                                            required property var modelData
                                            readonly property bool current: app.lookOn(modelData)
                                            width: 172; height: 142
                                            enabled: app.loaded && app.busy === 0; hoverEnabled: true
                                            Accessible.name: modelData.name
                                            onClicked: app.look("use", modelData.name)       // (nothing to change: it does nothing)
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
                            }
                            Setting {
                                shown: app.s["look.before"] === "yes"
                                name: "Go back"
                                about: "To how everything was before the last look you picked."
                                QQC2.Button { text: "Undo"; enabled: app.busy === 0; onClicked: app.look("undo") }
                            }
                        }
                        Section {
                            title: "Save yours"
                            Setting {
                                name: "Save how everything looks now"
                                RowLayout {
                                    QQC2.TextField { id: lookName; placeholderText: "Work"; maximumLength: 40; implicitWidth: 220; onAccepted: if (keep.enabled) keep.clicked() }
                                    QQC2.Button {
                                        id: keep
                                        readonly property bool again: app.looks.some(l => !l.ready && l.name.toLowerCase() === lookName.text.trim().toLowerCase())
                                        text: again ? "Replace" : "Save"
                                        enabled: app.loaded && app.busy === 0 && lookName.text.trim() !== ""
                                        onClicked: app.look(nameWall.checked ? "save" : "save --no-name", lookName.text, () => lookName.text = "")
                                    }
                                }
                            }
                            Setting {
                                shown: ["video", "web", "scene"].indexOf(app.s.wallpaper) >= 0
                                name: "Name its wallpaper"; about: "If it's from Wallpaper Engine's Workshop, the look's file says its name and Workshop number, so someone you send it to can get it. Nothing else about your files goes in. Save again after changing this."
                                QQC2.Switch { id: nameWall; checked: true; Accessible.name: "Name its wallpaper" }
                            }
                        }
                        Section {
                            title: "By itself"
                            about: "Looks can switch by themselves. The highest one that applies is used; when none does, everything goes back to how it was. Anything you change yourself in the meantime stays."
                            Block {
                                words: "by itself time place monitor screen battery switch add"
                                Repeater {
                                    model: app.rules
                                    Flow {
                                        id: rule
                                        required property var modelData
                                        required property int index
                                        readonly property bool timed: modelData.when.indexOf(":") > 0
                                        readonly property bool current: !!app.ruleOn && app.ruleOn.when === modelData.when && app.ruleOn.look === modelData.look
                                        Layout.fillWidth: true; spacing: 8; enabled: app.busy === 0
                                        Item { width: 8; height: 32; Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: rule.current ? app.accent : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.2); Accessible.name: rule.current ? "On now" : "Not now" } }
                                        DropDown {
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
                                        QQC2.Label { visible: rule.timed; text: "and"; height: 32; verticalAlignment: Text.AlignVCenter }
                                        RuleTime { id: toAt; part: 1 }
                                        Timer {
                                            id: ruleApply; interval: 900
                                            onTriggered: if (fromAt.value !== toAt.value) app.setRule(rule.index, { when: fromAt.textFromValue(fromAt.value) + "-" + toAt.textFromValue(toAt.value) })
                                        }
                                        DropDown {
                                            implicitWidth: 140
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
                            }
                        }
                        Section {
                            title: "Share"
                            Setting {
                                name: "Your looks are small files"
                                about: "Send one to somebody, or add one you were given. A look can only change the settings above, nothing else on your computer. A wallpaper from Wallpaper Engine's Workshop goes along by name and number, unless you switched that off when saving; your own files never do."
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
                    }

                    // ---------------- Colours ----------------
                    Page {
                        title: "Colours"
                        Section {
                            title: "Accent colour"
                            about: "Recolours the icons, widgets, windows, terminal looks, wallpapers and Floorp theme. Reopen apps like Floorp and btop to see it."
                            Block {
                                words: "colour color orange red pink purple blue cyan green lime yellow white"
                                Flow {
                                    Layout.fillWidth: true; spacing: 10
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
                            }
                            Setting {
                                name: "Any other colour"
                                about: "Type it as #rrggbb, or pick it from a colour window. Very dark colours are lightened so you can see them on black."
                                RowLayout {
                                    Layout.topMargin: 2
                                    QQC2.TextField {
                                        id: hex; placeholderText: "#39ff14"; implicitWidth: 110
                                        readonly property string saved: app.s.accent || ""; text: saved        // (so that reading app.s again leaves what you're typing)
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
                                about: "With your own picture, video, web page or scene, the accent takes a colour that stands out in it and follows when it changes. Black-and-white ones and Dotware's own leave your colour alone."
                                Toggle { key: "accent.wallpaper" }
                            }
                        }
                        Section {
                            title: "Light and dark"
                            Setting {
                                name: "Mode"
                                about: "The same as the Dark/Light button in the bell. Light mode is in beta."
                                Choice {
                                    names: ["Dark", "Light"]; current: ["dark", "light"].indexOf(app.s.mode)
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("mode", ["dark", "light"][i])
                                }
                            }
                            Setting {
                                id: auto
                                shown: app.loaded && (app.s["mode.auto"] || "none") !== "none"
                                readonly property string now: app.s["mode.auto"] || "off"
                                readonly property bool timed: now.indexOf("-") > 0
                                name: "Switch by itself"
                                about: "<b>With the sun</b>: light from sunrise, dark from sunset, for the city your clock shows the weather of (or where Plasma thinks you are). <b>Set times</b>: light between two times you pick. Plasma switches once you've paused a few seconds, and Night Light uses the same times."
                                info: now === "off" ? "" : "Picking Dark or Light yourself turns this off."
                                Choice {
                                    names: ["Off", "With the sun", "Set times"]
                                    current: auto.timed ? 2 : Math.max(0, ["off", "sun"].indexOf(auto.now))
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("mode.auto", ["off", "sun", "07:00-19:00"][i])
                                }
                            }
                            Setting {
                                shown: auto.shown && auto.timed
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
                        }
                        Section {
                            title: "Apps that match"
                            about: "On: the app follows Dotware's accent colour and light or dark. Off: Dotware leaves its colours alone, and yours are back."
                            Repeater {
                                model: [["kitty", "kitty"], ["ghostty", "Ghostty"], ["konsole", "Konsole", "The \"Framework Dots\" profile."], ["alacritty", "Alacritty"], ["fish", "fish", "Its colours and the Dotware prompt."],
                                        ["btop", "btop"], ["bat", "bat"], ["delta", "delta", "Its whole Dotware file."], ["lazygit", "lazygit", "Its whole Dotware file."], ["eza", "eza"], ["micro", "micro"], ["nvim", "Neovim"],
                                        ["floorp", "Floorp and Firefox", "The whole browser theme. Restart the browser to see it."]]
                                Setting {
                                    required property var modelData
                                    shown: app.s["match." + modelData[0]] !== undefined
                                    name: modelData[1]; about: modelData[2] || ""
                                    Toggle { key: "match." + parent.parent.modelData[0] }
                                }
                            }
                        }
                        Section {
                            title: "In Plasma's settings"
                            PlasmaPage { name: "Global Theme"; about: "Dotware and Dotware Light are here too (leave the layout option unticked)."; kcmName: "kcm_lookandfeel" }
                            PlasmaPage { name: "Fonts"; about: "Space Mono everywhere, as set by the installer."; kcmName: "kcm_fonts" }
                            PlasmaPage { name: "Icons"; about: "Nothing Dots."; kcmName: "kcm_icons" }
                            PlasmaPage { name: "Pointer"; about: "The dotted pointer."; kcmName: "kcm_cursortheme" }
                        }
                    }

                    // ---------------- Wallpaper ----------------
                    Page {
                        id: wallPage
                        title: "Wallpaper"
                        Group {
                            id: hero
                            shown: app.loaded && app.hit("wallpaper preview change favourite next settings " + (app.s["wp.Title"] || ""))
                            readonly property bool live: shown
                            readonly property string file: app.film ? app.s["wp.Preview"] || "" : ""
                            readonly property var patterns: ({ blackhole: "Black hole", swirl: "Swirl", dunes: "Dunes", dive: "Black hole → Disc", jet: "Jet", life: "Life", rain: "Rain", stars: "Starfield", waves: "Ocean waves", houses: "Old brick houses", riverwalk: "Riverwalk", reef: "Reef", deepsea: "Deep sea", lake: "Lake camp", train: "Train window" })
                            readonly property int cost: app.webPage ? Number(app.s["wp.WebCost"] || -1) : -1
                            spacing: 8
                            GridLayout {
                                Layout.fillWidth: true; columnSpacing: 18; rowSpacing: 10
                                columns: width >= 420 ? 2 : 1
                                Rectangle {
                                    Layout.preferredWidth: parent.columns === 2 ? Math.round(parent.width * 0.52) : parent.width
                                    Layout.preferredHeight: Math.round(Layout.preferredWidth * 0.6)
                                    radius: 8; color: "#0c0c0c"
                                    Image {
                                        id: shot
                                        anchors.fill: parent; source: app.link(hero.file); autoTransform: true; sourceSize.width: 720
                                        fillMode: Image.PreserveAspectCrop; asynchronous: true; clip: true
                                        Accessible.role: Accessible.Graphic; Accessible.name: "Preview of the wallpaper"
                                    }
                                    Loader {      // with your colour settings, drawn by the wallpaper's own part
                                        anchors.fill: parent; active: shot.status === Image.Ready && tints.changed.some(r => r[6])
                                        source: "../../plasma/wallpapers/framework.dots.wallpaper/contents/ui/Colour.qml"
                                        function of(key, plain) { var r = tints.knobs.find(k => k[1] === key); return r[6] && app.s[key] !== undefined ? Number(app.s[key]) : plain }
                                        onLoaded: {
                                            item.film = shot; item.dpr = Qt.binding(() => Screen.devicePixelRatio)
                                            item.contrast = Qt.binding(() => of("wp.Contrast", 100) / 100); item.saturation = Qt.binding(() => of("wp.Saturation", 100) / 100)
                                            item.warmth = Qt.binding(() => of("wp.Warmth", 0) / 100); item.soft = Qt.binding(() => 0.0002 * of("wp.Blur", 0))
                                        }
                                    }
                                    // no picture of its own: a still in dots, in your accent colour
                                    LookPicture {
                                        anchors.fill: parent; visible: shot.status !== Image.Ready
                                        set: ({ wallpaper: app.film ? app.s.wallpaper : "dots", mode: "dark", accent: String(app.accent), "wp.Pattern": app.s.wallpaper === "dots" ? app.s["wp.Pattern"] || "blackhole" : "blackhole" })
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 4
                                    QQC2.Label {
                                        Layout.fillWidth: true; Layout.preferredWidth: 1; font.pixelSize: 17; font.bold: true; textFormat: Text.PlainText
                                        wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                                        text: app.film ? app.s["wp.Title"] || app.shownFile.split("/").pop()
                                            : app.s.wallpaper === "dots" ? hero.patterns[app.s["wp.Pattern"] || "blackhole"] || "Moving dots"
                                            : app.s.wallpaper === "picture" ? "Black hole picture" : app.s.wallpaper === "other" ? "Not one of Dotware's" : ""
                                    }
                                    QQC2.Label {
                                        Layout.fillWidth: true; Layout.preferredWidth: 1; wrapMode: Text.Wrap; opacity: 0.65; Layout.bottomMargin: 8
                                        text: (({ dots: "Moving dots", video: app.still ? "My picture" : "Video", web: "Web page", scene: "Scene", picture: "Picture", other: "Something else" })[app.s.wallpaper] || "")
                                              + (app.screensNow.length < 2 ? "" : app.wallScreen >= 0 ? ", on this screen" : app.s["screens.differ"] === "on" ? ", on " + app.screensNow[0].name + " (they differ)" : ", on every screen")
                                    }
                                    Flow {
                                        Layout.fillWidth: true; spacing: 8
                                        DotButton { visible: app.film; label: "Change"; glyph: app.glyphs.folder; enabled: app.busy === 0; onClicked: app.pickFilm(app.s.wallpaper) }
                                        DotButton {
                                            readonly property bool lit: app.isFav(app.shownFile)
                                            visible: app.film && app.s.shuffle !== undefined && app.shownFile !== ""
                                            label: "Favourite"; glyph: app.glyphs.star; glyphColor: lit ? app.accent : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.45)
                                            Accessible.name: lit ? "Remove from favourites" : "Add to favourites"
                                            QQC2.ToolTip.visible: hovered; QQC2.ToolTip.text: Accessible.name
                                            onClicked: app.toggleFav({ kind: app.s.wallpaper, title: app.s["wp.Title"] || app.shownFile.split("/").pop(), file: app.shownFile, preview: app.s["wp.Preview"] || "" })
                                        }
                                        DotButton { visible: app.film && app.s.shuffle !== undefined && app.poolCount >= 2; label: "Next"; enabled: app.busy === 0; onClicked: app.shuffleNext() }
                                        DotButton { visible: app.film && app.optRows.length > 0; label: "Settings"; onClicked: optBox.open() }
                                    }
                                }
                            }
                            QQC2.Label {
                                visible: app.film && (app.s["wp.VideoError"] || "") !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; color: app.healthColour.bad
                                text: app.s["wp.VideoError"] === "missing" ? "That file isn't there any more, so the dots are showing. It comes back by itself if the file does."
                                    : app.webPage || app.moving ? "This " + app.filmName + " can't be shown, so the dots are showing. Try another one."
                                    : app.xMissing.indexOf("mp4") >= 0 ? "This video can't be played, so the dots are showing. Your distro leaves out what MP4 videos need: Updates, Extras adds it."
                                    : "This video can't be played, so the dots are showing. The file may be damaged or have only sound, or your system can't decode it: a WebM version may work."
                            }
                            RowLayout {
                                visible: app.film && app.s.paused === "on" && !app.s["wp.VideoError"]; Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing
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
                            QQC2.Label {
                                visible: hero.cost >= 50; Layout.fillWidth: true; wrapMode: Text.Wrap; color: app.healthColour.warn; textFormat: Text.StyledText
                                text: "<b>" + (app.screensNow.length > 1 ? "The wallpapers on your screens are heavy together" : "This " + app.filmName + " is heavy") + ": about " + hero.cost + "% of one processor core.</b> It will drain the battery and may spin up the fan. Fewer frames can help."
                            }
                        }
                        Section {
                            title: "Safe mode"
                            shown: app.safe !== ""
                            Setting {
                                name: app.safe === "both" ? "The moving wallpaper and the window glow are off" : app.safe === "glow" ? "The window glow is off" : "The moving wallpaper is off"
                                also: "safe mode crash"
                                warn: "Plasma crashed three times within 10 minutes. This is in case that was why."
                                DotButton { label: app.safe === "both" ? "Put both back" : "Put it back"; enabled: app.busy === 0; onClicked: app.safeOff() }
                            }
                        }
                        Section {
                            title: "Wallpaper"
                            Setting {
                                shown: app.screensNow.length > 1; name: "Screen"
                                about: "Pick one screen to give it a wallpaper of its own."
                                info: app.screensNow.map(c => app.plain(c.name + ": " + (app.screensShow[c.n] || "?"))).join("<br>") + "<br>"
                                    + (app.wallScreen >= 0 ? "Change, Next and the settings below are for the chosen screen only."
                                       : "Change, Next and the settings below go to every screen.")
                                Row {
                                    spacing: 8
                                    DropDown {
                                        model: ["All screens"].concat(app.screensNow.map(c => c.name)); implicitWidth: 220
                                        currentIndex: 1 + app.screensNow.findIndex(c => c.n === app.wallScreen); enabled: app.busy === 0
                                        onActivated: i => { app.wallScreen = i < 1 ? -1 : app.screensNow[i - 1].n; app.refresh() }
                                    }
                                    DotButton {
                                        visible: app.s["screens.differ"] === "on"; enabled: app.busy === 0
                                        label: "Same on all"; Accessible.name: "Put " + (app.screensNow[Math.max(0, app.screensNow.findIndex(c => c.n === app.wallScreen))] || {}).name + "'s wallpaper on every screen"
                                        QQC2.ToolTip.visible: hovered; QQC2.ToolTip.text: Accessible.name
                                        onClicked: { app.set("wallpaper", "same"); app.wallScreen = -1 }
                                    }
                                }
                            }
                            Setting {
                                name: "Kind of wallpaper"; also: "wallpaper moving dots video web page scene black hole picture photo image my own"
                                warn: app.s.wallpaper === "other" ? "Something else is on the desktop now." : ""
                                DropDown {
                                    readonly property var values: ["dots", "video", "web", "scene", "picture"]
                                    model: ["Moving dots", "My video or picture", "Web page", "Scene", "Black hole picture"]; implicitWidth: 220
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
                        }
                        Section {
                            title: "Shuffle"
                            Setting {
                                id: shuf
                                readonly property bool enough: app.poolCount >= 2
                                shown: app.s.shuffle !== undefined && (app.film || app.favs.length > 0 || app.s.shuffle !== "off")
                                name: "Change by itself"; also: "shuffle favourites"
                                about: "Goes through your favourites in random order, each once before one repeats." + (app.screensNow.length > 1 ? " On every screen." : "")
                                       + " When the video ends: a short one repeats until it has played for the time you pick; pictures, web pages and scenes, which have no end, stay at least 30 minutes."
                                info: (enough ? "" : app.pool ? "That playlist needs at least two wallpapers. Add more under Favourites, or shuffle from all." : app.favCount === 1 ? "You have one favourite. Star one more to shuffle between them." : "Star at least two wallpapers first, to shuffle between them.")
                                      + (app.s.shuffle !== "off" && !app.film ? " It waits while the dots or the black hole picture are on the desktop." : "")
                                Row {
                                    spacing: 8
                                    DropDown {
                                        readonly property var values: ["off", "30min", "hour", "day", "end"]
                                        model: ["Off", "Every 30 minutes", "Every hour", "Every day", "When the video ends"]; implicitWidth: 210
                                        Accessible.name: "Shuffle"
                                        currentIndex: Math.max(0, values.indexOf(app.s.shuffle))
                                        enabled: app.busy === 0 && (shuf.enough || app.s.shuffle !== "off")
                                        onActivated: i => app.set("shuffle", values[i])
                                    }
                                    DropDown {
                                        readonly property var values: ["1", "5", "15", "30"]
                                        visible: app.s.shuffle === "end"
                                        model: ["After 1 minute or more", "After 5 minutes or more", "After 15 minutes or more", "After 30 minutes or more"]; implicitWidth: 230
                                        Accessible.name: "Play each one for at least"
                                        currentIndex: values.indexOf(app.s["shuffle.min"] || "5")
                                        enabled: app.busy === 0
                                        onActivated: i => app.set("shuffle.min", values[i])
                                    }
                                }
                            }
                            Setting {
                                shown: app.s.shuffle !== undefined && app.playlists.length > 0
                                name: "Shuffle from"; also: "playlist favourites"
                                about: "All your favourites, or only the ones in one playlist. Next follows the same choice."
                                DropDown {
                                    model: ["All favourites"].concat(app.playlists.map(p => p.name)); implicitWidth: 210
                                    Accessible.name: "Shuffle from"
                                    currentIndex: 1 + app.playlists.indexOf(app.pool)
                                    enabled: app.busy === 0
                                    onActivated: i => app.set("shuffle.list", i < 1 ? "" : app.playlists[i - 1].name)
                                }
                            }
                            Setting {
                                shown: app.s.shuffle !== undefined && (app.favs.length > 0 || app.playlists.length > 0)
                                name: "Favourites"; info: app.favCount + " saved"; also: "playlists"
                                DotButton { label: "Show"; glyph: app.glyphs.star; Accessible.name: "Favourites"; onClicked: app.pickFilm("fav") }
                            }
                            Setting {
                                shown: app.loaded && app.s["wallpaper.key"] !== undefined
                                name: "Super+Shift+W for the next one"; also: "shortcut key next wallpaper favourites"
                                about: "Press it anywhere to show another favourite, from the playlist shuffle uses if you picked one. You can change the key in KDE's Shortcuts, under Next wallpaper."
                                Toggle { key: "wallpaper.key" }
                            }
                            Setting {
                                shown: app.loaded && app.s["wallpaper.modes"] !== undefined
                                name: "Day and night"
                                about: "Light mode and dark mode each keep their own wallpaper. What you choose while in one belongs to it."
                                Toggle { key: "wallpaper.modes" }
                            }
                        }
                        Section {
                            title: "On battery or with a monitor"
                            about: "Another wallpaper for as long as that lasts. Afterwards the usual one comes back, on each screen. If you choose one yourself in the meantime, that one stays, also afterwards. With a monitor plugged in on battery, the monitor's is used. Shuffle waits meanwhile. It switches by itself while Dotware's battery, the bell or Dot Search is in a bar."
                            shown: app.s["wallpaper.monitor"] !== undefined
                            component When: Setting {
                                id: wh
                                property string when
                                readonly property string now: app.s["wallpaper." + when] || "off"
                                readonly property var picks: {
                                    var l = [["No change", "off"], ["The one showing now", "now"]]
                                    Object.keys(hero.patterns).forEach(k => l.push([hero.patterns[k], k]))
                                    l.push(["Black hole picture", "picture"])
                                    app.favs.forEach(f => { if (f.there) l.push([f.title, f.file]) })
                                    if (!l.some(x => x[1] === now)) l.splice(1, 0, [app.s["wallpaper." + when + ".title"] || now, now])
                                    return l
                                }
                                info: app.s["wallpaper.when"] === when ? "On now" : ""
                                also: "situation wallpaper switch"
                                DropDown {
                                    model: wh.picks.map(x => x[0]); implicitWidth: 220; Accessible.name: wh.name
                                    currentIndex: wh.picks.findIndex(x => x[1] === wh.now)
                                    enabled: app.busy === 0
                                    onActivated: i => { var v = wh.picks[i][1]; if (v !== wh.now) app.set("wallpaper." + wh.when, v); currentIndex = Qt.binding(() => wh.picks.findIndex(x => x[1] === wh.now)) }
                                }
                            }
                            When { when: "battery"; name: "On battery"; shown: app.s.battery === "yes" }
                            When { when: "monitor"; name: app.s.battery === "no" ? "With a second screen" : "With a monitor"; about: "Your favourites are in the list too. For any other wallpaper, show it first, then pick <b>The one showing now</b>." }
                        }
                        Section {
                            title: "Picture"
                            shown: app.s.wallpaper === "dots" || app.film
                            about: app.film ? "Look, brightness, sound and the like are remembered for this " + app.filmName + " only." : ""
                            Setting {
                                shown: app.s.wallpaper === "dots"; name: "Pattern"; also: pat.model.join(" ")
                                DropDown {
                                    id: pat
                                    readonly property var values: ["blackhole", "swirl", "dunes", "dive", "jet", "life", "rain", "stars", "waves", "houses", "riverwalk", "reef", "deepsea", "lake", "train"]
                                    model: ["Black hole", "Swirl", "Dunes", "Black hole → Disc", "Jet (tall screens)", "Life", "Rain", "Starfield", "Ocean waves", "Old brick houses", "Riverwalk", "Reef", "Deep sea", "Lake camp", "Train window"]; implicitWidth: 220
                                    currentIndex: Math.max(0, values.indexOf(app.s["wp.Pattern"] || "blackhole"))
                                    enabled: app.busy === 0
                                    onActivated: i => app.set("wp.Pattern", values[i])
                                }
                            }
                            Setting {
                                shown: app.s.wallpaper === "dots" && ["houses", "riverwalk"].indexOf(app.s["wp.Pattern"]) >= 0 || app.scenery; name: "Time of day"; also: "houses riverwalk city night dusk sunset windows"
                                about: "As it is outside: " + (app.scenery ? "light by day and dark at night" : "the windows light up at dusk and go dark late in the evening") + ", by the sun at Night Light's place or your clock's city. Without either, the day is from 7:00 to 19:00."
                                Choice {
                                    names: ["As it is outside", "Always night"]; current: Math.max(0, ["day", "night"].indexOf(app.s["wp.SceneTime"]))
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("wp.SceneTime", ["day", "night"][i])
                                }
                            }
                            Setting {
                                shown: app.scenery; name: "Season"; also: "spring summer autumn winter snow"; about: "The real one goes by the date, on your half of the world if you've set a city."
                                DropDown {
                                    readonly property var values: ["real", "spring", "summer", "autumn", "winter"]
                                    model: ["The real one", "Spring", "Summer", "Autumn", "Winter"]; implicitWidth: 220
                                    currentIndex: Math.max(0, values.indexOf(app.s["wp.SceneSeason"])); enabled: app.busy === 0
                                    onActivated: i => app.set("wp.SceneSeason", values[i])
                                }
                            }
                            Setting {
                                shown: app.scenery; name: "Weather"; also: "clear clouds rain storm snow fog"; about: "The real one is the weather where you are, from the Dot Board Weather widget with your city set. Without it, the sky is clear."
                                DropDown {
                                    readonly property var values: ["real", "clear", "cloudy", "rain", "storm", "snow", "fog"]
                                    model: ["The real one", "Clear", "Cloudy", "Rain", "Storm", "Snow", "Fog"]; implicitWidth: 220
                                    currentIndex: Math.max(0, values.indexOf(app.s["wp.SceneWeather"])); enabled: app.busy === 0
                                    onActivated: i => app.set("wp.SceneWeather", values[i])
                                }
                            }
                            Setting { shown: app.scenery; name: "Animals"; about: "Those of the season, passing by."; Toggle { key: "wp.SceneAnimals" } }
                            Setting { shown: app.s.wallpaper === "dots" && app.s["wp.Pattern"] === "train"; name: "Roads and cars"; also: "car bus lorry van tractor motorbike level crossing traffic"; about: "A road beside the line, one along the hills, and a level crossing now and then."; Toggle { key: "wp.SceneCars" } }
                            Setting {
                                shown: app.scenery || app.undersea || app.s.wallpaper === "dots" && ["houses", "riverwalk"].indexOf(app.s["wp.Pattern"]) >= 0; name: "Colours"; also: "paint colourful full soft real accent"
                                about: "<b>Your colour</b> is the one from Colours. <b>Full paint</b> gives everything its own, like green hills and a blue sky. <b>Soft paint</b> mixes those with yours."
                                Choice {
                                    names: ["Your colour", "Soft paint", "Full paint"]; current: Math.max(0, ["yours", "soft", "full"].indexOf(app.s["wp.ScenePaint"]))
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("wp.ScenePaint", ["yours", "soft", "full"][i])
                                }
                            }
                            Setting {
                                shown: app.s.wallpaper === "dots" && app.s["wp.Pattern"] === "train"; name: "On the table"; about: "What you have with you on the train."
                                also: "mug tea teapot books laptop plant headphones cat lamp scone jam cream phone water bottle"
                                GridLayout {
                                    id: table
                                    readonly property var there: (app.s["wp.SceneTable"] || "").split(",")
                                    columns: 3; columnSpacing: 12; rowSpacing: 0
                                    Repeater {
                                        id: things
                                        model: [["mug", "Mug of tea"], ["teapot", "Teapot"], ["books", "Books"], ["laptop", "Laptop"], ["plant", "Plant"], ["headphones", "Headphones"],
                                                ["cat", "Sleeping cat"], ["lamp", "Lamp"], ["scone", "Scone"], ["phone", "Phone"], ["bottle", "Water bottle"]]
                                        QQC2.CheckBox {
                                            required property var modelData
                                            text: modelData[1]; checked: table.there.indexOf(modelData[0]) >= 0; enabled: app.busy === 0
                                            // (by the ticks, not by `there`: that may still be from before the last one)
                                            onToggled: app.set("wp.SceneTable", things.model.filter((m, i) => things.itemAt(i).checked).map(m => m[0]).join(",") || "none")
                                        }
                                    }
                                }
                            }
                            Setting {
                                shown: app.film; name: "Look"; also: "ascii text typed characters"; about: "Drawn in dots, it matches the rest of the theme. In letters, it's typed in characters from light to dense."
                                Choice {
                                    names: ["As it is", "In dots", "In letters"]; current: Math.max(0, ["plain", "dots", "letters"].indexOf(app.s["wp.VideoLook"]))
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("wp.VideoLook", ["plain", "dots", "letters"][i])
                                }
                            }
                            Setting {
                                shown: app.film && app.drawn; name: app.lettered ? "Letter colours" : "Dot colours"; about: "The wallpaper's: every " + (app.lettered ? "letter" : "dot") + " takes the colour of the picture where it sits."
                                Choice {
                                    names: ["Your accent", "The wallpaper's"]; current: Math.max(0, ["accent", "own"].indexOf(app.s["wp.VideoColour"]))
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("wp.VideoColour", ["accent", "own"][i])
                                }
                            }
                            Setting {
                                shown: app.film && app.drawn; name: app.lettered ? "Letter density" : "Dot density"; about: "More " + (app.lettered ? "letters" : "dots") + " are smaller and show more detail."
                                Choice {
                                    readonly property var values: ["low", "normal", "high", "highest"]
                                    names: ["Low", "Normal", "High", "Highest"]; current: values.indexOf(app.s["wp.VideoDots"] || "normal")
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("wp.VideoDots", values[i])
                                }
                            }
                            Setting {
                                shown: app.moves !== ""; name: "Movement"; also: "living picture animate waves ripple music beat"
                                about: "<b>Ripple</b>: slow waves pass through the " + (app.lettered ? "letters" : "dots") + ". <b>With the music</b>: they swell with it, a ring spreads on the beat, and without music they rest."
                                warn: app.moves === "music" && !app.on("wp.HearMusic") ? "Move with the beat is off, under Sound and music, so it stays still." : ""
                                Choice {
                                    readonly property var values: ["still", "ripple", "music"]
                                    names: ["Still", "Ripple", "With the music"]; current: Math.max(0, values.indexOf(app.moves))
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("wp.VideoMove", values[i])
                                }
                            }
                            Setting {
                                shown: app.film && !app.webPage; name: "Fit"; about: "For a " + app.filmName + " that isn't your screen's shape: fill the screen, show all of it, or stretch."
                                Choice {
                                    names: ["Fill", "Show all", "Stretch"]; current: Math.max(0, ["fill", "fit", "stretch"].indexOf(app.s["wp.VideoFit"]))
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("wp.VideoFit", ["fill", "fit", "stretch"][i])
                                }
                            }
                            Setting {
                                shown: app.film && !app.webPage && (app.s["wp.VideoFit"] || "fill") === "fill"; name: "Keep"; about: "The part that stays when the edges are cut off."
                                DropDown {
                                    readonly property var values: ["middle", "top", "bottom", "left", "right"]
                                    model: ["Middle", "Top", "Bottom", "Left", "Right"]; implicitWidth: 160
                                    currentIndex: Math.max(0, values.indexOf(app.s["wp.VideoKeep"])); enabled: app.busy === 0
                                    onActivated: i => app.set("wp.VideoKeep", values[i])
                                }
                            }
                            Setting {
                                shown: app.s.wallpaper === "video" && !app.moving && app.s["wp.VideoFrom"] !== undefined; name: "Part to play"; also: "trim start end skip intro"
                                info: app.partText(Number(app.s["wp.VideoFrom"] || 0), Number(app.s["wp.VideoTo"] || 0))
                                about: "Skips an intro or a logo: the video plays from the start you choose to the end you choose, over and over."
                                DotButton { label: "Choose"; Accessible.name: "Choose the part to play"; enabled: app.busy === 0; onClicked: partBox.start() }
                            }
                            Setting {
                                shown: !app.webPage && (!app.still || app.moves === "ripple"); name: "Speed"; info: Math.round(sp.value) + "%"
                                QQC2.Slider {
                                    id: sp; from: 25; to: 200; stepSize: 5; implicitWidth: 220
                                    value: Number(app.s["wp.Speed"] || 100); enabled: app.busy === 0
                                    onPressedChanged: if (!pressed) app.set("wp.Speed", Math.round(value))
                                }
                            }
                            Setting {
                                name: "Brightness"; info: Math.round(br.value) + "%"
                                QQC2.Slider {
                                    id: br; from: 40; to: 250; stepSize: 5; implicitWidth: 220
                                    value: Number(app.s["wp.Brightness"] || 100); enabled: app.busy === 0
                                    onPressedChanged: if (!pressed) app.set("wp.Brightness", Math.round(value))
                                }
                            }
                            Setting { shown: app.s.wallpaper === "dots" && !app.scenery && !app.undersea; name: "Weather (beta)"; about: (app.s["wp.Pattern"] === "rain" ? "Heavier rain when it rains where you are." : "Rain and snow where you are.") + " Needs the Dot Board Weather widget with your city set."; Toggle { key: "wp.ShowWeather" } }
                            Setting {
                                shown: app.s["wp.FollowDay"] !== undefined && (app.s.wallpaper === "dots" || app.film && app.drawn && app.s["wp.VideoColour"] !== "own")
                                name: "Follow the day"; also: "sunrise sunset dawn dusk night time sun"
                                about: "The dots turn warmer and softer at dawn and dusk, and dimmer and cooler at night. The sun is worked out here, for Night Light's place or your clock's city; without either, the day is from 7:00 to 19:00."
                                Toggle { key: "wp.FollowDay" }
                            }
                            Setting {
                                shown: app.s.wallpaper === "dots" && app.s["wp.AutoTall"] !== undefined; name: "Jet on tall screens"; also: "portrait vertical rotated monitor"
                                about: "A screen that's taller than it is wide shows the Jet. Turn it off to see the pattern you picked there too."
                                Toggle { key: "wp.AutoTall" }
                            }
                            Setting {
                                shown: clockSets.there; name: "Clock in the dots"; also: "time hours minutes digits"
                                about: "The wallpaper's own dots tell the time."
                                Toggle { id: clockSets; readonly property bool there: app.s["wp.DotClock"] !== undefined && (app.s.wallpaper === "dots" || app.film && app.s["wp.VideoLook"] === "dots"); key: "wp.DotClock" }
                            }
                            Setting {
                                shown: clockSets.there && app.on("wp.DotClock"); name: "Clock style"; also: "woven starlings fireflies swarm flock"
                                about: "<b>Woven in</b>: the digits glow through the picture. <b>Starlings</b> and <b>Fireflies</b>: when the minute changes, the dots scatter, fly for a few seconds and form the new time."
                                Choice {
                                    readonly property var values: ["woven", "starlings", "fireflies"]
                                    names: ["Woven in", "Starlings", "Fireflies"]; current: Math.max(0, values.indexOf(app.s["wp.DotClockStyle"])); enabled: app.busy === 0
                                    onPicked: i => app.set("wp.DotClockStyle", values[i])
                                }
                            }
                            Setting {
                                shown: clockSets.there && app.on("wp.DotClock"); name: "Clock place"
                                Choice {
                                    readonly property var values: ["top", "centre", "low"]
                                    names: ["Top", "Centre", "Lower third"]; current: Math.max(0, values.indexOf(app.s["wp.DotClockPlace"])); enabled: app.busy === 0
                                    onPicked: i => app.set("wp.DotClockPlace", values[i])
                                }
                            }
                            Setting {
                                shown: clockSets.there && app.on("wp.DotClock"); name: "Clock size"
                                Choice {
                                    readonly property var values: ["small", "medium", "large"]
                                    names: ["Small", "Medium", "Large"]; current: Math.max(0, values.indexOf(app.s["wp.DotClockSize"])); enabled: app.busy === 0
                                    onPicked: i => app.set("wp.DotClockSize", values[i])
                                }
                            }
                            Setting {
                                shown: clockSets.there && app.on("wp.DotClock"); name: "Clock hours"; also: "12 24 hour format am pm"
                                Choice {
                                    readonly property var values: ["auto", "12", "24"]
                                    names: ["As KDE has it", "12", "24"]; current: Math.max(0, values.indexOf(app.s["wp.DotClockHours"])); enabled: app.busy === 0
                                    onPicked: i => app.set("wp.DotClockHours", values[i])
                                }
                            }
                            Setting { shown: app.undersea; name: "Fish follow the mouse"; also: "pointer cursor reef deep sea"; about: "Move it over empty desktop and they come to see it. They lose interest once it has kept still for a while."; Toggle { key: "wp.ReactPointer" } }
                            Setting {
                                shown: clockSets.there && app.s["wp.Welcome"] !== undefined; name: "Welcome back"; also: "unlock lock screen gather"
                                about: "After you unlock the screen, the dots fly in and form the picture. Never behind windows, or with KDE's animation speed set to instant."
                                Toggle { key: "wp.Welcome" }
                            }
                            Setting {
                                shown: clockSets.there && app.s["wp.Party"] !== undefined; name: "Fireworks"; also: "new year celebration countdown party"
                                about: "At midnight on New Year's Eve, or the first time you see your desktop on New Year's Day, and when a countdown on the desktop ends. Never behind windows that cover it."
                                RowLayout {
                                    spacing: 10
                                    DotButton { label: "Try it"; Accessible.name: "Try the fireworks"; enabled: app.busy === 0; onClicked: app.set("wp.Show", "fireworks") }
                                    Toggle { key: "wp.Party" }
                                }
                            }
                            Setting {
                                shown: clockSets.there && app.s.battery === "yes" && app.s["wp.Charging"] !== undefined; name: "Charging"; also: "plug in charger battery animation"
                                about: "Plug in the charger, and the dots show how full the battery is. Never behind windows that cover the desktop."
                                Toggle { key: "wp.Charging" }
                            }
                            Setting {
                                shown: clockSets.there && app.s.battery === "yes" && app.on("wp.Charging") && app.s["wp.ChargeLook"] !== undefined; name: "Charging animation"; also: "big number quiet ripple counter plant treasure chest pump surprise"
                                about: "Surprise me plays another one each time."
                                RowLayout {
                                    spacing: 10
                                    DotButton { label: "Try it"; Accessible.name: "Try the charging animation"; enabled: app.busy === 0; onClicked: app.set("wp.Show", "charging") }
                                    DropDown {
                                        readonly property var values: ["surprise", "number", "quiet", "counter", "plant", "chest", "pump"]
                                        model: ["Surprise me", "Big number", "Quiet", "Counter", "Plant", "Treasure chest", "Pump"]; implicitWidth: 160; Accessible.name: "Charging animation"
                                        currentIndex: Math.max(0, values.indexOf(app.s["wp.ChargeLook"])); enabled: app.busy === 0
                                        onActivated: i => app.set("wp.ChargeLook", values[i])
                                    }
                                }
                            }
                            Setting { name: "Smooth changes"; about: "A new video, web page or scene shows through the old one as it breaks into dots. Never with KDE's animation speed set to instant."; Toggle { key: "wp.Smooth" } }
                            Setting {
                                shown: app.on("wp.Smooth") && app.s["wp.SmoothLook"] !== undefined; name: "Change effect"; also: "transition dots wipe spiral honeycomb surprise"
                                about: "How the old one goes, for every wallpaper. Surprise me picks another effect each time."
                                DropDown {
                                    readonly property var values: ["dots", "wipe", "spiral", "honeycomb", "surprise"]
                                    model: ["Dots", "Wipe", "Spiral", "Honeycomb", "Surprise me"]; implicitWidth: 160; Accessible.name: "Change effect"
                                    currentIndex: Math.max(0, values.indexOf(app.s["wp.SmoothLook"])); enabled: app.busy === 0
                                    onActivated: i => app.set("wp.SmoothLook", values[i])
                                }
                            }
                        }
                        Section {
                            id: tints
                            title: "Colour"; fold: true
                            shown: app.film && app.s["wp.Contrast"] !== undefined
                            // saturation and warmth don't show in dots or letters of your accent
                            readonly property bool hues: !app.drawn || app.s["wp.VideoColour"] === "own"
                            readonly property var knobs: [["Contrast", "wp.Contrast", 50, 150, 100, "%", true], ["Saturation", "wp.Saturation", 0, 200, 100, "%", hues],
                                                         ["Warmth", "wp.Warmth", -100, 100, 0, "", hues], ["Blur", "wp.Blur", 0, 100, 0, "%", true]]
                            readonly property var changed: knobs.filter(r => app.s[r[1]] !== undefined && Number(app.s[r[1]]) !== r[4])
                            now: changed.filter(r => r[6]).map(r => r[0] + " " + Number(app.s[r[1]]) + r[5]).join(", ") || "As it is"
                            function reset(keys) { if (keys.length) app.set(keys[0], tints.knobs.find(r => r[1] === keys[0])[4], () => reset(keys.slice(1))) }
                            Repeater {
                                model: 4
                                Setting {
                                    id: tint
                                    required property int index
                                    readonly property var row: tints.knobs[index]
                                    shown: row[6]; name: row[0]; info: Math.round(ts.value) + row[5]
                                    about: index === 2 ? "Left is cooler, right is warmer." : ""
                                    QQC2.Slider {
                                        id: ts; from: tint.row[2]; to: tint.row[3]; stepSize: 5; implicitWidth: 220
                                        value: Number(app.s[tint.row[1]] === undefined ? tint.row[4] : app.s[tint.row[1]]); enabled: app.busy === 0
                                        onPressedChanged: if (!pressed) app.set(tint.row[1], Math.round(value))
                                    }
                                }
                            }
                            Setting {
                                shown: tints.changed.length > 0; name: "Back to normal"
                                DotButton { label: "Reset"; Accessible.name: "Reset the colour"; enabled: app.busy === 0; onClicked: tints.reset(tints.changed.map(r => r[1])) }
                            }
                        }
                        Section {
                            title: "Sound and music"
                            shown: app.s.wallpaper === "dots" || app.film
                            Setting { shown: app.film && !app.moving; name: "Sound"; about: "Plays the " + app.filmName + "'s own sound, if it has any."; Toggle { key: app.webPage ? "wp.WebSound" : "wp.VideoSound" } }
                            Setting {
                                shown: app.film && !app.moving && app.s[app.webPage ? "wp.WebSound" : "wp.VideoSound"] === "on"
                                name: "Volume"; info: Math.round(vol.value) + "%"; about: "How loud this " + app.filmName + " is, next to your other sounds."
                                QQC2.Slider {
                                    id: vol; from: 0; to: 100; stepSize: 5; implicitWidth: 220
                                    value: Number(app.s["wp.Volume"] || 50); enabled: app.busy === 0
                                    onPressedChanged: if (!pressed) app.set("wp.Volume", Math.round(value))
                                }
                            }
                            Setting {
                                shown: app.film && !app.webPage && !app.moving && app.s["wp.VideoSound"] === "on"
                                name: "Same loudness"; about: "Turns quiet videos up and loud ones down, so they all play about equally loud. Volume still works on top."
                                warn: app.s.ffmpeg === "no" ? "Needs ffmpeg, which isn't installed: videos play as they are." : ""
                                Toggle { key: "wp.VideoLevel"; enabled: app.s.ffmpeg !== "no" && app.busy === 0 }
                            }
                            Setting {
                                shown: app.film && !app.moving && app.s[app.webPage ? "wp.WebSound" : "wp.VideoSound"] === "on"
                                name: "Quiet while other sound plays"; about: "Music, videos, games and calls come first: the wallpaper fades back in a few seconds after they stop."
                                Toggle { key: "wp.SoundYields" }
                            }
                            Setting { shown: app.s.wallpaper === "dots" || app.webPage || app.moves === "music"; name: "Move with the beat"; about: app.moves === "music" ? "Listens only while music plays and you can see the desktop." : app.webPage ? "Lets " + app.filmName + "s made for it hear how loud the music is." : "All but the black hole and Swirl react to the music playing."; Toggle { key: "wp.HearMusic" } }
                            Setting {
                                shown: app.webPage; name: "Show the song playing"
                                readonly property bool shut: !app.scene && app.s["wp.WebOnline"] === "on"
                                about: "Tells " + app.filmName + "s made for it the title, artist and cover."
                                warn: shut ? "Not while this page may use the internet: it could pass on what you listen to." : ""
                                Toggle { key: "wp.WebSong"; enabled: !parent.parent.shut && app.busy === 0 }
                            }
                            Setting { name: "Lyrics"; about: "The playing song's words, drawn on the wallpaper beside the boards. More in the wallpaper's own settings (right-click the desktop)."; Toggle { key: "wp.Lyrics" } }
                        }
                        Section {
                            title: "Battery and games"; fold: true
                            shown: app.s.wallpaper === "dots" || app.film && (!app.still || app.alive)
                            now: app.s.wallpaper === "dots" ? (app.s["wp.Fps"] || 20) + " frames" + (app.on("wp.PauseBattery") ? ", pauses on battery" : "")
                               : !app.webPage ? (app.alive ? (app.s["wp.Fps"] || 20) + " frames, " : "") + (app.on("wp.VideoPauseBattery") ? (app.alive ? "pauses on battery" : "Pauses on battery") : app.alive ? "moves on battery" : "Plays on battery")
                               : (app.s["wp.WebFps"] || 30) + " frames" + (app.on("wp.WebPauseBattery") ? ", pauses on battery" : app.on("wp.WebSlowBattery") ? ", 15 on battery" : "")
                            Setting {
                                shown: app.s.wallpaper === "dots" || app.alive; name: "Frames per second"; about: app.alive ? "Fewer save battery. The moving dots use the same number." : "Fewer save battery."
                                QQC2.SpinBox {
                                    from: 10; to: 60; stepSize: 5; editable: true
                                    readonly property int saved: Number(app.s["wp.Fps"] || 20); value: saved; enabled: app.busy === 0
                                    onValueModified: fpsApply.restart()
                                    Timer { id: fpsApply; interval: 600; onTriggered: app.set("wp.Fps", parent.value) }
                                }
                            }
                            Setting {
                                shown: app.webPage; name: "Frames per second"
                                readonly property int cost: Number(app.s["wp.WebCost"] || -1)
                                about: "Fewer save battery."
                                info: cost < 0 ? "What this " + app.filmName + " costs shows here after about a minute."
                                    : cost < 15 ? "This " + app.filmName + " is light: about " + cost + "% of one processor core."
                                    : cost < 50 ? "This " + app.filmName + " uses about " + cost + "% of one processor core." : ""
                                warn: cost >= 50 ? (app.screensNow.length > 1 ? "Heavy, all screens together: about " : "Heavy: about ") + cost + "% of one processor core." : ""
                                QQC2.SpinBox {
                                    from: 10; to: 60; stepSize: 5; editable: true
                                    readonly property int saved: Number(app.s["wp.WebFps"] || 30); value: saved; enabled: app.busy === 0
                                    onValueModified: webFpsApply.restart()
                                    Timer { id: webFpsApply; interval: 600; onTriggered: app.set("wp.WebFps", parent.value) }
                                }
                            }
                            Setting { shown: app.s.wallpaper === "dots"; name: "Pause on battery"; about: "It always pauses behind windows that cover the desktop."; Toggle { key: "wp.PauseBattery" } }
                            Setting { shown: app.film; name: "Pause on battery"; about: (app.webPage ? (app.scene ? "Scenes" : "Web pages") + " can use a lot of power." : app.alive ? "A picture that moves uses about as much power as the moving dots." : "Videos use more power than the dots.") + " They always pause behind windows that cover the desktop, and while the screen is locked."; Toggle { key: app.webPage ? "wp.WebPauseBattery" : "wp.VideoPauseBattery" } }
                            Setting {
                                shown: app.webPage && app.s["wp.WebPauseBattery"] === "off"; name: "Fewer frames on battery"
                                about: "At most 15 a second while unplugged. The cost shown above is measured while plugged in."
                                Toggle { key: "wp.WebSlowBattery" }
                            }
                            Setting { name: "Pause while a game is full screen"; about: "On every screen, so the game gets the power. Turn it off to keep another screen's wallpaper playing."; Toggle { key: "wp.PauseGame" } }
                        }
                        Section {
                            title: "Mouse and internet"; fold: true
                            shown: app.webPage
                            now: "Mouse " + (app.on("wp.ReactPointer") ? "on" : "off") + (app.scene ? "" : ", internet " + (app.on("wp.WebOnline") ? "on" : "off"))
                            Setting { name: "Follow the mouse"; about: "Tells the " + app.filmName + " where your pointer is over the desktop, for the ones made to react to it. Clicks on empty desktop reach it too."; Toggle { key: "wp.ReactPointer" } }
                            Setting {
                                shown: !app.scene; name: "Use the internet"
                                about: "Off, the page only gets its own files. Some need this to look right."
                                warn: "Only turn this on for pages you trust: it's someone else's code, running on your computer."
                                Toggle { key: "wp.WebOnline"; to: app.s["wp.Web"] ? "on " + app.s["wp.Web"] : "on" }
                            }
                        }
                    }

                    // ---------------- Windows ----------------
                    Page {
                        title: "Windows"
                        Section {
                            title: "Size"
                            Setting {
                                name: "Everything on screen"
                                about: "Changes KDE's display scaling: the bar, widgets, pop-ups and your apps. Smaller fits more on the screen."
                                Choice {
                                    names: ["Smaller", "Normal", "Large", "Larger"]; current: Math.max(0, ["smaller", "normal", "large", "larger"].indexOf(app.s.size || "normal"))
                                    enabled: app.loaded && app.busy === 0
                                    onPicked: i => app.set("size", ["smaller", "normal", "large", "larger"][i])
                                }
                            }
                        }
                        Section {
                            title: "Window glow"
                            Setting {
                                name: "Glow around the window you're using"
                                about: "A band of dots in your accent colour. It flies over when you switch windows, follows a window you drag, and fills up while the Focus Timer runs. About half a watt."
                                warn: app.safe === "both" || app.safe === "glow" ? "Safe mode switched it off, because Plasma kept crashing. The Doctor page says more." : ""
                                Toggle { key: "glow" }
                            }
                            Setting {
                                name: "Updates per second"
                                about: "How often the settled glow redraws its ripple. Fewer save battery; it still moves smoothly when it flies or follows a window."
                                enabled: app.on("glow")
                                QQC2.SpinBox {
                                    from: 1; to: 10; editable: true
                                    readonly property int saved: Number(app.s["glow.fps"] || 2); value: saved
                                    enabled: app.loaded && app.busy === 0
                                    onValueModified: glowFpsApply.restart()
                                    Timer { id: glowFpsApply; interval: 600; onTriggered: app.set("glow.fps", parent.value) }
                                }
                            }
                            Setting {
                                name: "Pulse to music"
                                about: "While music plays, the band swells with each beat. It listens to the sound going to your speakers, on this computer only. Costs up to about 1 W."
                                enabled: app.on("glow")
                                Choice {
                                    names: ["Off", "On", "Plugged in"]; current: Math.max(0, ["off", "on", "ac"].indexOf(app.s["glow.beat"] || "off"))
                                    enabled: app.loaded && app.busy === 0
                                    onPicked: i => app.set("glow.beat", ["off", "on", "ac"][i])
                                }
                            }
                            Setting {
                                name: "While resizing"
                                about: "Scatter: the dots break loose and chase the window. Stay: the band keeps to the window's edge, which is a little less work."
                                enabled: app.on("glow")
                                Choice {
                                    names: ["Scatter", "Stay"]; current: Math.max(0, ["scatter", "stay"].indexOf(app.s["glow.resize"] || "scatter"))
                                    enabled: app.loaded && app.busy === 0
                                    onPicked: i => app.set("glow.resize", ["scatter", "stay"][i])
                                }
                            }
                        }
                        Section {
                            title: "Gaps"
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
                                    readonly property int saved: Number(app.s.gap || 10); value: saved
                                    enabled: app.loaded && app.busy === 0
                                    onValueModified: gapApply.restart()
                                    Timer { id: gapApply; interval: 600; onTriggered: app.set("gap", parent.value) }
                                }
                            }
                        }
                        Section {
                            title: "Animations"
                            about: "Switch one off and KDE's own animation takes its place."
                            Setting { name: "Windows form from dots and dissolve"; about: "When they open and close."; Toggle { key: "fx.dissolve" } }
                            Setting { name: "Minimize pours into the dock"; Toggle { key: "fx.minimize" } }
                            Setting { name: "Maximize breaks into dots"; about: "While a window grows or shrinks."; Toggle { key: "fx.maximize" } }
                            Setting { name: "Dot Wipe between desktops"; about: "The old windows sweep away as dots and the new ones form behind."; Toggle { key: "fx.desktops" } }
                        }
                        Section {
                            title: "Title bars and Alt+Tab"
                            Setting { name: "Dotted Alt+Tab cards"; about: "Off: KDE's own switcher."; Toggle { key: "alttab" } }
                            Setting { name: "Dotted title bars"; about: "Close, maximise and minimise fill red, green and yellow on hover, in GTK 4 apps and browsers too. Off: KDE's Breeze."; Toggle { key: "titlebars" } }
                        }
                        Section {
                            title: "In Plasma's settings"
                            PlasmaPage { name: "Alt+Tab"; about: "Other switchers and their options."; kcmName: "kcm_kwintabbox" }
                            PlasmaPage { name: "Title bars"; about: "Other window decorations, border size, and which buttons."; kcmName: "kcm_kwindecoration" }
                            PlasmaPage { name: "Other effects"; about: "Every desktop effect, including the ones above."; kcmName: "kcm_kwin_effects" }
                        }
                    }

                    // ---------------- Bar ----------------
                    Page {
                        title: "Bar"
                        about: "What the pop-ups in the bar show. Anything a pop-up or a widget's own <b>Configure</b> already changes stays there. A widget's section shows when it is on a bar or the desktop."
                        Section {
                            title: "The whole bar"
                            Setting {
                                name: "Dense dots in the bar"
                                about: "Finer meters, graphs and covers in the bar and its pop-ups."
                                info: app.s["dense.bar"] === "mixed" ? "On in some widgets now." : ""
                                shown: app.loaded && app.s["dense.bar"] !== undefined && app.s["dense.bar"] !== "none"
                                Toggle { key: "dense.bar" }
                            }
                        }
                        Section {
                            title: "App menu"; fold: true
                            now: app.s.appmenu === "kde" ? "KDE's own" : app.s.appmenu === undefined ? "" : "Dot Menu" + app.nameOf("w.dotmenu.layout", { rail: "Rail", search: "Search first", index: "Index", lists: "Two lists", small: "Small" }, ", ")
                            WChoice { wkey: "appmenu"; name: "Menu"; about: "What the first button in the bar and the Super key open. KDE's own is always there to go back to."; values: ["dot", "kde"]; names: ["Dot Menu", "KDE's own"] }
                            WChoice { wkey: "w.dotmenu.layout"; name: "Layout"; about: "Rail has the categories down the side, Search first your recent apps, and Index every app from A to Z."; values: ["rail", "search", "index", "lists", "small"]; names: ["Rail", "Search first", "Index", "Two lists", "Small"] }
                            WSetting { wkey: "w.dotmenu.showUser"; name: "Your picture and name"; about: "Who's logged in. Clicking it opens your account settings." }
                            WSetting { wkey: "w.dotmenu.showRecent"; name: "Recent apps"; about: "In Rail and Search first." }
                        }
                        Section {
                            title: "Battery"; fold: true
                            now: app.nameOf("w.dotbatterypercent.layout", { tiles: "Tiles", cell: "Cell", dial: "Dial", small: "Small" }, "")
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
                        }
                        Section {
                            title: "Clock and weather"; fold: true
                            now: [({ c: "°C", f: "°F", both: "°C and °F" })[app.s.temps], ({ auto: "KDE's clock", "12": "12-hour", "24": "24-hour" })[app.s.clock]].filter(x => x).join(", ")
                            Setting {
                                name: "Temperatures"
                                about: "In the clock's pop-up and on the weather board. With both, the pop-up shows them side by side and the board takes turns."
                                shown: app.loaded && (app.s.temps || "none") !== "none"
                                info: app.s.temps === "mixed" ? "Mixed" : ""
                                Choice {
                                    names: ["°C", "°F", "Both"]; current: ["c", "f", "both"].indexOf(app.s.temps)
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("temps", ["c", "f", "both"][i])
                                }
                            }
                            Setting {
                                name: "Clock"
                                about: "12 or 24 hours, in the bar, the widgets, the pop-ups and Dot Search. <b>Same as KDE</b> follows Plasma's <b>Region &amp; Language</b>."
                                shown: app.loaded && (app.s.clock || "none") !== "none"
                                info: app.s.clock === "mixed" ? "Mixed" : ""
                                Choice {
                                    names: ["Same as KDE", "12-hour", "24-hour"]; current: ["auto", "12", "24"].indexOf(app.s.clock)
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("clock", ["auto", "12", "24"][i])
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
                        }
                        Section {
                            title: "Focus timer"; fold: true
                            now: app.s["w.dottimer.focusMid"] !== undefined ? app.s["w.dottimer.focusMid"] + " minute rounds" : app.on("quiet") ? "Quiet in rounds" : ""
                            WChoice { wkey: "w.dottimer.layout"; name: "Pop-up layout"; about: "Big time and Small leave out the picture. Small also leaves out the week."; values: ["candle", "dial", "hourglass", "big", "small"]; names: ["Candle", "Dial", "Hourglass", "Big time", "Small"] }
                            WNumber { wkey: "w.dottimer.focusShort"; name: "Short round" }
                            WNumber { wkey: "w.dottimer.focusMid"; name: "Usual round"; about: "The one it starts with." }
                            WNumber { wkey: "w.dottimer.focusLong"; name: "Long round" }
                            WNumber { wkey: "w.dottimer.breakMin"; to: 60; name: "Break" }
                            WSetting { wkey: "w.dottimer.showWeek"; name: "The week's rounds"; about: "How many you finished each day, and your streak." }
                            Setting { name: "Dim other windows during focus rounds"; about: "The windows you're not using fade a little while a Focus Timer round runs, so the one you're working in stands out."; Toggle { key: "focusdim" } }
                            Setting { name: "Quiet during focus rounds"; about: "The Focus Timer turns on Do Not Disturb while a focus round runs, and off again for the break."; Toggle { key: "quiet" } }
                        }
                        Section {
                            title: "Wi-Fi"; fold: true
                            now: app.count(["w.dotnetwork.showBand", "w.dotnetwork.showVpn"]) + " on"
                            WSetting { wkey: "w.dotnetwork.showBand"; name: "Band switch"; about: "2.4, 5 or 6 GHz, when your network has more than one." }
                            WSetting { wkey: "w.dotnetwork.showVpn"; name: "VPN name"; about: "At the top while one is connected." }
                        }
                        Section {
                            title: "Notification center"; fold: true
                            now: app.s["w.dotcenter.tileWifi"] !== undefined ? app.count(["w.dotcenter.tileWifi", "w.dotcenter.tileBluetooth", "w.dotcenter.tileQuiet", "w.dotcenter.tileNight", "w.dotcenter.tileDark"]) + " buttons" : ""
                            WSetting { wkey: "w.dotcenter.tileWifi"; name: "Wi-Fi button" }
                            WSetting { wkey: "w.dotcenter.tileBluetooth"; name: "Bluetooth button" }
                            WSetting { wkey: "w.dotcenter.tileQuiet"; name: "Quiet button"; about: "Do Not Disturb." }
                            WSetting { wkey: "w.dotcenter.tileNight"; name: "Night button"; about: "Night Light." }
                            WSetting { wkey: "w.dotcenter.tileDark"; name: "Dark button"; about: "Light and dark mode." }
                            Setting { name: "KDE's own bell in the tray"; about: "The Dotware bell does the same and more. Pop-ups appear either way."; Toggle { key: "bell" } }
                        }
                        Section {
                            title: "System monitor"; fold: true
                            now: app.nameOf("w.dotsysmon.layout", { tiles: "Tiles", dials: "Dials", chip: "Chip", skyline: "Skyline", small: "Small" }, "")
                            WChoice { wkey: "w.dotsysmon.layout"; name: "Pop-up layout"; about: "Chip draws your own processor, with a block for each core. Small keeps to the main numbers."; values: ["tiles", "dials", "chip", "skyline", "small"]; names: ["Tiles", "Dials", "Chip", "Skyline", "Small"] }
                            WSetting { wkey: "w.dotsysmon.showCpu"; name: "Processor" }
                            WSetting { wkey: "w.dotsysmon.showCores"; name: "Each core"; about: "In Tiles, Chip and Skyline." }
                            WSetting { wkey: "w.dotsysmon.showMemory"; name: "Memory" }
                            WSetting { wkey: "w.dotsysmon.showGpu"; name: "Graphics" }
                            WSetting { wkey: "w.dotsysmon.showDisk"; name: "Disk" }
                            WSetting { wkey: "w.dotsysmon.showStats"; name: "Network, power, fan and uptime" }
                            WSetting { wkey: "w.dotsysmon.showBusiest"; name: "Busiest" }
                        }
                    }

                    // ---------------- Widgets ----------------
                    Page {
                        title: "Widgets"
                        Section {
                            title: "Every board"
                            Setting {
                                name: "Board style"
                                about: "Bare is only the lit dots, Paper is dark dots on a light card, and Round makes circles (notes and the visualiser stay cards). For one board, right-click it and choose <b>Configure</b>."
                                info: app.s.boards === "none" ? "There are no Dot Boards on the desktop." : app.s.boards === "mixed" ? "Your boards have different styles now." : ""
                                enabled: app.loaded && app.s.boards !== "none"
                                DropDown {
                                    readonly property var values: ["card", "bare", "paper", "round"]
                                    model: ["Card", "Bare", "Paper", "Round"]; implicitWidth: 160
                                    currentIndex: values.indexOf(app.s.boards || "card")
                                    displayText: currentIndex < 0 ? "Mixed" : currentText
                                    enabled: app.busy === 0
                                    onActivated: i => app.set("boards", values[i])
                                }
                            }
                            Setting {
                                name: "Dense dots on every board"
                                about: "Four times the dots: finer dots, digits and letters."
                                info: app.s.dense === "none" ? "There are no Dot Boards on the desktop." : app.s.dense === "mixed" ? "On some boards now." : ""
                                enabled: app.s.dense !== "none"
                                Toggle { key: "dense" }
                            }
                        }
                        Section {
                            title: "Layouts"
                            WChoice { wkey: "w.dotweather.layout"; name: "Weather board"; about: "Its layout. Clicking the board shows the days ahead."; values: ["classic", "hours", "strip", "range", "scene", "week", "words", "tiles"]; names: ["Classic", "Hours", "Strip", "Range", "Scene", "Week", "Words", "Tiles"] }
                            WChoice { wkey: "w.dotnotes.layout"; name: "Notes board"; about: "Its layout. Plain is just your text, with nothing to tick."; values: ["list", "receipt", "sticky", "garden", "plain"]; names: ["Checklist", "Receipt", "Sticky notes", "Garden", "Plain"] }
                            WChoice { wkey: "w.dotsystem.layout"; name: "System board"; about: "Its layout. City and Chip draw your own processor."; values: ["city", "numbers", "dials", "chip", "small"]; names: ["City", "Numbers", "Dials", "Chip", "Small"] }
                            WChoice { wkey: "w.dotphone.layout"; name: "Phone board"; about: "Its layout. Split has one big Ring button."; values: ["classic", "phone", "dial", "list", "split"]; names: ["Classic", "Phone", "Dial", "List", "Split"] }
                        }
                        Section {
                            title: "Adding and moving them"
                            Block {
                                words: "add widgets move edit mode configure options"
                                Steps { lines: [
                                    "<b>Add one:</b> right-click the desktop, <b>Add Widgets</b>, and search for <b>Dot</b>.",
                                    "<b>Move them:</b> right-click the desktop and choose <b>Enter Edit Mode</b>.",
                                    "<b>Each widget's own options:</b> right-click the widget and choose <b>Configure</b>."
                                ] }
                            }
                        }
                    }

                    // ---------------- Dot Search ----------------
                    Page {
                        title: "Dot Search"
                        Section {
                            title: "Opening it"
                            Setting {
                                name: "Typing on the desktop opens Dot Search"
                                about: "Instead of KRunner, which stays installed. Alt+Space opens Dot Search either way."
                                Toggle { key: "search" }
                            }
                            WChoice { wkey: "w.dotlauncher.entrance"; values: ["gather", "pop", "off"]; names: ["Gather", "Pop", "Off"]; name: "Search box entrance"; about: "<b>Gather</b>: the window glow's dots fly over and settle round the search box. <b>Pop</b>: it grows a little. Both send a soft ripple through a wallpaper drawn in dots. It opens just as fast either way." }
                            Setting {
                                name: "Learns what you open"
                                about: "What you open after typing something comes first the next time you type the same start. It stays on this computer and fades over a few weeks."
                                QQC2.Button {
                                    text: "Forget it all"
                                    onClicked: app.run('python3 "$HOME/.local/bin/framework-dots-picks" forget', code => app.message = code === 0 ? "Dot Search forgot what you've opened." : "That didn't work.")
                                }
                            }
                        }
                        Section {
                            title: "What it finds"
                            WSetting { wkey: "w.dotlauncher.searchFiles"; name: "All your files"; about: "Any file or folder in your home, by name. <tt>pic beach</tt>, <tt>pdf invoice</tt> or <tt>folder music</tt> shows only that kind, <tt>yesterday</tt> or <tt>pdf last month</tt> what changed then." }
                            WSetting { wkey: "w.dotlauncher.searchInside"; name: "Inside files"; about: "<tt>in: poster</tt> finds notes, PDFs and documents with that word in them. Keys and password files are never opened." }
                            WSetting { wkey: "w.dotlauncher.searchClip"; name: "Clipboard"; about: "<tt>clip</tt> lists what you've copied lately." }
                            WSetting { wkey: "w.dotlauncher.searchMoney"; name: "Money"; about: "<tt>10 usd in eur</tt>. The only one that goes online: it fetches the European Central Bank's daily rates when you type money." }
                            WSetting { wkey: "w.dotlauncher.searchAnswers"; name: "Quick answers"; about: "<tt>ip</tt>, <tt>disk</tt>, <tt>uptime</tt>, <tt>battery</tt>, <tt>memory</tt>, <tt>cpu</tt>, <tt>version</tt>, <tt>wifi</tt>." }
                            WSetting { wkey: "w.dotlauncher.searchQuit"; name: "Quit programs"; about: "<tt>quit firefox</tt> asks it to close." }
                            WSetting { wkey: "w.dotlauncher.searchWindows"; name: "Open windows"; about: "<tt>win</tt> lists the windows on every desktop." }
                            WSetting { wkey: "w.dotlauncher.searchTimers"; name: "Timers"; about: "<tt>timer 10m tea</tt>, <tt>focus</tt>, <tt>stopwatch</tt> on the Focus Timer." }
                            WSetting { wkey: "w.dotlauncher.searchLooks"; name: "Looks"; about: "<tt>look night</tt> switches to a look you saved." }
                            WSetting { wkey: "w.dotlauncher.searchWalls"; name: "Wallpapers"; about: "<tt>wallpaper</tt> lists your favourites and Wallpaper Engine's; <tt>next wallpaper</tt> changes to another favourite, and <tt>playlist</tt> with a name shuffles from that playlist." }
                            WSetting { wkey: "w.dotlauncher.searchQuiet"; name: "Do Not Disturb"; about: "<tt>quiet 1h</tt>, <tt>quiet until 3pm</tt>." }
                            WSetting { wkey: "w.dotlauncher.searchContacts"; name: "Phone contacts"; about: "<tt>call</tt> and <tt>text</tt>, through KDE Connect." }
                            WSetting { wkey: "w.dotlauncher.searchHistory"; name: "Last searches"; about: "The Up arrow brings back what you searched for, before you type. Kept on this computer." }
                            WSetting { wkey: "w.dotlauncher.appsEmpty"; name: "Apps before you type"; about: "The ones you use most, in a row." }
                            WSetting { wkey: "w.dotlauncher.preview"; name: "Preview"; about: "The picture, the first lines of a file or what's in a folder, beside the results. Keys, password files and hidden files are never opened." }
                            WSetting { wkey: "w.dotlauncher.recentEmpty"; name: "Recent files before you type"; about: "The latest files and folders, when Dot Search opens." }
                            WChoice { wkey: "w.dotlauncher.siteRows"; values: [0, 1, 2, 3]; name: "Site searches under the results"; about: "YouTube, Amazon, GitHub… Their keywords (<tt>yt lofi</tt>) work either way." }
                        }
                        Section {
                            title: "Links and contacts"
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
                        }
                    }

                    // ---------------- Power ----------------
                    Page {
                        title: "Power"
                        Section {
                            title: "Battery"
                            Setting {
                                id: pm
                                readonly property var values: app.s.battery !== "no" ? ["laptop", "pc", "auto"] : ["laptop", "pc"]
                                name: "Power mode"; also: "laptop pc auto"
                                about: "Each mode sets the few things that cost power; you can still change any of them on the other pages.<br><b>Laptop</b>: easy on the battery. The wallpaper runs at 20 frames a second and stops on battery; the settled glow updates twice a second.<br><b>PC</b>: smoothest, for a computer that's always plugged in. 60 frames a second, never stops for the battery; glow 8 times a second.<br><b>Auto</b>: Laptop on battery, PC when plugged in, a few seconds after the charger goes in or out."
                                info: !app.loaded ? "" : app.s.power === "custom" && app.s["power.auto"] !== "on" ? "Neither one exactly, right now. Pick one to set them all."
                                    : app.s.battery === "no" && app.s.power !== "pc" ? "This computer has no battery, so PC mode suits it." : ""
                                Choice {
                                    names: pm.values.map(v => ({ laptop: "Laptop", pc: "PC", auto: "Auto" })[v])
                                    current: pm.values.indexOf(app.s["power.auto"] === "on" ? "auto" : app.s.power)
                                    enabled: app.loaded && app.busy === 0
                                    onPicked: i => app.set("power", pm.values[i])
                                }
                            }
                            Setting {
                                shown: app.loaded && app.s.battery !== "no"
                                name: "60 Hz on battery"
                                about: "The built-in screen drops to 60 Hz when you unplug and goes back to its fastest when you plug in. Saves about half a watt (half an hour a charge on a Framework 13)."
                                Toggle { key: "hz60" }
                            }
                            Setting {
                                shown: app.loaded && (app.s.charge || "none") !== "none"
                                name: "Stop charging at"
                                about: app.s.charge === "firmware" || app.s.charge === "setup" ? "" : "Staying below full when you're mostly plugged in helps the battery last for years. The battery pop-up has an 80% switch too."
                                info: app.s.charge === "firmware" ? "A Framework laptop keeps this in its firmware setup: press F2 while it starts, then <b>Advanced</b> → <b>Battery Charge Limit</b>. It holds even while the laptop is off."
                                    : app.s.charge === "setup" ? "This needs a one-time setup with your password: Updates → Extras → Battery charge limit." : ""
                                DropDown {
                                    visible: app.s.charge !== "firmware"
                                    readonly property var values: ["100", "90", "80", "70", "60"]
                                    model: ["No limit", "90%", "80%", "70%", "60%"]; implicitWidth: 220
                                    currentIndex: values.indexOf(String(app.s.charge))
                                    displayText: currentIndex < 0 ? (app.s.charge === "setup" ? "Needs setup" : app.s.charge + "%") : currentText
                                    enabled: app.loaded && app.busy === 0 && app.s.charge !== "setup"
                                    onActivated: i => app.set("charge", values[i] === "100" ? "off" : values[i])
                                }
                            }
                            Setting {
                                name: "What uses power"
                                about: "<b>The moving wallpaper</b> is the biggest: about 3 W on a Framework 13 while it's showing. It pauses behind windows that cover the desktop.<br><b>The window glow</b> is about half a watt (Windows page).<br><b>Move with the beat</b> listens to the music while it plays (Wallpaper page).<br><b>Pulse to music</b> redraws the glow on every beat, up to about 1 W (Windows page)."
                            }
                        }
                    }

                    // ---------------- Touchpad ----------------
                    Page {
                        title: "Touchpad"
                        shown: (app.s.touchpad || "none") !== "none"
                        Section {
                            title: "Haptic touchpad"
                            about: "The touchpad forgets these when it loses power, so Dotware sets them again after you log in and after the laptop wakes."
                            Setting {
                                shown: app.s.touchpad === "setup"
                                name: "Needs a one-time setup"
                                info: "Your password once, for a udev rule that lets you change the touchpad's feel without it."
                                DotButton {
                                    label: app.xState === "installing" ? "Setting up…" : "Set up"; glyph: app.glyphs.down
                                    enabled: app.xState !== "installing"
                                    onClicked: app.installExtras(["touchpad"])
                                }
                            }
                            Setting {
                                name: "Click force"
                                about: "How hard you press for a click."
                                info: app.loaded && !app.s["touchpad.click"] ? "Touchpad's own" : ""
                                Choice {
                                    names: ["Light", "Medium", "Firm"]; current: Number(app.s["touchpad.click"] || 0) - 1
                                    enabled: app.loaded && app.busy === 0 && app.s.touchpad === "ok"
                                    onPicked: i => app.set("touchpad.click", i + 1)
                                }
                            }
                            Setting {
                                name: "Haptic strength"
                                about: "The click you feel."
                                info: !app.s["touchpad.haptic"] ? "Touchpad's own until you move it." : hap.value === 0 ? "Off: no click you can feel" : Math.round(hap.value) + "%"
                                QQC2.Slider {
                                    id: hap; from: 0; to: 100; stepSize: 5; implicitWidth: 220
                                    value: Number(app.s["touchpad.haptic"] || 50)
                                    enabled: app.loaded && app.busy === 0 && app.s.touchpad === "ok"
                                    onPressedChanged: if (!pressed) app.set("touchpad.haptic", Math.round(value))
                                }
                            }
                        }
                        Section {
                            title: "In Plasma's settings"
                            PlasmaPage { name: "Pointer speed, tap to click and scrolling"; kcmName: "kcm_touchpad" }
                        }
                    }

                    // ---------------- Shortcuts ----------------
                    Page {
                        title: "Shortcuts"
                        Section {
                            title: "Dotware keys"
                            about: "The keyboard icon in the top bar lists the rest."
                            Repeater {
                                model: [["Super", "App menu"], ["Alt+Space", "Dot Search"], ["Super+T", "Terminal"], ["Super+Shift+T", "Edit tiles (KDE's, moved)"],
                                        ["Super+H", "Dictation"], ["Super + arrows", "Tile the window (with gaps)"], ["Super+Alt+arrows", "Jump to the window that way"],
                                        ["Alt+Tab", "Switch windows"], ["Alt+`", "Windows of the same app"]]
                                Setting {
                                    required property var modelData
                                    name: modelData[1]; also: modelData[0]
                                    Rectangle {
                                        implicitHeight: 24; implicitWidth: keyText.implicitWidth + 16; radius: 4
                                        color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.07); border.width: 1; border.color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.18)
                                        QQC2.Label { id: keyText; anchors.centerIn: parent; text: parent.parent.parent.modelData[0]; font.pixelSize: 12 }
                                    }
                                }
                            }
                            PlasmaPage { name: "Change any of them"; about: "KDE calls Super \"Meta\" there."; kcmName: "kcm_keys" }
                        }
                    }

                    // ---------------- Terminal ----------------
                    Page {
                        title: "Terminal"
                        Section {
                            title: "Fastfetch"
                            about: "The system summary that fastfetch shows when you open a terminal."
                            Setting {
                                shown: app.s.fastfetch !== "edited" && app.s.fastfetch !== "none" && app.s["fastfetch.styles"] === "yes"
                                name: "Design"
                                about: "<b>Dots</b>: big logo and the full list. <b>Minimal</b>: no logo, a short dotted list."
                                Choice {
                                    names: ["Dots", "Minimal"]; current: ["dots", "minimal"].indexOf(app.s.fastfetch)
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("fastfetch", ["dots", "minimal"][i])
                                }
                            }
                            Setting {
                                name: "Logo"; also: "framework tuxedo system76 thinkpad"
                                about: "Your system's own, or a dotted one of your laptop's brand. It keeps its own colours until you pick an accent colour."
                                DropDown {
                                    readonly property var values: ["os", "framework", "tuxedo", "system76", "thinkpad"]
                                    model: ["Your system", "Framework", "TUXEDO", "System76", "ThinkPad"]; implicitWidth: 160
                                    currentIndex: values.indexOf(app.s["fastfetch.logo"])
                                    enabled: app.busy === 0 && app.s.fastfetch === "dots"
                                    onActivated: i => app.set("fastfetch.logo", values[i])
                                }
                            }
                            Note {
                                shown: app.loaded && (app.s.fastfetch === "edited" || app.s.fastfetch === "none" || app.s["fastfetch.styles"] !== "yes")
                                text: app.s.fastfetch === "edited" ? "Your fastfetch config has your own changes, so it's left alone."
                                    : "The terminal looks aren't installed. Run the installer again and say yes to them."
                            }
                        }
                        Section {
                            title: "Terminals"
                            Setting { name: "Colours"; about: "Ghostty, kitty, Konsole, Alacritty, btop, bat, delta, lazygit and the fish prompt follow the accent colour and light/dark mode by themselves. To keep your own colours in one, see Colours → Apps that match." }
                            Setting { name: "Super+T opens a terminal"; about: "Ghostty if you have it, then kitty, otherwise Konsole." }
                            PlasmaPage { name: "Change which terminal or key"; about: "Search for the terminal's name in Shortcuts."; kcmName: "kcm_keys" }
                        }
                    }

                    // ---------------- Dictation ----------------
                    Page {
                        title: "Dictation"
                        Section {
                            title: "Dictation"
                            about: "Press <b>Super+H</b> anywhere and talk. Tap it to start and again to finish, or hold it while you talk. Speech is turned into text on this computer; nothing is sent online."
                            Note {
                                shown: app.loaded && app.s.dict === "yes" && app.s["dict.whisper"] !== "yes"
                                color: app.accentText
                                text: "It needs <b>whisper.cpp</b> and <b>ydotool</b>. <b>Updates</b> can add them, under Extras."
                            }
                            Note { shown: app.loaded && app.s.dict !== "yes"; text: "Dictation isn't installed. Run the installer again to add it." }
                            Setting {
                                shown: app.s.dict === "yes"; name: "Mode"; also: "accurate live"
                                about: "<b>Accurate</b> reads it all once you finish: best with names, accents and other languages. <b>Live</b> writes as you talk, in English, with a smaller model."
                                Choice {
                                    names: ["Accurate", "Live"]; current: app.s["dict.mode"] === "live" ? 1 : 0
                                    enabled: app.busy === 0
                                    onPicked: i => app.set("dict.mode", ["accurate", "live"][i])
                                }
                            }
                            Setting {
                                shown: app.s.dict === "yes"; name: "Language"
                                about: "Detected by itself, or pick one. Live mode is always English."
                                DropDown {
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
                                shown: app.s.dict === "yes"; name: "Stay cool"
                                about: "Power-saver mode while it works: about half the speed, but hardly any heat."
                                QQC2.Switch {
                                    checked: app.s["dict.cool"] === "yes"; enabled: app.busy === 0
                                    onToggled: app.set("dict.cool", checked ? "yes" : "no")
                                }
                            }
                        }
                        Section {
                            title: "Fan"
                            shown: app.s.dict === "yes" && app.s["dict.fanaccess"] !== "none"           // only on a Framework laptop
                            about: "On a Framework laptop the fan can start while you talk, so it's already moving when the CPU gets hot. Afterwards the laptop's own fan curve takes over again."
                            Setting {
                                shown: app.s["dict.fanaccess"] === "no"
                                name: "Let dictation set the fan"
                                about: "Asks for your password once. It only gives your account access to the fan speed."
                                info: app.xState === "installing" ? "Waiting for your password…" : ""
                                warn: app.xState === "error" ? app.xMsg : ""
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
                                    readonly property int saved: app.s["dict.fan"] === "no" ? 40 : Number(app.s["dict.fan"] || 40); value: saved
                                    enabled: app.busy === 0 && parent.parent.enabled
                                    onValueModified: fanApply.restart()
                                    Timer { id: fanApply; interval: 600; onTriggered: app.set("dict.fan", parent.value) }
                                }
                            }
                        }
                        Section {
                            title: "Shortcut"
                            shown: app.s.dict === "yes"
                            PlasmaPage { name: "Change Super+H"; about: "Under <b>Dotware</b> (KDE calls Super \"Meta\" there)."; kcmName: "kcm_keys" }
                        }
                    }

                    // ---------------- Updates ----------------
                    Page {
                        title: "Updates"
                        Section {
                            Setting {
                                name: "New here?"; about: "A minute's look round: Dot Search, looks, the bar, dictation and the desktop. <b>What's new</b> shows what came with the last big update."
                                also: "what's new features"
                                Row {
                                    spacing: 8
                                    QQC2.Button { text: "What's new"; onClicked: app.run("setsid " + app.tool + " news >/dev/null 2>&1 &") }
                                    QQC2.Button { text: "Take the tour"; onClicked: app.run("setsid " + app.tool + " tour >/dev/null 2>&1 &") }
                                }
                            }
                            Setting {
                                name: app.updState === "checking" ? "Looking for a newer version…"
                                    : app.updState === "updating" ? "Updating…"
                                    : app.updState === "back" ? "Going back…"
                                    : !app.upd.latest ? "Not checked yet"
                                    : app.upd.installed === "unknown" ? "A version is available"
                                    : app.updLeave ? "You have an early version"
                                    : app.updNewer ? (app.upd.early === "on" ? "An early version is available" : "A newer version is available") : "You have the newest version"
                                also: "update version github"
                                about: "Dotware updates from GitHub. Updating keeps everything you chose here, and doesn't need a log out. Or from a terminal: <tt>framework-dots-settings update now</tt>. What changed is on the project's GitHub page."
                                info: app.updState === "updating" || app.updState === "back" ? "About a minute. The bar may blink while it reloads; this window reopens when it's done."
                                     : app.updState === "error" || !app.upd.latest ? ""
                                     : app.upd.installed === "unknown" ? "This copy doesn't say which version it is, so updating once makes sure. Newest: " + app.upd.title
                                     : app.updLeave ? "The one everyone has: " + app.upd.title + ". Switching puts that one here."
                                     : app.updNewer ? "Newest: " + app.upd.title + " (" + String(app.upd.date || "").slice(0, 10) + ")"
                                     : "Installed " + String(app.upd.date || "").slice(0, 10) + ": " + app.upd.title
                                warn: app.updState === "error" ? app.updError : ""
                                RowLayout {
                                    spacing: 8
                                    QQC2.BusyIndicator { running: visible; visible: app.updBusy; implicitWidth: 28; implicitHeight: 28 }
                                    QQC2.Button { text: "Check again"; enabled: !app.updBusy; visible: !app.updNewer || app.updBusy; onClicked: app.checkUpdates() }
                                    DotButton {
                                        label: app.updLeave ? "Switch" : "Update now"; glyph: app.glyphs.down
                                        visible: app.updNewer && !app.updBusy
                                        enabled: app.updState === "" || app.updState === "error"
                                        onClicked: app.updateNow()
                                    }
                                }
                            }
                            Setting {
                                shown: !!app.s["update.before"]; name: "Go back a version"; also: "undo update previous older downgrade"
                                about: "If an update broke something. It downloads the version you had before and puts it back. Your settings stay, but ones that version doesn't know yet may be forgotten."
                                info: "The one installed on " + (app.s["update.before"] || "") + "."
                                DotButton { label: "Go back"; enabled: !app.updBusy; onClicked: app.updateNow(true) }
                            }
                            Setting {
                                name: "Early versions"; also: "beta preview test"
                                about: "New things before everyone else gets them. They've been tested less, so something may break; <b>Go back</b> undoes an update."
                                Toggle { key: "early" }
                            }
                            Setting { name: "Tell me what's new"; also: "news features pop-up popup window notification"; about: "Once after an update: a window when there are new features, a notification when it's only fixes. Never over a game or a video in full screen."; Toggle { key: "news" } }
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
                        }
                        Section {
                            title: "Back up and move"
                            Setting {
                                name: "Everything in one file"; also: "backup back up save load restore export import reinstall another computer"
                                about: "Saves your settings, looks, favourites and what each wallpaper is set to in one file, to load on another computer or after a reinstall. Loading adds to your looks and favourites and takes none away; Undo puts back how it was. Your city, searches and this computer's own settings (charge limit, touchpad, screen) aren't in it, and web pages must be allowed the internet again. Wallpaper files themselves aren't in it."
                                info: app.bkBusy ? "Working…" : app.bkSaid !== "" ? app.bkSaid : "For yourself, not for sharing: it names your wallpaper files. To share a setup, send a saved look."
                                RowLayout {
                                    spacing: 8
                                    QQC2.BusyIndicator { running: visible; visible: app.bkBusy; implicitWidth: 28; implicitHeight: 28 }
                                    DotButton {
                                        label: "Save…"; glyph: app.glyphs.down; enabled: app.busy === 0
                                        // (the file dialog asks before writing over a file, so --replace is your choice made there)
                                        onClicked: app.run("kdialog --title 'Save your settings' --getsavefilename \"$HOME/dotware-backup-$(date +%F).json\" 'Dotware backups (*.json)'", (code, out) => {
                                            var f = out.replace(/\n$/, ""); if (code === 0 && f) app.backup("save --replace " + app.quote(f)) })
                                    }
                                    DotButton {
                                        label: "Load…"; glyph: app.glyphs.up; enabled: app.busy === 0
                                        onClicked: app.run("kdialog --title 'Load your settings' --getopenfilename \"$HOME\" 'Dotware backups (*.json)'", (code, out) => {
                                            var f = out.replace(/\n$/, ""); if (code === 0 && f) app.backup("load " + app.quote(f)) })
                                    }
                                    QQC2.Button { text: "Undo"; visible: app.s["backup.before"] === "yes"; enabled: app.busy === 0; onClicked: app.backup("undo") }
                                }
                            }
                        }
                        Section {
                            title: "Extras"
                            Note {
                                text: app.xMissing.length ? app.s.nixos === "yes" ? "On NixOS these go in your configuration. Tick the ones you want, and Dotware writes the file for you." : "These need your password once. Tick the ones you want, then Install."
                                    : app.s.dict === "yes" && app.s["dict.whisper"] !== "yes" ? "Every extra your system has is installed. Dictation still needs one more program: see the Dictation page."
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
                                shown: app.xMissing.length > 0 || app.xState !== ""
                                name: app.xState === "installing" ? "Installing…" : app.xState === "error" ? "That didn't finish" : app.xState === "done" ? "Done" : ""
                                also: "install extras"
                                info: app.xState === "installing" ? app.xPick.speech !== false && app.xMissing.indexOf("speech") >= 0 ? "KDE may ask for your password. Building the speech program takes a few minutes; leave this window open." : "KDE asks for your password; packages can take a minute." : app.xMsg
                                RowLayout {
                                    spacing: 8
                                    QQC2.BusyIndicator { running: visible; visible: app.xState === "installing"; implicitWidth: 28; implicitHeight: 28 }
                                    DotButton {
                                        readonly property bool nix: app.s.nixos === "yes"
                                        label: nix ? "Write the file" : "Install"; glyph: nix ? app.glyphs.edit : app.glyphs.down
                                        visible: app.xMissing.length > 0
                                        enabled: app.xState !== "installing" && app.xMissing.some(k => app.xPick[k] !== false)
                                        onClicked: app.installExtras()
                                    }
                                }
                            }
                        }
                    }

                    // ---------------- Doctor ----------------
                    Page {
                        title: "Doctor"
                        about: "Checks that every part of Dotware is installed and running. It only looks; nothing changes unless you press a fix."
                        Section {
                            Block {
                                words: "doctor check again copy report a problem bug issue github help feedback"
                                RowLayout {
                                    spacing: 8
                                    QQC2.Button { text: app.checking ? "Checking…" : "Check again"; enabled: !app.checking; onClicked: app.checkHealth() }
                                    DotButton {
                                        property bool reading: false          // (it takes a few seconds)
                                        label: reading ? "Copying…" : "Copy report"; glyph: app.glyphs.copy
                                        enabled: !app.checking && !reading
                                        onClicked: { reading = true; app.run(app.tool + " doctor --report", (code, out) => { reading = false; clip.text = out; clip.selectAll(); clip.copy(); app.message = "Copied the report. Paste it into a bug report on GitHub." }) }
                                    }
                                    DotButton { label: "Report a problem"; glyph: app.glyphs.open; onClicked: reportBox.start() }
                                    QQC2.BusyIndicator { running: app.checking; visible: app.checking; implicitWidth: 28; implicitHeight: 28 }
                                }
                            }
                            Setting {
                                shown: app.s["doctor.weekly"] !== undefined
                                name: "Check once a week"; also: "doctor weekly notification"
                                about: "Quietly, while plugged in. It tells you only if something needs a look that was fine the last time. It uses no internet."
                                Toggle { key: "doctor.weekly" }
                            }
                            Repeater {
                                model: app.health
                                delegate: Block {
                                    id: found
                                    required property var modelData
                                    readonly property string status: modelData[0]
                                    words: "doctor check " + modelData[1] + " " + modelData[2]
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        Layout.leftMargin: found.modelData[1] === "" ? 22 : 0          // a detail under the check before it
                                        Rectangle {
                                            width: 9; height: 9; radius: 4.5; Layout.alignment: Qt.AlignTop; Layout.topMargin: 5
                                            color: app.healthColour[found.status] || Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.3)
                                            visible: found.modelData[1] !== ""
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 1
                                            QQC2.Label { visible: found.modelData[1] !== ""; text: found.modelData[1]; Layout.fillWidth: true; wrapMode: Text.Wrap }
                                            QQC2.Label { text: found.modelData[2]; Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.65; font.pixelSize: 12; textFormat: Text.PlainText }
                                        }
                                        QQC2.Button {
                                            readonly property string fix: found.modelData[3] || ""
                                            visible: fix !== "" && found.status !== "ok"
                                            text: fix === "reinstall" ? "Reinstall" : fix === "safe" ? (app.safe === "both" ? "Put both back" : "Put it back") : fix === "plasma" ? "Start Plasma" : fix === "extras" ? "Open" : fix.indexOf("unit:") === 0 ? "Restart" : "Fix"
                                            onClicked: app.healthFix(fix)
                                        }
                                    }
                                }
                            }
                            Note {
                                shown: !app.checking && app.health.length > 0
                                text: app.health.some(h => h[0] === "bad" || h[0] === "warn") ? "Stuck? Press <b>Report a problem</b> to fill in a bug report on GitHub, or <b>Copy report</b> to paste it somewhere else."
                                    : "Everything looks right."
                            }
                        }
                    }
                }
            }
        }
    }

    // one page
    component Page: Item {
        id: pg
        property string title
        property string about
        property bool shown: true
        readonly property bool isPage: true
        readonly property bool live: shown && app.anyLive(col.children)
        default property alias content: col.data
        visible: app.query === "" ? app.pages[app.page] === title : live
        Layout.fillWidth: true
        implicitHeight: col.implicitHeight + (app.query === "" ? Kirigami.Units.largeSpacing * 5 : 0)
        ColumnLayout {
            id: col
            x: Kirigami.Units.largeSpacing * 3; y: app.query === "" ? Kirigami.Units.largeSpacing * 2 : 0
            width: Math.min(720, pg.width - Kirigami.Units.largeSpacing * 6)
            spacing: Kirigami.Units.largeSpacing
            RowLayout {
                visible: app.query === ""; spacing: 10
                QQC2.Label { text: pg.title; font.pixelSize: 22; font.bold: true }
                Help { id: pageMore; visible: pg.about !== ""; about: pg.title }
            }
            Small { visible: app.query === "" && pageMore.checked && pg.about !== ""; text: pg.about; opacity: 0.65 }
        }
    }
}
