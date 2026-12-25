// The installer's window. install.sh opens it when it can (otherwise it asks in the terminal) and does all the work itself;
// this only shows the choices and writes down the answers. They talk through files in a folder install.sh makes:
//   choices   from install.sh: "key<TAB>value<TAB>label" for each choice this computer has, and "info..." lines
//   ask       from here: the city being typed; install.sh answers in "place" with where that is (city.sh)
//   answer    from here: "go key=value ...", and after it's done "tour" or "close". Closing the window first means no
//   log, step from install.sh: what it says, and "percent<TAB>what it's doing" ("done" and "failed" end it)
// It needs only Qt itself, as nothing of the theme is installed yet.
import QtQuick
import QtQuick.Window
import "place.js" as Place

Window {
    id: app
    title: "Install Dotware"
    width: 1100; height: 630
    minimumWidth: 720; minimumHeight: 560
    visible: true
    color: "#161616"

    readonly property color ink: "#e8e8e8"
    // the window wears the accent colour you pick
    readonly property color accent: /^#[0-9a-f]{6}$/.test(val.color || "") ? val.color : "#f3531a"
    readonly property string dir: Qt.application.arguments[Qt.application.arguments.length - 1]
    readonly property string mono: plain.status === FontLoader.Ready ? plain.name : "monospace"
    readonly property string dots: dotted.status === FontLoader.Ready ? dotted.name : mono
    FontLoader { id: plain; source: "../fonts/space-mono/SpaceMono-Regular.ttf" }
    FontLoader { id: boldFont; source: "../fonts/space-mono/SpaceMono-Bold.ttf" }
    FontLoader { id: dotted; source: "../fonts/fd-dots/FDDots.ttf" }

    property var val: ({})              // key -> value, only for the choices this computer has
    property var label: ({})            // key -> the terminal's words for it, for any this window doesn't know
    property var info: ({})
    property string phase: "choose"     // choose, working, done, failed
    property int page: 0
    property string shown: ""           // the choice the picture is of
    property int percent: 0
    property string step: ""
    property string log: ""

    // ---- the files ----
    function get(name, cb) { var x = new XMLHttpRequest(); x.onreadystatechange = () => { if (x.readyState === XMLHttpRequest.DONE) cb(x.responseText || "") }; x.open("GET", "file://" + dir + "/" + name); x.send() }
    // (not the synchronous kind: Qt leaves the file empty then)
    function put(name, text, then) { var x = new XMLHttpRequest(); x.onreadystatechange = () => { if (x.readyState === XMLHttpRequest.DONE && then) then() }; x.open("PUT", "file://" + dir + "/" + name); x.send(text + "\n") }
    Component.onCompleted: {
        Qt.application.name = "Dotware"
        get("choices", t => {
            var v = {}, l = {}, i = {}
            t.split("\n").forEach(r => { var p = r.split("\t"); if (p.length < 2) return; if (p[0].startsWith("info.")) i[p[0].slice(5)] = p[1]; else { v[p[0]] = p[1]; l[p[0]] = p[2] || p[0] } })
            info = i; label = l; val = v; readLooks()
            put("open", "yes")
        })
    }
    function set(key, v) {
        var c = Object.assign({}, val); c[key] = v
        if (key === "look" && looks[v]) {       // a look is these three, and some smaller settings install.sh knows
            var l = looks[v]; c.color = l.accent; c.wall = l["wp.Pattern"]; if (l.glow === "off") c.glow = "n"
        } else if (key === "color" || key === "wall") c.look = "none"
        if (key === "glow" && v === "y" && c.gap === "0") c.gap = "10"                  // so it has room
        if (c.wall !== "none" && c.color === "wallpaper") c.color = "#f3531a"           // only a picture of your own has colours to match
        val = c; shown = key
    }
    function go() { phase = "working"; put("answer", "go " + Object.keys(val).map(k => k + "=" + (k === "city" ? encodeURIComponent(val[k]) : val[k])).join(" ")) }
    // the ready-made looks, from the theme's own files
    property var looks: ({})
    function readLooks() { ["Dotware", "Phosphor", "Quiet", "Tide"].forEach(n => { var x = new XMLHttpRequest(); x.onreadystatechange = () => { if (x.readyState !== XMLHttpRequest.DONE) return
        try { var l = Object.assign({}, looks); l[n] = JSON.parse(x.responseText).look; looks = l } catch (e) {} }; x.open("GET", Qt.resolvedUrl("../looks/" + n + ".json")); x.send() }) }
    // the city: where the weather service thinks it is
    property string place: ""           // "wait", "?" (couldn't ask), "" (no such place) or its full name
    property string placeOf: ""
    function askCity() { var c = (val.city || "").trim(); if (!c || c === placeOf) return; placeOf = c; place = "wait"; put("ask", c) }
    Timer { id: cityWait; interval: 900; onTriggered: app.askCity() }
    Timer { interval: 400; repeat: true; running: app.place === "wait"; onTriggered: app.get("place", t => { var p = t.trim().split("\t"); if (p[0] === app.placeOf && app.place === "wait") app.place = p[1] || "" }) }
    // what's worth reading afterwards: not each step, only what it added, kept or couldn't do
    function notes() { return log.split("\n").filter(l => /^(Added|Kept|Skipping|Left your|Couldn't|The extras weren't|EasyEffects isn't|The bar and dock may|The taskbar took|Alt\+Space|Claude Code now|.*(title bar))/.test(l)).join("\n") }
    function leave(how) { put("answer", how, Qt.quit) }
    Timer {
        interval: 350; repeat: true; running: app.phase === "working"
        onTriggered: {
            app.get("log", t => { app.log = t.replace(/\x1b\[[0-9;]*m/g, "").trim() })
            app.get("step", t => {
                var p = t.trim().split("\n").pop().split("\t")
                if (p[0] === "done") { app.percent = 100; app.phase = "done" } else if (p[0] === "failed") app.phase = "failed"
                else if (p.length > 1) { app.percent = Number(p[0]); app.step = p[1] }
            })
        }
    }

    // ---- what there is to choose ----
    // pic: a file in pictures/, or a function of the value; without one, the desktop itself is shown, with the parts you picked
    function has(part) { return info[part] === "1" || val[part] === "y" }
    // the desktop widgets there'll be, in the order they're placed
    readonly property var allBoards: ["clock", "music", "weather", "calendar", "notes", "system", "countdown", "phone"]
    readonly property var boards: { var b = ((val.boards && val.boards !== "none" ? val.boards : info.boards) || "").split(","); return allBoards.filter(n => b.indexOf(n) >= 0) }
    readonly property bool weather: has("bar") || boards.indexOf("weather") >= 0
    readonly property bool moves: ["still", "none"].indexOf(val.wall) < 0
    readonly property var known: ({
        bar: { name: "Top bar", about: "The app menu, workspaces, music, clock, battery and Wi-Fi. Your own panels stay." },
        dock: { name: "Dock", about: "Your apps at the bottom of the screen. The nine dots open the app launcher and Dot Search." },
        look: { name: "Start from a look", wide: true, about: ({ Dotware: "Orange dots and the black hole.", Phosphor: "Green, like an old screen, over drifting dunes.", Quiet: "White, slow and dim, without the glow.", Tide: "Blue, with a slow swirl." })[val.look] || "Your own mix. Pick one to start over from it.",
                options: [["Dotware", "Dotware"], ["Phosphor", "Phosphor"], ["Quiet", "Quiet"], ["Tide", "Tide"]] },
        mode: { name: "Windows", about: ({ dark: "Dark windows.", light: "Light grey windows. The desktop, bar and widgets stay dark.", sun: "Light windows by day and dark ones after sunset, by your city's sun." })[val.mode] || "Switches at the times you set.",
                options: info.autosun === "0" ? [["dark", "Dark"], ["light", "Light"]] : [["dark", "Dark"], ["light", "Light"], ["sun", "By the sun"]] },
        color: { name: "Accent colour", about: val.color === "wallpaper" ? "Takes the main colour of your wallpaper, and follows when you change it." : "For the icons, widgets, windows, wallpaper and terminal.",
                 options: [["#f3531a", "Orange"], ["#ff3b3b", "Red"], ["#ff4fa3", "Pink"], ["#a970ff", "Purple"], ["#4c8dff", "Blue"], ["#22d3ee", "Cyan"], ["#39d353", "Green"], ["#39ff14", "Lime"], ["#ffd60a", "Yellow"], ["#f2f2f2", "White"]].concat(val.wall === "none" ? [["wallpaper", "Match my wallpaper"]] : []) },
        wall: { name: "Wallpaper", about: ({ blackhole: "A black hole that slowly turns.", swirl: "A slow swirl of dots.", dunes: "Dunes that drift, faster with your music.", dive: "Dives into the black hole's disc while music plays.", life: "The Game of Life: dots that live, spread and die.",
                    still: "The black hole as a still picture, which uses no power.", none: "Your own wallpaper stays." })[val.wall] + (moves ? " Shows song lyrics, and pauses behind windows." : ""),
                options: [["blackhole", "Black hole"], ["swirl", "Swirl"], ["dunes", "Dunes"], ["dive", "Dive"], ["life", "Life"], ["still", "Still"], ["none", "Keep mine"]], across: 4,
                thumb: v => v === "none" ? "" : v === "still" ? "bare-still" : "pat-" + v },
        menu: { name: "App menu", wide: true, about: ({ rail: "Favorites and recent apps, with the categories down the side.", search: "A big search box first, with your favorites under it.", index: "Every app from A to Z.", lists: "Favorites beside all your apps.", small: "Just a search box and your favorites.", kde: "KDE's own menu, with dotted icons." })[val.menu] || "",
                options: [["rail", "Rail"], ["search", "Search"], ["index", "A to Z"], ["lists", "Lists"], ["small", "Small"], ["kde", "KDE"]], pic: v => ["rail", "search", "index", "lists", "small", "kde"].indexOf(v) >= 0 ? "menu-" + v : "",
                needs: () => has("bar"), needsWhat: "This is in the top bar." },
        gap: { name: "Gaps", about: "Space around windows you tile with Super+arrows." + (val.glow === "y" && val.gap === "0" ? " The glow needs some room to show." : ""), options: [["0", "None"], ["6", "6"], ["10", "10"], ["16", "16"]] },
        power: { name: "Animations", about: ({ laptop: "Easy on the battery: 20 frames a second, and the wallpaper stops on battery.", pc: "Smoothest: 60 frames a second, and the wallpaper never stops for the battery.", auto: "Easy on the battery when unplugged, smoothest when plugged in." })[val.power] || "Your own mix, from Dot Settings.",
                 options: [["laptop", "Laptop"], ["pc", "PC"], ["auto", "Auto"]] },
        boards: { name: "Widgets", many: true, about: boards.length ? "They fit themselves to your screen. You can move them and add more later." : "Nothing on the desktop. You can add widgets later.",
                  options: [["clock", "Clock"], ["music", "Music"], ["weather", "Weather"], ["calendar", "Calendar"], ["notes", "Notes"], ["system", "System"], ["countdown", "Countdown"], ["phone", "Phone"]] },
        bstyle: { name: "Style", about: ({ card: "Dark cards that let a little of the wallpaper through.", bare: "Only the dots, straight on the wallpaper.", paper: "Dark dots on pale paper.", round: "Round, like a watch. Notes stay a card." })[val.bstyle] || "", options: [["card", "Card"], ["bare", "Bare"], ["paper", "Paper"], ["round", "Round"]],
                  needs: () => boards.length > 0, needsWhat: "Pick a widget first." },
        city: { name: "Your city", typed: true, about: !val.city ? "For the weather. It's sent to open-meteo.com, a free weather service. Leave it empty to set it later."
                    : place === "wait" ? "Looking it up…" : place === "?" ? "Couldn't look it up just now. It's used as you typed it." : placeOf !== val.city.trim() ? "For the weather. It's sent to open-meteo.com, a free weather service." : place ? "Found: " + place + "." : "No place called that was found. Try the nearest bigger city.",
                needs: () => weather, needsWhat: "This is for the clock in the bar and the weather widget." },
        temps: { name: "Degrees", about: "On the clock's pop-up and the weather widget.", options: [["c", "°C"], ["f", "°F"], ["both", "Both"]], needs: () => weather, needsWhat: "This is for the clock in the bar and the weather widget." },
        glow: { name: "Window glow", about: "A ring of dots around the window you're using, that follows it as you move it. Uses about half a watt.", pic: v => v === "y" ? "glow-on" : "glow-off" },
        dsearch: { name: "Dot Search on the desktop", about: "Just start typing on the desktop to search. Without it, KDE's own search opens.", pic: "search", needs: () => has("dock"), needsWhat: "This needs the dock, which has the search in it." },
        term: { name: "Terminal looks", about: "For fastfetch, fish, btop and 8 more. Your own files are never replaced.", pic: "windows" },
        ff: { name: "Fastfetch design", about: ({ dots: "The big dotted logo and everything about your computer.", compact: "A small logo and the essentials.", minimal: "No logo, just a few short lines." })[val.ff] || "", pic: v => "fetch-" + v,
              options: [["dots", "Full"], ["compact", "Compact"], ["minimal", "Minimal"]], thumb: v => "fetch-" + v, needs: () => val.term === "y", needsWhat: "This is part of the terminal looks." },
        ghostty: { name: "Ghostty", about: "Dotware's colours and font, in light and dark. Adds one line to your own config.", pic: "ghostty" },
        kitty: { name: "kitty", about: "Dotware's colours and font, in light and dark. Replaces your kitty.conf; the old one is saved.", pic: "kitty" },
        floorp: { name: "Browser theme", about: "Dotted window buttons and a dark, dotted look for " + (info.browsers || "your browser") + ".", pic: "browser" },
        chromium: { name: "Dotted title bar for " + (info.chromium || "your browser"), about: "Uses the same title bar as your other windows, instead of the browser's own.", pic: "titlebars" },
        claude: { name: "Claude Code limits", about: "Shows how much of your plan is left, in the bar. Sets Claude Code's status line.", pic: "claude" },
        speakers: { name: "Clearer speakers", about: "An EasyEffects preset made for this laptop's speakers. The music pop-up switches it.", pic: "speakers" },
        x_dictation: { name: "Dictation", about: "Press Super+H and talk, and the words appear. Installs whisper-cpp, ydotool and wl-clipboard.", pic: "dictation" },
        x_typing: { name: "Let dictation type", about: "It types the words where your cursor is. Without this, it copies them for you to paste.", pic: "typing" },
        x_fan: { name: "Fan for dictation", about: "Starts this laptop's fan while you talk, before it gets hot.", pic: "fan" },
        x_glass: { name: "See-through Dolphin", about: "The file manager lets the wallpaper through a little. Installs Kvantum.", pic: "glass" },
        x_titlebars: { name: "Dotted title bars", about: "Installs KDE's Aurorae, which draws them.", pic: "titlebars" },
        x_charge: { name: "Battery charge limit", about: "Stops charging at 80%, so the battery ages slower. The switch is in the battery pop-up.", pic: "charge" },
        x_touchpad: { name: "Touchpad feel", about: "Set how hard you press and how strong the click feels, in Dot Settings.", pic: "touchpad" },
        x_speakers: { name: "Clearer speakers", about: "Installs EasyEffects, with a preset made for this laptop's speakers.", pic: "speakers" }
    })
    function what(key) { return known[key] || { name: label[key] || key, about: "" } }
    function allowed(key) { var w = known[key]; return !w || !w.needs || w.needs() }
    function word(key) { var w = what(key); if (key === "boards") return boards.length ? w.options.filter(o => boards.indexOf(o[0]) >= 0).map(o => o[1].toLowerCase()).join(", ") : "none"; if (w.typed) return val[key] || "No"; if (!w.options) return val[key] === "y" ? "Yes" : "No"; var o = w.options.find(o => o[0] === val[key]); return o ? o[1] : val[key] }
    function picture(key) { var p = what(key).pic; return !p ? "" : typeof p === "function" ? p(val[key]) : p }
    readonly property var pages: {
        var g = [
            { id: "hello", title: "Welcome" },
            { id: "style", title: "Your style", text: "Watch the picture change as you pick.", keys: ["look", "color", "wall", "mode"] },
            { id: "desktop", title: "Your desktop", text: "Point at anything to see it.", keys: ["bar", "menu", "dock", "dsearch", "glow", "gap", "power"] },
            { id: "widgets", title: "Your widgets", text: "Tick as many as you like.", keys: ["boards", "bstyle", "city", "temps"] },
            { id: "terminal", title: "Your terminal", text: "For the programs you use in it.", keys: ["term", "ff", "ghostty", "kitty"] },
            { id: "extras", title: "Extras", text: "KDE asks for your password for these, once.", keys: [] },
            { id: "apps", title: "Your apps", text: "Found on this computer.", keys: ["floorp", "chromium", "claude", "speakers"] }]
        var named = [].concat(...g.map(p => p.keys || []))
        Object.keys(val).forEach(k => { if (named.indexOf(k) < 0) g[k.startsWith("x_") ? 5 : 6].keys.push(k) })
        return g.map(p => p.keys ? Object.assign({}, p, { keys: p.keys.filter(k => val[k] !== undefined) }) : p).filter(p => !p.keys || p.keys.length > 0).concat([{ id: "review", title: "Ready?" }])
    }
    readonly property var now: pages[Math.min(page, pages.length - 1)]
    readonly property bool needsPassword: Object.keys(val).some(k => k.startsWith("x_") && val[k] === "y")
    onPageChanged: { var p = pages[page]; shown = p && p.keys ? p.keys[0] : ""; keys.forceActiveFocus() }
    function turn(n) { if (page + n >= 0 && page + n < pages.length) page += n }

    readonly property var glyphs: ({
        tick: ["......#", ".....##", "#...##.", "##.##..", ".###...", "..#...."],
        failed: ["....###....", "..#######..", ".####.####.", ".####.####.", "#####.#####", "#####.#####", "#####.#####", ".#########.", ".####.####.", "..#######..", "....###...."]
    })

    // ---- the parts ----
    component T: Text { color: app.ink; font.family: app.mono; font.pixelSize: 14; textFormat: Text.PlainText; wrapMode: Text.Wrap; lineHeight: 1.1 }
    component Glyph: Item {
        id: g
        property var rows: []
        property color tint: app.accent
        property real pitch: 14
        implicitWidth: rows.length ? rows[0].length * pitch : 0; implicitHeight: rows.length * pitch
        Repeater {
            model: g.rows.length ? g.rows.length * g.rows[0].length : 0
            Rectangle { required property int index; readonly property int n: g.rows[0].length; visible: g.rows[Math.floor(index / n)].charAt(index % n) === "#"
                x: (index % n) * g.pitch; y: Math.floor(index / n) * g.pitch; width: g.pitch * 0.8; height: width; radius: width / 2; color: g.tint; antialiasing: true }
        }
    }
    component Btn: Rectangle {
        id: b
        property string text: ""
        property bool main: false
        signal clicked()
        implicitWidth: t.implicitWidth + 36; implicitHeight: 40; radius: 7
        color: main ? (hover.hovered ? Qt.lighter(app.accent, 1.12) : app.accent) : hover.hovered ? "#2c2c2c" : "#222222"
        border.width: activeFocus ? 2 : 1; border.color: activeFocus ? "#ffffff" : main ? "transparent" : "#444444"
        activeFocusOnTab: true
        Accessible.role: Accessible.Button; Accessible.name: text; Accessible.onPressAction: clicked()
        T { id: t; anchors.centerIn: parent; text: b.text; color: b.main ? "#141414" : app.ink; font.bold: b.main }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: b.clicked() }
        Keys.onReturnPressed: clicked(); Keys.onEnterPressed: clicked(); Keys.onSpacePressed: clicked()
    }
    // a box that's ticked in dots, or empty
    component Tick: Rectangle {
        property bool on: false
        width: 22; height: 22; radius: 6; color: on ? app.accent : "transparent"; border.width: on ? 0 : 1.5; border.color: "#777777"
        Behavior on color { ColorAnimation { duration: 120 } }
        Glyph { anchors.centerIn: parent; visible: parent.on; rows: app.glyphs.tick; tint: "#141414"; pitch: 2.3 }
    }
    // one of a few words side by side
    component Chip: Rectangle {
        id: chip
        property string text: ""
        property bool on: false
        property bool can: true
        property color dot: "transparent"
        signal picked()
        implicitWidth: ct.implicitWidth + (dot.a > 0 ? 34 : 20); implicitHeight: 27; radius: 6
        color: on ? app.accent : ch.hovered && can ? "#333333" : "#1f1f1f"; border.width: 1; border.color: on ? app.accent : "#4a4a4a"
        Rectangle { visible: chip.dot.a > 0; x: 9; anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: 4.5; color: chip.on ? "#141414" : chip.dot }
        T { id: ct; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: chip.text; font.pixelSize: 12; lineHeight: 1; color: chip.on ? "#141414" : app.ink; font.bold: chip.on; wrapMode: Text.NoWrap }
        HoverHandler { id: ch; cursorShape: chip.can ? Qt.PointingHandCursor : Qt.ArrowCursor }
        TapHandler { enabled: chip.can; onTapped: chip.picked() }
    }
    // a choice: a box to tick, words or pictures or colours to pick from, or a line to type on. What it is stands under the big picture.
    component Choice: Rectangle {
        id: c
        required property string key
        readonly property var w: app.what(key)
        readonly property bool can: app.allowed(key)
        readonly property bool on: app.val[key] === "y"
        readonly property string kind: w.typed ? "typed" : !w.options ? "tick" : w.thumb ? "pictures" : key === "color" ? "colours" : "words"
        readonly property bool under: kind === "pictures" || kind === "colours" || !!w.wide || !!w.many || (kind === "words" && width < 330 && w.name.length > 8)     // below its name, not beside it
        property int at: 0              // the keyboard's place among several to tick
        function pick(v) {
            if (!w.many) { app.set(key, v); return }
            var b = app.boards.indexOf(v) >= 0 ? app.boards.filter(n => n !== v) : app.allBoards.filter(n => n === v || app.boards.indexOf(n) >= 0)
            app.set(key, b.length ? b.join(",") : "none")
        }
        function flip(by) {
            if (!can || kind === "typed") return
            if (!w.options) { app.set(key, on ? "n" : "y"); return }
            var n = w.options.length
            if (w.many) at = (at + by + n) % n
            else { var i = w.options.findIndex(o => o[0] === app.val[key]); pick(w.options[(i + by + n) % n][0]) }
        }
        width: parent ? parent.width : 0; height: under ? body.y + body.height + 10 : 43; radius: 7; opacity: can ? 1 : 0.45
        color: app.shown === key ? "#262626" : "transparent"
        border.width: activeFocus ? 2 : 0; border.color: app.accent
        activeFocusOnTab: kind !== "typed"
        onActiveFocusChanged: if (activeFocus) app.shown = key
        Accessible.role: kind === "tick" ? Accessible.CheckBox : Accessible.ComboBox; Accessible.name: w.name + (kind === "tick" ? "" : ": " + app.word(key)); Accessible.description: can ? w.about : w.needsWhat; Accessible.checked: on; Accessible.onToggleAction: flip(1); Accessible.onPressAction: flip(1)
        Keys.onSpacePressed: if (w.many && can) pick(w.options[at][0]); else flip(1)
        Keys.onLeftPressed: e => { if (w.options) flip(-1); else e.accepted = false }
        Keys.onRightPressed: e => { if (w.options) flip(1); else e.accepted = false }
        HoverHandler { cursorShape: c.can && c.kind === "tick" ? Qt.PointingHandCursor : Qt.ArrowCursor; onHoveredChanged: if (hovered) app.shown = c.key }
        TapHandler { enabled: c.kind === "tick"; onTapped: c.flip(1) }
        Tick { visible: c.kind === "tick"; x: 10; anchors.verticalCenter: parent.verticalCenter; on: c.on && c.can }
        T { x: c.kind === "tick" ? 44 : 10; y: c.under ? 10 : (parent.height - height) / 2; width: (c.kind === "tick" || c.under ? parent.width : side.active ? side.x : parent.width) - x - 8; text: c.w.name; elide: Text.ElideRight; wrapMode: Text.NoWrap; opacity: c.on || c.kind !== "tick" ? 1 : 0.75 }
        Loader { id: side; active: !c.under && c.kind !== "tick"; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } sourceComponent: c.kind === "typed" ? typed : words }
        Loader { id: body; active: c.under; x: 10; y: 35; width: c.width - 20; sourceComponent: c.kind === "pictures" ? pictures : c.kind === "colours" ? colours : words }
        Component {
            id: words
            Flow {
                spacing: 6
                Repeater {
                    model: c.w.options || []
                    Chip { required property var modelData; required property int index
                        text: modelData[1]; can: c.can; on: c.w.many ? app.boards.indexOf(modelData[0]) >= 0 : app.val[c.key] === modelData[0]
                        dot: c.key === "look" && app.looks[modelData[0]] ? app.looks[modelData[0]].accent : "transparent"
                        border.color: c.w.many && c.activeFocus && c.at === index ? "#ffffff" : on ? app.accent : "#4a4a4a"
                        onPicked: c.pick(modelData[0]) }
                }
            }
        }
        Component {
            id: colours
            Flow {
                spacing: 7
                Repeater {
                    model: c.w.options
                    Item { id: sw
                        required property var modelData
                        readonly property bool here: app.val.color === modelData[0]
                        readonly property bool match: modelData[0] === "wallpaper"
                        width: match ? mc.implicitWidth : 26; height: 27
                        Rectangle { visible: !sw.match; anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: "transparent"; border.width: 2; border.color: sw.here ? "#ffffff" : cs.hovered ? "#777777" : "transparent"
                            Rectangle { anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: sw.match ? "transparent" : sw.modelData[0] } }
                        Chip { id: mc; visible: sw.match; text: sw.modelData[1]; on: sw.here; onPicked: c.pick("wallpaper") }
                        HoverHandler { id: cs; cursorShape: Qt.PointingHandCursor }
                        TapHandler { enabled: !sw.match; onTapped: c.pick(sw.modelData[0]) }
                    }
                }
            }
        }
        Component {
            id: typed
            Rectangle {
                width: Math.min(210, c.width * 0.55); height: 29; radius: 6; color: "#0f0f0f"; border.width: 1; border.color: field.activeFocus ? app.accent : "#4a4a4a"
                TextInput {
                    id: field
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 } verticalAlignment: TextInput.AlignVCenter; clip: true; enabled: c.can; activeFocusOnTab: true
                    color: app.ink; font.family: app.mono; font.pixelSize: 13; selectionColor: app.accent; maximumLength: 60; text: app.val[c.key] || ""
                    Accessible.name: c.w.name; Accessible.description: c.w.about
                    onTextEdited: { app.set(c.key, text); cityWait.restart() }
                    onActiveFocusChanged: { if (activeFocus) app.shown = c.key; else app.askCity() }
                    onAccepted: { app.askCity(); keys.forceActiveFocus() }
                    T { visible: field.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "Like London"; font.pixelSize: 13; opacity: 0.4 }
                }
            }
        }
        Component {
            id: pictures
            Grid {
                columns: c.w.across || 3; columnSpacing: 8; rowSpacing: 6
                Repeater {
                    model: c.w.options
                    Column {
                        id: o
                        required property var modelData
                        readonly property bool here: app.val[c.key] === modelData[0]
                        readonly property bool live: here && c.key === "wall" && app.moves && desk.moving
                        width: Math.floor((Math.min(c.width, c.w.across ? 480 : 400) - 20 - (c.w.across || 3) * 8 + 8) / (c.w.across || 3)); spacing: 3
                        Rectangle {
                            width: parent.width; height: Math.round(width / 1.5); radius: 5; color: "#0c0c0c"
                            Shot { anchors { fill: parent; margins: 2 } name: c.w.thumb(o.modelData[0]); visible: !o.live; opacity: o.here || oh.hovered ? 1 : 0.6 }
                            T { visible: o.modelData[0] === "none"; anchors.centerIn: parent; text: "?"; font.family: app.dots; font.pixelSize: 26; opacity: o.here ? 0.9 : 0.5 }
                            // the one you picked moves: it's the big picture's, made small
                            ShaderEffectSource { visible: o.live; anchors { fill: parent; margins: 2 } sourceItem: o.live ? desk.dots : null; mipmap: true; smooth: true }
                            Rectangle { anchors.fill: parent; radius: 5; color: "transparent"; border.width: o.here ? 2 : 1; border.color: o.here ? app.accent : oh.hovered ? "#888888" : "#3a3a3a" }
                            Tick { visible: o.here; on: true; scale: 0.7; anchors { right: parent.right; top: parent.top; margins: 1 } }
                        }
                        T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: o.modelData[1]; font.pixelSize: 11; color: o.here ? app.accent : app.ink; font.bold: o.here; elide: Text.ElideRight; wrapMode: Text.NoWrap }
                        HoverHandler { id: oh; cursorShape: c.can ? Qt.PointingHandCursor : Qt.ArrowCursor }
                        TapHandler { enabled: c.can; onTapped: c.pick(o.modelData[0]) }
                    }
                }
            }
        }
    }

    Item { id: keys; focus: true
        Keys.onPressed: e => {
            if (app.phase !== "choose") return
            if (e.key === Qt.Key_Right || e.key === Qt.Key_PageDown) app.turn(1); else if (e.key === Qt.Key_Left || e.key === Qt.Key_PageUp) app.turn(-1)
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (app.now.id === "review") app.go(); else app.turn(1) }
        } }
    Shortcut { sequence: "Escape"; enabled: app.phase !== "working"; onActivated: app.close() }

    // a picture from pictures/, in the accent colour (the pictures themselves are orange)
    component Shot: Item {
        id: shot
        property string name: ""
        property string kind: ".jpg"
        property real keepFrom: 2       // the part across that keeps its own colours
        property real keepTo: 2
        readonly property bool paint: String(app.accent) !== "#f3531a" && GraphicsInfo.api !== GraphicsInfo.Software && im.status === Image.Ready
        Image { id: im; anchors.fill: parent; visible: !shot.paint; source: shot.name ? "pictures/" + shot.name + shot.kind : ""; mipmap: true }
        ShaderEffect {
            anchors.fill: parent; visible: shot.paint
            property var source: shot.paint ? im : null
            property color accent: app.accent
            property real keepFrom: shot.keepFrom
            property real keepTo: shot.keepTo
            fragmentShader: "tint.frag.qsb"
        }
    }
    // one part of the desktop, placed on a screen drawn at k of its size
    component Part: Shot {
        id: part
        required property real k
        property bool lookedAt: false
        property bool there: true
        property var at: [0, 0, 0, 0]
        kind: ".png"; x: at[0] * k; y: at[1] * k; width: at[2] * k; height: at[3] * k
        opacity: there ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } }
        Rectangle { anchors { fill: parent; margins: -3 } radius: 5; color: "transparent"; border.width: 2; border.color: app.accent; visible: part.lookedAt }
    }
    // the desktop, put together from the parts you picked, on a 1440 x 960 screen
    component Desk: Item {
        id: desk
        property string look: ""        // the part being looked at, which gets an outline
        property string windows: ""     // "one" (dark or light), "two" (tiled, with your gaps) or none
        readonly property real k: width / 1440
        readonly property alias dots: live
        readonly property bool moving: live.status === Loader.Ready && live.opacity === 1
        property bool run: true
        readonly property var spots: Place.place(app.boards, 1440, 960)
        // by the sun: day and night take turns
        property bool day: false
        Timer { interval: 2200; repeat: true; running: desk.windows !== "" && app.val.mode === "sun"; onTriggered: desk.day = !desk.day }
        readonly property bool light: app.val.mode === "light" || (app.val.mode === "sun" && day)
        // the moving wallpaper itself, over a picture of it for computers that can't draw it
        Shot { anchors.fill: parent; name: app.moves ? "pat-" + (app.val.wall === "jet" ? "blackhole" : app.val.wall || "blackhole") : "" }
        Loader { id: live; anchors.fill: parent; opacity: 0; source: "../wallpapers/plugin/framework.dots.wallpaper/contents/ui/Dots.qml"
            onLoaded: {
                item.fps = Qt.binding(() => app.val.power === "pc" ? 60 : 20); item.running = Qt.binding(() => desk.run); item.settle = 0
                item.accent = Qt.binding(() => app.accent); item.hotColor = Qt.binding(() => Qt.tint(app.accent, "#61ffffff"))
                item.pattern = Qt.binding(() => app.moves && app.val.wall ? app.val.wall : "blackhole"); item.music = Qt.binding(() => app.val.wall === "dive"); fadeIn.start()
            }
            SequentialAnimation { id: fadeIn; PauseAnimation { duration: 900 } NumberAnimation { target: live; property: "opacity"; to: 1; duration: 500 } } }
        Rectangle { anchors.fill: parent; color: "#2b2b2b"; opacity: app.val.wall === "none" ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } }
            T { x: parent.width * 0.5 - width / 2; y: parent.height * 0.76; text: "your wallpaper"; font.family: app.dots; font.pixelSize: 26; opacity: 0.3 } }
        Shot { anchors.fill: parent; name: "bare-still"; opacity: app.val.wall === "still" ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } } }
        Repeater { model: app.allBoards
            Part { required property string modelData; k: desk.k; there: app.boards.indexOf(modelData) >= 0 && desk.windows !== "two"; at: desk.spots[modelData] || [0, 0, 0, 0]
                name: "w-" + modelData + "-" + (["bare", "paper", "round"].indexOf(app.val.bstyle) >= 0 ? app.val.bstyle : "card") } }
        Part { k: desk.k; lookedAt: desk.look === "dock"; name: "dock"; there: app.has("dock") && desk.windows !== "two"; at: [560, 880, 320, 80]; keepFrom: 0.31; keepTo: 0.5 }
        Part { k: desk.k; lookedAt: desk.look === "bar"; name: "bar"; there: app.has("bar"); at: [0, 0, 1440, 35] }
        readonly property real gap: Number(app.val.gap) || 0
        readonly property real under: app.has("bar") ? 35 : 0
        Repeater { model: ["files", "notes"]
            Part { required property string modelData; required property int index; k: desk.k
                name: "win-" + modelData + "-" + (desk.light ? "light" : "dark"); there: desk.windows === "two" || (desk.windows === "one" && index === 0)
                at: desk.windows === "two" ? [desk.gap + index * (1440 - desk.gap) / 2, desk.under + desk.gap, (1440 - 3 * desk.gap) / 2, 960 - desk.under - 2 * desk.gap] : [800, 150, 560, 640] } }
    }

    // ---- on the left: the picture, and under it what it is ----
    Rectangle {
        id: frame
        // the picture is always 3:2, beside the choices or above them, whichever makes it bigger
        readonly property real wideBeside: Math.min(app.width - 72 - Math.max(300, app.width * 0.28), room * 1.5)
        readonly property real wideAbove: Math.min(app.width - 48, (room - 24 - 490) * 1.5)
        readonly property bool above: wideAbove > wideBeside
        readonly property real room: app.height - 104 - 96          // for the picture, with the buttons and the words under it taken off
        x: above ? Math.round((app.width - width) / 2) : 24; y: 24
        width: Math.round(Math.max(wideAbove, wideBeside))
        height: Math.round(width / 1.5) + 96; radius: 8; color: "#1d1d1d"; border.width: 1; border.color: "#333333"
        readonly property string key: app.phase === "choose" ? app.shown : ""
        readonly property string pic: key ? app.picture(key) : ""
        Item {
            id: view
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
            height: parent.height - 96; clip: true
            // the last picture stays under the new one while it fades in
            property string under: ""
            property string over: ""
            readonly property string pic: frame.pic
            onPicChanged: { under = over; over = pic; fade.restart() }
            property real mix: 1
            NumberAnimation { id: fade; target: view; property: "mix"; from: 0; to: 1; duration: 200; onFinished: view.under = view.over }
            component Pic: Shot { anchors.fill: parent; visible: name !== "" }
            Desk { id: desk; anchors.fill: parent; look: ["bar", "dock"].indexOf(frame.key) >= 0 ? frame.key : ""; windows: frame.key === "mode" ? "one" : frame.key === "gap" ? "two" : ""
                run: app.phase !== "working" && app.phase !== "failed" && app.moves && (app.now.id === "style" || view.pic === "") }
            Pic { name: view.under; opacity: view.over === "" ? 1 - view.mix : 1 }
            Pic { name: view.over; opacity: view.mix }
            // off: the picture steps back
            Rectangle { anchors.fill: parent; color: "#0c0c0c"; opacity: frame.pic !== "" && frame.key !== "glow" && !app.what(frame.key).options && (app.val[frame.key] === "n" || !app.allowed(frame.key)) ? 0.7 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
            Rectangle { anchors.fill: parent; color: "#0c0c0c"; visible: app.phase === "working" || app.phase === "failed"
                Glyph { anchors.centerIn: parent; visible: app.phase === "failed"; rows: app.glyphs.failed } }
        // while it works: a black hole of dots that fills up
        Canvas {
            id: hole
            anchors.fill: parent; visible: app.phase === "working"
            property real turn: 0
            property real fill: app.percent / 100
            Behavior on fill { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
            NumberAnimation on turn { running: hole.visible; from: 0; to: Math.PI * 2; duration: 9000; loops: Animation.Infinite }
            onTurnChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"), cx = width / 2, cy = height / 2, r0 = Math.min(width, height) * 0.17; c.reset()
                for (var ring = 0; ring < 9; ring++) {
                    var r = r0 + ring * r0 * 0.2, n = Math.floor(r * 2 * Math.PI / 13), a0 = turn * (1.6 - ring * 0.14)
                    for (var i = 0; i < n; i++) {
                        var t = i / n, a = t * 2 * Math.PI - Math.PI / 2, lit = t <= fill, wave = 0.5 + 0.5 * Math.sin(a * 2 - a0 * 2 + ring * 0.7)
                        c.globalAlpha = lit ? 0.35 + 0.65 * wave : 0.14; c.fillStyle = lit ? "#f3531a" : "#888888"
                        c.beginPath(); c.arc(cx + Math.cos(a) * r, cy + Math.sin(a) * r, lit ? 2.4 + 1.6 * wave : 2.2, 0, 6.2832); c.fill()
                    }
                }
                c.globalAlpha = 1; c.fillStyle = "#e8e8e8"; c.font = Math.round(r0 * 0.55) + "px '" + app.dots + "'"; c.textAlign = "center"; c.textBaseline = "middle"; c.fillText(Math.round(fill * 100) + "%", cx, cy)
            }
        }
        }
        Rectangle { y: view.height + 1; width: parent.width; height: 1; color: "#333333" }
        Column {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 18; rightMargin: 18 }
            height: 82; spacing: 5
            readonly property var words: app.phase === "working" ? [app.step || "Starting", "Closing this window doesn't stop it."]
                : app.phase === "done" ? ["Your desktop, in dots", "Reopen any apps that are open to see the new look in them."]
                : app.phase === "failed" ? ["Your settings are safe", "They were saved before anything changed."]
                : frame.key ? [app.what(frame.key).name, app.allowed(frame.key) ? app.what(frame.key).about : app.what(frame.key).needsWhat]
                : app.now.id === "review" ? ["What you'll get", "Your settings are saved first, and one command undoes it all."]
                : ["Your desktop, in dots", "Icons, windows, a bar, widgets, and a wallpaper that moves."]
            T { width: parent.width; font.family: app.dots; font.pixelSize: 22; lineHeight: 1; text: parent.words[0]; elide: Text.ElideRight; wrapMode: Text.NoWrap }
            T { width: parent.width; font.pixelSize: 13; opacity: 0.75; text: parent.words[1]; maximumLineCount: 2; elide: Text.ElideRight }
        }
    }

    // ---- the words and choices, on the right ----
    Item {
        id: right
        x: frame.above ? 24 : frame.x + frame.width + 24; width: app.width - x - 24
        anchors { top: frame.above ? frame.bottom : frame.top; topMargin: frame.above ? 24 : 0; bottom: foot.top; bottomMargin: 16 }
        Column {
            id: head
            width: parent.width; spacing: 8
            T { width: parent.width; lineHeight: 1; font.family: app.dots; font.pixelSize: 34
                text: ({ working: "Installing", done: "All done", failed: "It stopped" })[app.phase] || app.now.title }
            T { width: parent.width; opacity: 0.8; visible: text !== ""
                text: app.phase === "working" ? "This takes about a minute." : (app.phase === "done" || app.phase === "failed") && app.info.pretend === "y" ? (app.phase === "done" ? "This is where a real install ends." : "This is what a failed install looks like.") + " It was only a test run, so nothing on your computer changed."
                    : app.phase === "done" ? "Your desktop is made of dots now."
                    : app.phase === "failed" ? "Something went wrong partway. The last lines below say what. You can run the installer again, or undo everything with:"
                    : app.now.id === "hello" ? "Dotware is a dot-matrix look for KDE Plasma."
                    : app.now.id === "review" ? (app.needsPassword ? "This is what you picked. KDE asks for your password for the extras." : "This is what you picked.") : app.now.text }
        }
        Flickable {
            id: list
            anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 18; bottom: parent.bottom }
            contentHeight: col.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            contentY: app.phase === "working" ? Math.max(0, contentHeight - height) : 0
            Column {
                id: col
                width: list.width - (list.contentHeight > list.height ? 12 : 0); spacing: app.now.keys && app.phase === "choose" ? 2 : 10
                // hello
                Repeater {
                    model: app.phase === "choose" && app.now.id === "hello" ? [
                        ["Your settings are saved first", "One command puts everything back the way it was."],
                        ["You choose what goes in", "The next pages show each part. Nothing changes until you press Install."],
                        ["No need to log out", "It takes about a minute, and your apps stay open."]] : []
                    Row {
                        id: point
                        required property var modelData
                        spacing: 14; bottomPadding: 8
                        Glyph { pitch: 5; y: 5; rows: [".#.", "###", ".#."] }
                        Column { width: col.width - 32; spacing: 3
                            T { width: parent.width; text: point.modelData[0]; font.bold: true }
                            T { width: parent.width; text: point.modelData[1]; font.pixelSize: 13; opacity: 0.7 } }
                    }
                }
                // a page of choices
                Repeater { model: app.phase === "choose" && app.now.keys ? app.now.keys : []; Choice { required property string modelData; key: modelData } }
                // the summary: a line or two for each page
                Repeater {
                    model: app.phase === "choose" && app.now.id === "review" ? app.pages.filter(p => p.keys).concat([{ title: "Left out" }]) : []
                    Column {
                        id: sum
                        required property var modelData
                        readonly property bool out: !modelData.keys
                        readonly property var some: Object.keys(app.val).filter(k => ["temps", "power"].indexOf(k) >= 0 || (k === "look" && app.val.look === "none") || (k === "gap" && app.val.gap === "0") || (k === "menu" && !app.allowed(k)) ? false : out ? !app.allowed(k) || app.word(k) === "No" : modelData.keys.indexOf(k) >= 0 && app.allowed(k) && app.word(k) !== "No")
                        width: col.width; spacing: 2; visible: some.length > 0; opacity: out ? 0.55 : 1
                        T { text: sum.modelData.title; font.bold: true; font.pixelSize: 13; color: sum.out ? app.ink : app.accent }
                        T { width: parent.width; font.pixelSize: 12; text: sum.some.map(k => app.what(k).name + (!sum.out && app.what(k).options || app.what(k).typed ? " (" + (app.what(k).typed ? app.word(k) : app.word(k).toLowerCase()) + ")" : "")).join(", ") }
                    }
                }
                // done
                T { visible: app.phase === "done" && app.info.pretend !== "y"; width: parent.width; font.pixelSize: 13; opacity: 0.8; text: "Dot Settings, in the app menu, has all the switches." + (app.val.bar === "y" || app.val.dock === "y" ? "\n\nTo remove your old panel: right-click it, choose Show Panel Configuration, then Remove." : "") + "\n\nTo undo everything, run this in a terminal:" }
                Rectangle { visible: (app.phase === "done" || app.phase === "failed") && app.info.pretend !== "y"; width: parent.width; height: undo.height + 20; radius: 6; color: "#0c0c0c"; border.width: 1; border.color: "#333333"
                    TextEdit { id: undo; x: 12; y: 10; width: parent.width - 24; readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap; color: app.ink; selectionColor: app.accent; font.family: app.mono; font.pixelSize: 12; text: "bash ~/.local/share/framework-dots/uninstall.sh" } }
                // what the script says
                T { visible: app.phase !== "choose" && app.log !== ""; width: parent.width; topPadding: app.phase === "working" ? 0 : 8; font.pixelSize: 12; opacity: 0.6; text: app.phase === "failed" ? app.log.split("\n").slice(-8).join("\n") : app.phase === "working" ? app.log.replace(/^FDX.*\n/gm, "") : app.notes() }
            }
        }
        Rectangle { visible: list.contentHeight > list.height; anchors { right: parent.right; rightMargin: 0 } width: 4; radius: 2; color: "#555555"; y: list.y + list.visibleArea.yPosition * list.height; height: list.visibleArea.heightRatio * list.height }
    }

    // a test run (try.sh) says so the whole time
    Rectangle { visible: app.info.pretend === "y"; x: app.phase === "choose" ? 48 + app.pages.length * 20 : 24; anchors { bottom: parent.bottom; bottomMargin: 30 } width: pt.implicitWidth + 28; height: 28; radius: 14; color: "transparent"; border.width: 1; border.color: "#666666"
        T { id: pt; anchors.centerIn: parent; text: "Test run: nothing changes"; font.pixelSize: 12 } }

    // ---- the buttons ----
    Item {
        id: foot
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 24; topMargin: 0 }
        height: 40
        Row {
            visible: app.phase === "choose"; spacing: 9; anchors.verticalCenter: parent.verticalCenter
            Accessible.name: "Page " + (app.page + 1) + " of " + app.pages.length
            Repeater { model: app.pages.length
                Rectangle { required property int index; width: 11; height: 11; radius: 5.5; color: index === app.page ? app.accent : index < app.page ? Qt.darker(app.accent, 1.9) : "#3a3a3a"
                    TapHandler { onTapped: app.page = parent.index } } }
        }
        Row {
            anchors.right: parent.right; spacing: 10
            Btn { visible: app.phase === "choose" && app.page === 0; text: "Use the suggested setup"; onClicked: app.page = app.pages.length - 1 }
            Btn { visible: app.phase === "choose" && app.page > 0; text: "Back"; onClicked: app.turn(-1) }
            Btn { visible: app.phase === "choose"; main: true; text: app.now.id === "review" ? "Install" : app.page === 0 ? "Choose" : "Next"; onClicked: app.now.id === "review" ? app.go() : app.turn(1) }
            Btn { visible: app.phase === "done" && app.info.fresh !== "y" && app.info.pretend !== "y"; text: "Take the tour"; onClicked: app.leave("tour") }
            Btn { visible: app.phase === "done" || app.phase === "failed"; main: true; text: app.phase === "done" && app.info.fresh === "y" ? "Show me round" : "Close"; onClicked: app.leave(app.phase === "done" && app.info.fresh === "y" ? "tour" : "close") }
        }
    }
}
