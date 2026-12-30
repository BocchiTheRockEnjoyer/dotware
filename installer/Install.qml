// The installer's window, and the uninstaller's. install.sh and uninstall.sh open it when they can (otherwise they ask in the
// terminal) and do all the work themselves; this only shows the choices and writes down the answers. They talk through files:
//   choices   from the script: "key<TAB>value<TAB>label" for each choice this computer has, and "info...", "check" (what
//             could get in the way: ok, warn or stop), "news" (what's new, for an update), "app" (one in your menu) and "key" (a shortcut) lines
//   ask       from here: the city being typed; install.sh answers in "place" with where that is (city.sh)
//   answer    from here: "go key=value ...", and after it's done "tour", "close" or "undo". Closing the window first means no
//   log, step from install.sh: what it says, and "percent<TAB>what it's doing" ("done" and "failed" end it)
//   setup     from install.sh: the command that installs the same setup on another computer
// It needs only Qt itself, as nothing of the theme is installed yet.
import QtQuick
import QtQuick.Window
import "place.js" as Place

Window {
    id: app
    title: removing ? "Remove Dotware" : updating ? "Update Dotware" : "Install Dotware"
    width: 1100; height: 630
    minimumWidth: 720; minimumHeight: 560
    visible: false       // until it has its name, below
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
    property var checks: []             // [state, what, what it means]
    property var news: []
    property var apps: []               // [short name, name, picture, "y" if it's one many people pin]
    property var shorts: []             // [keys, what for, the part it needs, what has them now]
    property bool moreApps: false
    readonly property bool blocked: checks.some(c => c[0] === "stop")
    // "CachyOS Linux" is "CachyOS" under its little picture, and a long name is its first word
    readonly property string osShort: { var n = (info.osname || "Your system").replace(/ (GNU\/)?Linux$/, ""); return n.length > 10 && info.osname ? n.split(" ")[0] : n }
    readonly property bool updating: info.fresh === "n" && !removing
    property bool undoing: false        // an undo right after installing
    property bool sure: false           // asked once already
    readonly property bool removing: info.remove === "y" || undoing
    readonly property bool pretend: info.pretend === "y"
    property string setup: ""
    property bool copied: false
    onPhaseChanged: if (phase === "done" && !removing) get("setup", t => { setup = t.trim() })

    // ---- the files ----
    function get(name, cb) { var x = new XMLHttpRequest(); x.onreadystatechange = () => { if (x.readyState === XMLHttpRequest.DONE) cb(x.responseText || "") }; x.open("GET", "file://" + dir + "/" + name); x.send() }
    // (not the synchronous kind: Qt leaves the file empty then)
    function put(name, text, then) { var x = new XMLHttpRequest(); x.onreadystatechange = () => { if (x.readyState === XMLHttpRequest.DONE && then) then() }; x.open("PUT", "file://" + dir + "/" + name); x.send(text + "\n") }
    Component.onCompleted: {
        Qt.application.domain = "install.dots.framework"; Qt.application.name = "Dotware"      // Wayland's name for it, which gives it its icon (common.sh)
        visible = true
        get("choices", t => {
            var v = {}, l = {}, i = {}, c = [], n = [], a = [], s = []
            t.split("\n").forEach(r => { var p = r.split("\t"); if (p.length < 2) return; if (p[0] === "check") c.push(p.slice(1)); else if (p[0] === "news") n.push(p[1]); else if (p[0] === "app") a.push(p.slice(1)); else if (p[0] === "key") s.push(p.slice(1)); else if (p[0].startsWith("info.")) i[p[0].slice(5)] = p[1]; else { v[p[0]] = p[1]; l[p[0]] = p[2] || p[0] } })
            barWant = v.bar || "n"; edgeWant = v.barat || "top"; info = i; label = l; settle(v); val = v; checks = c; news = n; apps = a; shorts = s; if (i.remove !== "y") readLooks()
            put("open", "yes")
        })
    }
    // The new bar can't go where a panel you're keeping is: it takes the other edge, or stays off if both are taken.
    // What you asked for is remembered, for when there's room (install.sh does the same: settle_bar)
    property string barWant: "y"
    property string edgeWant: "top"
    function ownWall(w) { return ["none", "video", "web", "scene"].indexOf(w) >= 0 }      // yours, so it has colours to match
    function settle(c) {
        var s = c.screen || "1", off = c.oldpanel === undefined ? [] : c.oldpanel.split(",").filter(e => panelAt(e, s)), other = edgeWant === "top" ? "bottom" : "top"
        var free = e => off.indexOf(e) >= 0 || !panelAt(e, s)
        if (c.bar !== undefined) { c.barat = free(edgeWant) || !free(other) ? edgeWant : other; c.bar = free(c.barat) ? barWant : "n" }
        if (c.oldpanel === undefined) return
        if (c.bar === "n" && !allPanels.some(p => p.screen === s && off.indexOf(p.edge) < 0)) off = []       // without the bar, something has to stay
        c.oldpanel = off.join(",") || "none"
    }
    function set(key, v) {
        var c = Object.assign({}, val); c[key] = v
        if (key === "bar") barWant = v
        if (key === "barat") edgeWant = v
        if (key === "oldpanel" && v !== "none" && full && val.bar === "n") barWant = "y"
        settle(c)
        if (key === "look" && looks[v]) {       // a look is these three, and some smaller settings install.sh knows
            var l = looks[v]; c.color = l.accent; c.wall = l["wp.Pattern"]; c.speed = l["wp.Speed"]; c.bright = l["wp.Brightness"]; c.hear = l["wp.HearMusic"] === "off" ? "n" : "y"; if (l.glow === "off") c.glow = "n"
        } else if (["color", "wall", "speed", "bright", "hear"].indexOf(key) >= 0) c.look = "none"
        if (key === "glow" && v === "y" && c.gap === "0") c.gap = "10"                  // so it has room
        if (!ownWall(c.wall) && c.color === "wallpaper") c.color = "#f3531a"           // only a picture of your own has colours to match
        val = c; shown = key
    }
    // taking it straight off again: the same window, working backwards
    function undo() { undoing = true; sure = false; log = ""; percent = 0; step = "Starting"; put("log", "", () => put("step", "0\tStarting", () => put("answer", "undo", () => { phase = "working" }))) }
    function go() { if (blocked) return; phase = "working"; put("answer", "go " + Object.keys(val).map(k => k + "=" + (k === "city" ? encodeURIComponent(val[k]) : val[k])).join(" ")) }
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
    function notes() { return log.split("\n").filter(l => /^(Added|Kept|Skipping|Left your|Couldn't|The extras weren't|The packages didn't|Not available from|Dictation also needs|Restart the computer|EasyEffects isn't|The bar and dock may|The taskbar took|Alt\+Space|Claude Code now|Took|Put your|These packages|Nothing had been|The udev rules|.*(title bar))/.test(l)).join("\n") }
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
    readonly property var parts: (val.inbar !== undefined ? val.inbar : info.inbar !== undefined ? info.inbar : "shortcuts,meters,music,timer,claude,battery").split(",")
    readonly property bool weather: has("bar") || boards.indexOf("weather") >= 0
    readonly property var anims: (val.anims || "none").split(",")
    readonly property var own: (val.own || "none").split(",")
    readonly property var screens: (info.screens || "").split("|")
    // where things go, as layout.js decides it: the dock is on the left when something has the bottom already
    readonly property bool barLow: val.barat !== undefined ? val.barat === "bottom" : info.barbottom === "1"
    // the panels you have now, as install.sh found them, and those on the screen that's being set up
    readonly property var allPanels: (info.panels || "").split(";").filter(p => p).map(p => { var a = p.split("/")
        return { screen: a[0], edge: a[1], thick: Number(a[2]), reach: Number(a[3]), align: a[4], offset: Number(a[5]), floats: a[6] === "1", w: Number(a[7]), h: Number(a[8]),
                 bits: (a[9] || "").split("_").filter(b => b).map(b => { var c = b.slice(1).split("-").map(Number); return { text: b[0] === "t", at: c[0], size: c[1], many: c[2] } }) } })
    readonly property var panels: allPanels.filter(p => p.screen === (val.screen || "1"))
    function panelAt(e, screen) { return allPanels.some(p => p.edge === e && p.screen === screen) }
    readonly property var going: (val.oldpanel || "none").split(",")        // the edges whose panels are coming off
    function edgeTaken(e) { return going.indexOf(e) < 0 && panels.some(p => p.edge === e) }
    readonly property var edges: ["top", "bottom", "left", "right"].filter(e => panels.some(p => p.edge === e))
    function panelName(e) { var here = panels.filter(p => p.edge === e), up = e === "left" || e === "right"
        return { top: "Top", bottom: "Bottom", left: "Left", right: "Right" }[e] + (here.length > 1 ? " (" + here.length + ")" : here[0].reach < 0.7 * (up ? here[0].h : here[0].w) ? " dock" : " bar") }
    readonly property bool full: panelAt("top", val.screen || "1") && panelAt("bottom", val.screen || "1")
    readonly property string takeOff: "Take off my old panel" + (panels.length > 1 ? "s" : "")
    readonly property string fullUp: "You have panels at the top and the bottom already. Take one off below to make room for it."
    readonly property string noRoom: edgeTaken("top") ? "top" : edgeTaken("bottom") ? "bottom" : ""
    readonly property string dockSide: val.dock === undefined ? info.dockat || "bottom" : ["bottom", "left", "right"].filter(e => !edgeTaken(e) && !(e === "bottom" && barLow && has("bar")))[0] || "left"
    readonly property real big: ({ smaller: 0.8, large: 1.2, larger: 1.4 })[val.size] || 1
    readonly property bool moves: ["still", "none"].indexOf(val.wall) < 0
    readonly property var known: ({
        bar: { name: "Bar", about: "The app menu, workspaces, music, clock, battery and Wi-Fi. Your own panels stay" + (info.others === "1" ? ", unless you say otherwise below." : "."),
               needs: () => !(edgeTaken("top") && edgeTaken("bottom")), needsWhat: fullUp },
        barat: { name: "Where the bar goes", about: noRoom ? "Your old panel is at the " + noRoom + ". To put the bar there, take it off below." : val.barat === "bottom" ? "Along the bottom, like Windows and KDE's own. The dock goes on the " + dockSide + "." : "Along the top, like a Mac.", off: v => edgeTaken(v), options: [["top", "Top"], ["bottom", "Bottom"]], needs: () => val.bar === "y", needsWhat: edgeTaken("top") && edgeTaken("bottom") ? fullUp : "This is for the bar." },
        screen: { name: "Screen", about: "Where the new bar, dock and widgets go. The wallpaper is on all of them.", options: screens.map((n, i) => [String(i + 1), n]), needs: () => val.bar === "y" || val.dock === "y" || (val.boards || "none") !== "none", needsWhat: "This is for the bar, dock and widgets." },
        own: { name: "Keep my own", many: true, about: own[0] === "none" ? "Tick any you'd rather keep. Otherwise you get dotted icons, a dotted pointer and the Space Mono font." : "Stays as you have it, now and when you update.", options: [["icons", "Icons"], ["fonts", "Fonts"], ["pointer", "Pointer"]] },
        size: { name: "Size", about: ({ smaller: "Everything on screen a fifth smaller, so more fits: the bar, widgets, pop-ups and your apps.", normal: "Everything as big as it is now.", large: "Everything on screen a fifth bigger: the bar, widgets, pop-ups and your apps.", larger: "Everything on screen two fifths bigger: the bar, widgets, pop-ups and your apps." })[val.size] || "", options: [["smaller", "Smaller"], ["normal", "Normal"], ["large", "Large"], ["larger", "Larger"]] },
        speed: { name: "Speed", about: "How fast it moves.", options: [["50", "Slow"], ["100", "Normal"], ["150", "Fast"]], needs: () => moves, needsWhat: "This is for the wallpapers that move." },
        bright: { name: "Brightness", about: "Dimmer is easier on the eyes at night, and makes the widgets stand out.", options: [["70", "Dim"], ["100", "Normal"], ["140", "Bright"]], needs: () => moves, needsWhat: "This is for the wallpapers that move." },
        lyrics: { name: "Song lyrics", about: "The words of the song that's playing, in dots, in time with it. They come from lrclib.net.", needs: () => moves, needsWhat: "This is for the wallpapers that move." },
        hear: { name: "Moves to your music", about: "Reacts to the beat of what's playing. It only listens to the sound going to your speakers, on this computer.", needs: () => moves, needsWhat: "This is for the wallpapers that move." },
        anims: { name: "Window animations", many: true, about: "Windows come and go in dots. Untick one to have KDE's own instead.", options: [["dissolve", "Open and close"], ["minimize", "Minimise"], ["maximize", "Maximise"], ["desktops", "Switch workspace"]] },
        oldwidgets: { name: "Take off my old widgets", about: (info.oldwidgets === "1" ? "The widget" : "The " + info.oldwidgets + " widgets") + " on your desktop now, for a clean start. Untick this to keep " + (info.oldwidgets === "1" ? "it" : "them") + ". Uninstalling puts " + (info.oldwidgets === "1" ? "it" : "them") + " back." },
        inbar: { name: "In the bar", many: true, about: "The app menu, workspaces, clock, bell and Wi-Fi are always there." + (parts.indexOf("battery") < 0 ? " KDE's own battery icon stays in the tray." : ""),
                 options: [["shortcuts", "Shortcuts"], ["meters", "CPU and memory"], ["music", "Music"], ["timer", "Focus timer"], ["claude", "AI usage"], ["battery", "Battery"]], needs: () => val.bar === "y", needsWhat: "This is in the bar." },
        oldpanel: { name: takeOff, many: edges.length > 1, yes: edges.length === 1 ? edges[0] : undefined, no: "none", options: edges.length > 1 ? edges.map(e => [e, panelName(e)]) : undefined, hide: () => !edges.length,
                    about: edges.length > 1 ? (going[0] === "none" ? "They all stay. Tick any you don't want; uninstalling puts them back just as they are." : "The ones you ticked come off. Uninstalling puts them back just as they are.")
                        : panels.length > 1 ? "The panels you have now, on the screen the bar goes on. Uninstalling puts them back just as they are." : "The panel you have now, on the screen the bar goes on. Uninstalling puts it back just as it is.",
                    off: e => !has("bar") && !full && going.indexOf(e) < 0 && going.filter(g => g !== "none").length + 1 >= edges.length, needs: () => has("bar") || full || edges.length > 1, needsWhat: "Without the bar, you'd have no clock or tray left." },
        rules: { name: "Take out the system rules too", about: "They let dictation type and set the charge limit, the fan and the touchpad. KDE asks for your password." },
        dock: { name: "Dock", about: "Your apps " + (dockSide !== "bottom" ? "on the " + dockSide + " of the screen, as the bottom is taken." : "at the bottom of the screen.") + " The nine dots open the app launcher and Dot Search." },
        dockapps: { name: "Apps in the dock", many: true, ordered: true, more: !moreApps && apps.some(a => !shownApp(a)), options: apps.filter(a => moreApps || shownApp(a)).map(a => [a[0], a[1]]), about: "In the order you tick them. You can drag them about, or pin more, any time.",
                    off: v => dockApps.length >= 16 && dockApps.indexOf(v) < 0, needs: () => val.dock === "y", needsWhat: "This is in the dock." },
        look: { name: "Start from a look", wide: true, about: ({ Dotware: "Orange dots and the black hole.", Phosphor: "Green, like an old screen, over drifting dunes.", Quiet: "White, slow and dim, without the glow.", Tide: "Blue, with a slow swirl." })[val.look] || "Your own mix. Pick one to start over from it.",
                options: [["Dotware", "Dotware"], ["Phosphor", "Phosphor"], ["Quiet", "Quiet"], ["Tide", "Tide"]] },
        mode: { name: "Windows", wide: true, about: ({ dark: "Dark windows.", light: "Light grey windows. The desktop, bar and widgets stay dark.", sun: "Light windows by day and dark ones after sunset, by your city's sun.", times: "Light windows from " + timeText(val.day) + " and dark ones from " + timeText(val.night) + "." })[val.mode] || "",
                options: info.autosun === "0" ? [["dark", "Dark"], ["light", "Light"]] : [["dark", "Dark"], ["light", "Light"], ["sun", "By the sun"], ["times", "Set times"]] },
        day: { name: "Light from", time: true, about: "When the windows turn light. The desktop, bar and widgets stay dark.", hide: () => val.mode !== "times" },
        night: { name: "Dark from", time: true, about: "When the windows turn dark.", hide: () => val.mode !== "times" },
        color: { name: "Accent colour", about: val.color === "wallpaper" ? "Takes the main colour of your wallpaper, and follows when you change it." : "For the icons, widgets, windows, wallpaper and terminal.",
                 options: [["#f3531a", "Orange"], ["#ff3b3b", "Red"], ["#ff4fa3", "Pink"], ["#a970ff", "Purple"], ["#4c8dff", "Blue"], ["#22d3ee", "Cyan"], ["#39d353", "Green"], ["#39ff14", "Lime"], ["#ffd60a", "Yellow"], ["#f2f2f2", "White"]].concat(ownWall(val.wall) ? [["wallpaper", "Match my wallpaper"]] : []) },
        wall: { name: "Wallpaper", about: ({ blackhole: "A black hole that slowly turns.", swirl: "A slow swirl of dots.", dunes: "Dunes that drift, faster with your music.", dive: "Dives into the black hole's disc while music plays.", life: "The Game of Life: dots that live, spread and die.",
                    rain: "Rain that falls on wet ground and leaves ripples.", stars: "A slow drift through the stars.", waves: "Ocean waves rolling in under a low sun.", houses: "Old brick houses, where the windows light up at dusk.", riverwalk: "A city across a river, with the sun and moon in the water.",
                    reef: "Fish among kelp and corals.", deepsea: "Jellyfish and anglerfish, deep down in the dark.", lake: "A camp by a lake, in the season and weather you're having.", train: "A seat by the window on a long train ride.",
                    still: "The black hole as a still picture, which uses no power.", none: "Your own wallpaper stays.", video: "Your own video stays.", web: "Your web page stays.", scene: "Your scene stays." })[val.wall] + (moves ? " Shows song lyrics, and pauses behind windows." : ""),
                options: [["blackhole", "Black hole"], ["swirl", "Swirl"], ["dunes", "Dunes"], ["dive", "Dive"], ["life", "Life"], ["rain", "Rain"], ["stars", "Starfield"], ["waves", "Ocean waves"], ["houses", "Brick houses"], ["riverwalk", "Riverwalk"], ["reef", "Reef"], ["deepsea", "Deep sea"], ["lake", "Lake camp"], ["train", "Train window"], ["still", "Still"], ["none", "Keep mine"]], across: 4,
                thumb: v => v === "none" ? "" : v === "still" ? "bare-still" : "pat-" + v },
        menu: { name: "App menu", wide: true, about: ({ rail: "Favorites and recent apps, with the categories down the side.", search: "A big search box first, with your favorites under it.", index: "Every app from A to Z.", lists: "Favorites beside all your apps.", small: "Just a search box and your favorites.", kde: "KDE's own menu, with dotted icons." })[val.menu] || "",
                options: [["rail", "Rail"], ["search", "Search"], ["index", "A to Z"], ["lists", "Lists"], ["small", "Small"], ["kde", "KDE"]], pic: v => ["rail", "search", "index", "lists", "small", "kde"].indexOf(v) >= 0 ? "menu-" + v : "",
                needs: () => has("bar"), needsWhat: "This is in the bar." },
        gap: { name: "Gaps", about: "Space around windows you tile with Super+arrows." + (val.glow === "y" && val.gap === "0" ? " The glow needs some room to show." : ""), options: [["0", "None"], ["6", "6"], ["10", "10"], ["16", "16"]] },
        power: { name: "Smoothness", about: ({ laptop: "Easy on the battery: 20 frames a second, and the wallpaper stops on battery.", pc: "Smoothest: 60 frames a second, and the wallpaper never stops for the battery.", auto: "Easy on the battery when unplugged, smoothest when plugged in." })[val.power] || "Your own mix, from Dot Settings.",
                 options: [["laptop", "Laptop"], ["pc", "PC"], ["auto", "Auto"]] },
        boards: { name: "Widgets", many: true, about: boards.length ? "They fit themselves to your screen. You can move them and add more later." : "An empty desktop. Tick any you'd like on it; you can add more later.",
                  options: [["clock", "Clock"], ["music", "Music"], ["weather", "Weather"], ["calendar", "Calendar"], ["notes", "Notes"], ["system", "System"], ["countdown", "Countdown"], ["phone", "Phone"]] },
        bstyle: { name: "Style", about: ({ card: "Dark cards that let a little of the wallpaper through.", bare: "Only the dots, straight on the wallpaper.", paper: "Dark dots on pale paper.", round: "Round, like a watch. Notes stay a card." })[val.bstyle] || "", options: [["card", "Card"], ["bare", "Bare"], ["paper", "Paper"], ["round", "Round"]],
                  needs: () => boards.length > 0, needsWhat: "Pick a widget first." },
        city: { name: "Your city", typed: true, about: !val.city ? "For the weather. It's sent to open-meteo.com, a free weather service. Leave it empty to set it later."
                    : place === "wait" ? "Looking it up…" : place === "?" ? "Couldn't look it up just now. It's used as you typed it." : placeOf !== val.city.trim() ? "For the weather. It's sent to open-meteo.com, a free weather service." : place ? "Found: " + place + "." : "No place called that was found. Try the nearest bigger city.",
                needs: () => weather, needsWhat: "This is for the clock in the bar and the weather widget." },
        temps: { name: "Degrees", about: "On the clock's pop-up and the weather widget.", options: [["c", "°C"], ["f", "°F"], ["both", "Both"]], needs: () => weather, needsWhat: "This is for the clock in the bar and the weather widget." },
        clock: { name: "Clock", about: "In the bar, the widgets, the pop-ups and Dot Search.", options: [["12", "12-hour"], ["24", "24-hour"]], needs: () => has("bar") || has("dock") || boards.length > 0, needsWhat: "This is for the bar and the widgets." },
        glow: { name: "Window glow", about: "A ring of dots around the window you're using, that follows it as you move it. Uses about half a watt.", pic: v => v === "y" ? "glow-on" : "glow-off" },
        dsearch: { name: "Dot Search on the desktop", about: "Just start typing on the desktop to search. Without it, KDE's own search opens.", pic: "search", needs: () => has("dock"), needsWhat: "This needs the dock, which has the search in it." },
        term: { name: "Terminal looks", about: info.programs ? "For what you have here: " + info.programs.split(" ").join(", ") + "." + (missing.length ? " Ready for " + missing.join(", ") + " too, if you add " + (missing.length > 1 ? "them." : "it.") : "") + " Your own files stay." : "For fastfetch, fish, btop and 8 more, once you install them. Your own files are never replaced.", pic: "windows" },
        ff: { name: "Fastfetch design", about: ({ dots: "The big logo and everything about your computer.", minimal: "No logo, just a few short lines." })[val.ff] || "", pic: v => "fetch-" + v,
              options: [["dots", "Full"], ["minimal", "Minimal"]], thumb: v => "fetch-" + v, needs: () => val.term === "y", needsWhat: "This is part of the terminal looks." },
        logo: { name: "Fastfetch logo", across: 5, about: (val.logo === "os" ? "The logo of " + (info.osname || "your system") + ", in its" : "In the brand's") + " own colours, until you pick an accent colour.", pic: v => "logo-" + v,
              options: [["os", osShort], ["framework", "Framework"], ["tuxedo", "TUXEDO"], ["system76", "System76"], ["thinkpad", "ThinkPad"]], thumb: v => "logo-" + v, needs: () => val.term === "y" && val.ff !== "minimal", needsWhat: val.term === "y" ? "Minimal has no logo." : "This is part of the terminal looks." },
        ghostty: { name: "Ghostty", about: "Dotware's colours and font, in light and dark. Adds one line to your own config.", pic: "ghostty" },
        kitty: { name: "kitty", about: "Dotware's colours and font, in light and dark. Replaces your kitty.conf; the old one is saved.", pic: "kitty" },
        floorp: { name: "Browser theme", about: "Dotted window buttons and a dark, dotted look for " + (info.browsers || "your browser") + ".", pic: "browser" },
        chromium: { name: "Dotted title bar for " + (info.chromium || "your browser"), about: "Uses the same title bar as your other windows, instead of the browser's own.", pic: "titlebars" },
        claude: { name: "Claude Code limits", about: "Shows how much of your plan is left, in the bar. Sets Claude Code's status line.", pic: "claude" },
        speakers: { name: "Clearer speakers", about: "An EasyEffects preset made for this laptop's speakers. The music pop-up switches it.", pic: "speakers" },
        x_fastfetch: { name: "fastfetch", about: "Shows your computer's details in the terminal, in the design you picked. It isn't on this computer yet, so this installs it.", pic: "fetch-" + (val.ff || "dots"), needs: () => val.term === "y", needsWhat: "This is for the terminal looks." },
        x_dictation: { name: "Dictation", about: "Press Super+H and talk, and the words appear. Installs what it needs. If your distro has no package for the speech program, Dot Settings can build it afterwards. The first time you use it, it downloads about 570 MB.", pic: "dictation" },
        x_typing: { name: "Let dictation type", about: "It types the words where your cursor is. Without this, it copies them for you to paste.", pic: "typing" },
        x_fan: { name: "Fan for dictation", about: "Starts this laptop's fan while you talk, before it gets hot.", pic: "fan" },
        x_glass: { name: "See-through Dolphin", about: "The file manager lets the wallpaper through a little. Installs Kvantum.", pic: "glass" },
        x_titlebars: { name: "Dotted title bars", about: "Installs KDE's Aurorae, which draws them.", pic: "titlebars" },
        x_charge: { name: "Battery charge limit", about: "Stops charging at 80%, so the battery ages slower. The switch is in the battery pop-up.", pic: "charge" },
        x_touchpad: { name: "Touchpad feel", about: "Set how hard you press and how strong the click feels, in Dot Settings.", pic: "touchpad" },
        x_beat: { name: "Hear your music", about: "Installs Qt WebSockets, which the wallpaper and the window glow need to move to it.", pic: "pat-swirl" },
        x_qml: { name: "Dot Settings' window", about: "Installs Qt's qml program, which opens it.", pic: "windows" },
        x_mp4: { name: "MP4 videos", about: "Your distro leaves out what most videos need to play as a wallpaper. This adds it, from its own repository.", pic: "pat-dunes" },
        x_speakers: { name: "Clearer speakers", about: "Installs EasyEffects, with a preset made for this laptop's speakers.", pic: "speakers" }
    })
    readonly property var missing: ["fastfetch", "fish", "btop", "cava", "bat", "delta", "lazygit", "fzf", "eza", "micro", "nvim"].filter(n => (info.programs || "").split(" ").indexOf(n) < 0)
    readonly property var dockApps: (val.dockapps === undefined ? "files,browser,systemsettings" : val.dockapps === "none" ? "" : val.dockapps).split(",").filter(a => a)
    function shownApp(a) { return a[3] === "y" || dockApps.indexOf(a[0]) >= 0 }
    // a time of day like 19:00, on the clock you picked
    function timeText(t) { var h = Number((t || "0:").split(":")[0]), m = (t || ":00").split(":")[1]; return val.clock === "24" ? t : (h % 12 || 12) + ":" + m + (h < 12 ? " AM" : " PM") }
    function hidden(key) { var w = known[key]; return !!w && !!w.hide && w.hide() }
    readonly property var keysHere: shorts.filter(k => !k[2] || has(k[2]))
    readonly property int clashes: keysHere.filter(k => k[3]).length
    function what(key) { return known[key] || { name: label[key] || key, about: "" } }
    function allowed(key) { var w = known[key]; return !w || !w.needs || w.needs() }
    function word(key) { var w = what(key); if (key === "inbar") return val.inbar === "none" ? "nothing extra" : w.options.filter(o => parts.indexOf(o[0]) >= 0).map(o => o[1]).join(", "); if (key === "boards") return boards.length ? w.options.filter(o => boards.indexOf(o[0]) >= 0).map(o => o[1].toLowerCase()).join(", ") : "none"; if (w.ordered) return dockApps.map(d => (apps.find(a => a[0] === d) || ["", d])[1]).join(", ") || "none"; if (w.many) return w.options.filter(o => (val[key] || "").split(",").indexOf(o[0]) >= 0).map(o => o[1]).join(", ") || "none"; if (w.typed) return val[key] || "No"; if (w.time) return timeText(val[key]); if (!w.options) return val[key] === (w.yes || "y") ? "Yes" : "No"; var o = w.options.find(o => o[0] === val[key]); return o ? o[1] : val[key] }
    function picture(key) { var p = what(key).pic; return !p ? "" : typeof p === "function" ? p(val[key]) : p }
    readonly property var pages: {
        if (info.remove === "y") return [{ id: "remove", title: "Remove Dotware", keys: val.rules !== undefined ? ["rules"] : [] }]
        var g = [
            updating ? { id: "update", title: "What's new" } : { id: "hello", title: "Welcome" },
            { id: "style", title: "Your style", text: "Watch the picture change as you pick.", keys: ["look", "color", "size", "own"] },
            { id: "wallpaper", title: "Your wallpaper", text: "This is the real thing, moving.", keys: ["wall", "speed", "bright", "lyrics", "hear"] },
            { id: "desktop", title: "Your desktop", text: "Point at anything to see it.", keys: ["bar", "barat", "inbar", "menu", "oldpanel", "dock", "dockapps", "screen", "dsearch"] },
            { id: "windows", title: "Your windows", text: "And how smoothly everything moves.", keys: ["mode", "day", "night", "anims", "glow", "gap", "power"] },
            { id: "widgets", title: "Your widgets", text: "Tick as many as you like.", keys: ["oldwidgets", "boards", "bstyle", "city", "temps", "clock"] },
            { id: "terminal", title: "Your terminal", text: "For the programs you use in it.", keys: ["term", "ff", "logo", "ghostty", "kitty"] },
            { id: "extras", title: "Extras", text: "KDE asks for your password for these, once.", keys: [] },
            { id: "apps", title: "Your apps", text: "Found on this computer.", keys: ["floorp", "chromium", "claude", "speakers"] }]
        var named = [].concat(...g.map(p => p.keys || []))
        Object.keys(val).forEach(k => { if (named.indexOf(k) < 0) g[k.startsWith("x_") ? 7 : 8].keys.push(k) })
        return g.map(p => p.keys ? Object.assign({}, p, { keys: p.keys.filter(k => val[k] !== undefined) }) : p).filter(p => !p.keys || p.keys.length > 0).concat(shorts.length ? [{ id: "shortcuts", title: "Your shortcuts", text: clashes ? "Dotware never takes a key from something else." : "They're all free on this computer." }] : []).concat([{ id: "review", title: "Ready?" }])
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
        readonly property bool on: app.val[key] === (w.yes || "y")
        readonly property string kind: w.typed ? "typed" : w.time ? "time" : !w.options ? "tick" : w.thumb ? "pictures" : key === "color" ? "colours" : "words"
        readonly property bool under: kind === "pictures" || kind === "colours" || !!w.wide || !!w.many || (kind === "words" && width < 330 && w.name.length > 8)     // below its name, not beside it
        property int at: 0              // the keyboard's place among several to tick
        readonly property var picked: key === "inbar" ? app.parts : key === "boards" ? app.boards : (app.val[key] || "none").split(",")
        function pick(v) {
            if (!w.many) { app.set(key, v); return }
            if (w.ordered) { var o = app.dockApps.indexOf(v) >= 0 ? app.dockApps.filter(n => n !== v) : app.dockApps.concat(v); app.set(key, o.join(",") || "none"); return }
            var b = w.options.map(o => o[0]).filter(n => (n === v) !== (picked.indexOf(n) >= 0))
            app.set(key, b.length ? b.join(",") : "none")
        }
        function flip(by) {
            if (!can || kind === "typed") return
            if (w.time) {        // half an hour at a time, and light stays before dark
                var t = app.val[key].split(":"), m = Math.round((Number(t[0]) * 60 + Number(t[1])) / 30) * 30 + by * 30, n = x => { var p = app.val[x].split(":"); return Number(p[0]) * 60 + Number(p[1]) }
                if (m < 0 || m > 1410 || (key === "day" ? m >= n("night") : m <= n("day"))) return
                app.set(key, String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0")); return }
            if (!w.options) { app.set(key, on ? w.no || "n" : w.yes || "y"); return }
            var n = w.options.length
            if (w.many) at = (at + by + n) % n
            else { var i = w.options.findIndex(o => o[0] === app.val[key]); do i = (i + by + n) % n; while (w.off && w.off(w.options[i][0]) && w.options[i][0] !== app.val[key]); pick(w.options[i][0]) }
        }
        visible: !app.hidden(key); width: parent ? parent.width : 0; height: under ? body.y + body.height + 10 : 43; radius: 7; opacity: can ? 1 : 0.45
        color: app.shown === key ? "#262626" : "transparent"
        border.width: activeFocus ? 2 : 0; border.color: app.accent
        activeFocusOnTab: kind !== "typed"
        onActiveFocusChanged: if (activeFocus) app.shown = key
        Accessible.role: kind === "tick" ? Accessible.CheckBox : Accessible.ComboBox; Accessible.name: w.name + (kind === "tick" ? "" : ": " + app.word(key)); Accessible.description: can ? w.about : w.needsWhat; Accessible.checked: on; Accessible.onToggleAction: flip(1); Accessible.onPressAction: flip(1)
        Keys.onSpacePressed: if (w.many && can) pick(w.options[at][0]); else flip(1)
        Keys.onLeftPressed: e => { if (w.options || w.time) flip(-1); else e.accepted = false }
        Keys.onRightPressed: e => { if (w.options || w.time) flip(1); else e.accepted = false }
        HoverHandler { cursorShape: c.can && c.kind === "tick" ? Qt.PointingHandCursor : Qt.ArrowCursor; onHoveredChanged: if (hovered) app.shown = c.key }
        TapHandler { enabled: c.kind === "tick"; onTapped: c.flip(1) }
        Tick { visible: c.kind === "tick"; x: 10; anchors.verticalCenter: parent.verticalCenter; on: c.on && c.can }
        T { x: c.kind === "tick" ? 44 : 10; y: c.under ? 10 : (parent.height - height) / 2; width: (c.kind === "tick" || c.under ? parent.width : side.active ? side.x : parent.width) - x - 8; text: c.w.name; elide: Text.ElideRight; wrapMode: Text.NoWrap; opacity: c.on || c.kind !== "tick" ? 1 : 0.75 }
        Loader { id: side; active: !c.under && c.kind !== "tick"; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } sourceComponent: c.kind === "typed" ? typed : c.kind === "time" ? time : words }
        Loader { id: body; active: c.under; x: 10; y: 35; width: c.width - 20; sourceComponent: c.kind === "pictures" ? pictures : c.kind === "colours" ? colours : words }
        Component {
            id: words
            Flow {
                spacing: 6
                Repeater {
                    model: c.w.options || []
                    Chip { required property var modelData; required property int index
                        readonly property bool shut: !!c.w.off && c.w.off(modelData[0])      // greyed out, on its own
                        text: modelData[1]; can: c.can && !shut; opacity: shut && c.can ? 0.4 : 1; on: c.w.many ? c.picked.indexOf(modelData[0]) >= 0 : app.val[c.key] === modelData[0]
                        dot: c.key === "look" && app.looks[modelData[0]] ? app.looks[modelData[0]].accent : "transparent"
                        border.color: c.w.many && c.activeFocus && c.at === index ? "#ffffff" : on ? app.accent : "#4a4a4a"
                        onPicked: c.pick(modelData[0]) }
                }
                Chip { visible: !!c.w.more; text: "All " + app.apps.length + " apps"; can: c.can; border.color: app.accent; onPicked: app.moreApps = true }
            }
        }
        Component {
            id: time
            Row { spacing: 6
                Chip { text: "-"; can: c.can; onPicked: c.flip(-1) }
                T { width: 74; height: 27; text: app.timeText(app.val[c.key]); font.pixelSize: 13; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.NoWrap }
                Chip { text: "+"; can: c.can; onPicked: c.flip(1) } }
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
        property alias part: im.sourceClipRect      // only this piece of it
        Image { id: im; anchors.fill: parent; visible: !shot.paint; source: shot.name && shot.name !== "logo-os" ? "pictures/" + shot.name + shot.kind : ""; mipmap: true }
        ShaderEffect {
            anchors.fill: parent; visible: shot.paint
            property var source: shot.paint ? im : null
            property color accent: app.accent
            property real keepFrom: shot.keepFrom
            property real keepTo: shot.keepTo
            fragmentShader: "tint.frag.qsb"
        }
        // your system's own logo: as fastfetch prints it, or just its name if fastfetch isn't here yet
        Rectangle {
            anchors.fill: parent; visible: shot.name === "logo-os"; color: "#0c0c0c"; clip: true
            Text {
                id: osart
                readonly property bool art: !!app.info.oslogo
                anchors.centerIn: parent; textFormat: Text.PlainText
                text: art ? app.info.oslogo.split("\u001f").join("\n").replace(/\s+$/, "") : app.info.osname || "Linux"
                font.family: art ? "monospace" : app.dots; font.pixelSize: 14; lineHeight: art ? 0.9 : 1
                color: String(app.accent) !== "#f3531a" ? app.accent : "#e6e6e6"
                scale: Math.min(parent.width * 0.8 / Math.max(1, implicitWidth), parent.height * 0.8 / Math.max(1, implicitHeight))
            }
        }
    }
    // one part of the desktop, placed on a screen drawn at k of its size
    component Part: Shot {
        id: part
        required property real k
        property bool lookedAt: false
        property bool there: true
        property var at: [0, 0, 0, 0]
        property real from: 0
        kind: ".png"; x: (at[0] + from) * k; y: at[1] * k; width: at[2] * k; height: at[3] * k
        opacity: there ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } }
        Rectangle { anchors { fill: parent; margins: -3 } radius: 5; color: "transparent"; border.width: 2; border.color: app.accent; visible: part.lookedAt }
    }
    // a piece of the bar, drawn at k of its size; gone when it's for a part you left out
    component Piece: Shot {
        required property real k
        property var span: [0, 0]
        property string of: ""
        name: "bar"; kind: ".png"; part: Qt.rect(span[0], 0, span[1] - span[0], 35); height: 35 * k; clip: true
        width: of === "" || app.parts.indexOf(of) >= 0 ? (span[1] - span[0]) * k : 0; visible: width > 0.5
        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    }
    component Cut: Shot {
        property var of: null           // the dock it's a piece of
        property int from: 0
        property int size: 68
        readonly property bool up: !!of && of.up
        readonly property real k: of ? of.k : 1
        name: up ? "dock-left" : "dock"; kind: ".png"; part: up ? Qt.rect(0, from, 80, size) : Qt.rect(from, 0, size, 80)
        width: (up ? 80 : size) * k; height: (up ? size : 80) * k
    }
    // the dock, with the apps you picked: cut from a picture of it with three of them, and each other app's own icon on a plain piece
    component DockPic: Item {
        id: dp
        required property real k
        required property string side
        property bool lookedAt: false
        property bool there: true
        readonly property bool up: side !== "bottom"
        readonly property real reach: 28 + 68 * app.dockApps.length + 89
        width: (up ? 80 : reach) * k; height: (up ? reach : 80) * k
        x: !up ? (parent.width - width) / 2 : side === "right" ? parent.width - width : 0; y: up ? (parent.height - height) / 2 : parent.height - height
        opacity: there ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } }
        Cut { of: dp; size: 28 }
        Repeater { model: app.dockApps
            Item { id: slot
                required property string modelData; required property int index
                readonly property int ours: ["files", "browser", "systemsettings"].indexOf(modelData)
                readonly property real at: (28 + 68 * index) * dp.k
                x: dp.up ? 0 : at; y: dp.up ? at : 0; width: (dp.up ? 80 : 68) * dp.k; height: (dp.up ? 68 : 80) * dp.k
                Cut { of: dp; visible: slot.ours >= 0; from: 28 + 68 * Math.max(0, slot.ours); size: slot.ours === 2 ? 67 : 68; keepFrom: slot.ours === 1 ? -1 : 2; keepTo: 2 }      // (the browser keeps its colours)
                Repeater { model: slot.ours < 0 ? 5 : 0; Cut { required property int index; of: dp; from: 88; size: index < 4 ? 16 : 4; x: dp.up ? 0 : index * 16 * dp.k; y: dp.up ? index * 16 * dp.k : 0 } }
                Image { id: ic; visible: slot.ours < 0; anchors.centerIn: parent; width: 46 * dp.k; height: width; sourceSize: Qt.size(96, 96); mipmap: true; asynchronous: true; source: { var a = app.apps.find(a => a[0] === slot.modelData); return slot.ours < 0 && a && a[2] ? "file://" + a[2] : "" }
                    Rectangle { anchors.fill: parent; visible: ic.status !== Image.Ready; radius: width * 0.22; color: "#6a6a6a" } } } }
        Cut { of: dp; from: 231; size: 89; x: dp.up ? 0 : dp.width - width; y: dp.up ? dp.height - height : 0 }
        Rectangle { anchors { fill: parent; margins: -3 } radius: 5; color: "transparent"; border.width: 2; border.color: app.accent; visible: dp.lookedAt }
    }
    component Go: NumberAnimation { duration: 420; easing.type: Easing.InOutCubic }
    // the desktop, put together from the parts you picked, on a 1440 x 960 screen
    component Desk: Item {
        id: desk
        property string look: ""        // the part being looked at, which gets an outline
        property string windows: ""     // "one" (dark or light), "two" (tiled, with your gaps) or none
        readonly property real k: width / 1440
        readonly property real kb: k * app.big          // the bar, dock and widgets, at the size you picked
        readonly property real w: 1440 / app.big
        readonly property real h: 960 / app.big
        readonly property alias dots: live
        readonly property bool moving: live.status === Loader.Ready && live.opacity === 1
        property bool run: true
        readonly property var spots: Place.place(app.boards, w - aside("left") - aside("right"), h, app.info.icons === "y")
        function aside(e) { return (app.dockSide === e && app.has("dock") ? 76 : 0) + (app.edgeTaken(e) ? 60 : 0) }
        // by the sun: day and night take turns
        property bool day: false
        Timer { interval: 2200; repeat: true; running: desk.windows !== "" && ["sun", "times"].indexOf(app.val.mode) >= 0; onTriggered: desk.day = !desk.day }
        readonly property bool light: desk.look === "day" || app.val.mode === "light" || (["sun", "times"].indexOf(app.val.mode) >= 0 && day && desk.look !== "night")
        // a made-up beat, to show what music does to it
        readonly property bool beating: look === "hear" && app.val.hear === "y" && app.moves
        property real beat: 0
        SequentialAnimation on beat { running: desk.beating; loops: Animation.Infinite; NumberAnimation { to: 1; duration: 70 } NumberAnimation { to: 0; duration: 430; easing.type: Easing.OutQuad } }
        // the moving wallpaper itself, over a picture of it for computers that can't draw it
        Shot { anchors.fill: parent; name: app.moves ? "pat-" + (["jet", "video", "web", "scene"].indexOf(app.val.wall) >= 0 ? "blackhole" : app.val.wall || "blackhole") : "" }
        Loader { id: live; anchors.fill: parent; opacity: 0; source: "../wallpapers/plugin/framework.dots.wallpaper/contents/ui/Dots.qml"
            onLoaded: {
                item.fps = Qt.binding(() => app.val.power === "pc" ? 60 : 20); item.running = Qt.binding(() => desk.run); item.settle = 0
                item.accent = Qt.binding(() => app.accent); item.hotColor = Qt.binding(() => Qt.tint(app.accent, "#61ffffff"))
                item.pattern = Qt.binding(() => app.moves && app.val.wall ? app.val.wall : "blackhole"); item.music = Qt.binding(() => app.val.wall === "dive" || desk.beating)
                item.speed = Qt.binding(() => (Number(app.val.speed) || 100) / 100); item.gain = Qt.binding(() => 2.6 * (Number(app.val.bright) || 100) / 100)
                item.heard = Qt.binding(() => desk.beating); item.level = Qt.binding(() => desk.beating ? 0.35 + 0.4 * desk.beat : 0); item.bass = Qt.binding(() => desk.beating ? desk.beat : 0); fadeIn.start()
            }
            SequentialAnimation { id: fadeIn; PauseAnimation { duration: 900 } NumberAnimation { target: live; property: "opacity"; to: 1; duration: 500 } } }
        Rectangle { anchors.fill: parent; color: "#2b2b2b"; opacity: ["none", "video", "web", "scene"].indexOf(app.val.wall) >= 0 ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } }
            T { x: parent.width * 0.5 - width / 2; y: parent.height * 0.76; text: app.val.wall === "video" ? "your video" : app.val.wall === "web" ? "your web page" : app.val.wall === "scene" ? "your scene" : "your wallpaper"; font.family: app.dots; font.pixelSize: 26; opacity: 0.3 } }
        Shot { anchors.fill: parent; name: "bare-still"; opacity: app.val.wall === "still" ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } } }
        T { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.42; text: "the words of your song\nlight up here"; horizontalAlignment: Text.AlignHCenter; font.family: app.dots; font.pixelSize: 44 * desk.k
            opacity: desk.look === "lyrics" && app.val.lyrics === "y" && app.moves ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } } }
        Repeater { model: app.allBoards
            Part { required property string modelData; k: desk.kb; there: app.boards.indexOf(modelData) >= 0 && ["two", "moving"].indexOf(desk.windows) < 0; from: desk.aside("left"); at: desk.spots[modelData] || [0, 0, 0, 0]
                name: "w-" + modelData + (modelData === "clock" && app.val.clock === "24" ? "24-" : "-") + (["bare", "paper", "round"].indexOf(app.val.bstyle) >= 0 ? app.val.bstyle : "card") } }
        DockPic { k: desk.kb; side: app.dockSide; lookedAt: desk.look === "dock"; there: app.has("dock") && desk.windows !== "two" }
        // the panels you have now, in their own shape, unless they're coming off. In the theme's colours, as it changes how they look too.
        Repeater { model: app.panels
            Rectangle {
                id: old
                required property var modelData
                readonly property var p: modelData
                readonly property bool up: p.edge === "left" || p.edge === "right"
                readonly property real s: desk.width / p.w * app.big             // from its screen to the picture
                readonly property real room: up ? desk.height : desk.width
                readonly property real gap: p.floats ? 8 * s : 0
                readonly property real thick: Math.min(p.thick * s, room / 4)
                readonly property real reach: Math.min(p.reach * s, room) - (p.reach * s >= room ? 2 * gap : 0)
                readonly property real along: Math.max(gap + (up && app.has("bar") && !app.barLow ? bar.height : 0), Math.min(room - reach - gap, p.align === "center" ? (room - reach) / 2 + p.offset * s : p.align === "right" ? room - reach - gap - p.offset * s : gap + p.offset * s))
                width: up ? thick : reach; height: up ? reach : thick
                x: !up ? along : p.edge === "left" ? gap : desk.width - width - gap; y: up ? along : p.edge === "top" ? gap : desk.height - height - gap
                radius: p.floats ? 7 * s : 0; color: "#1c1c1c"; border.width: 1; border.color: "#484848"
                opacity: desk.windows === "two" ? 0 : app.going.indexOf(p.edge) < 0 ? 1 : desk.look === "oldpanel" ? 0.2 : 0; Behavior on opacity { NumberAnimation { duration: 220 } }
                Repeater { model: old.p.bits.reduce((all, b) => all.concat(Array.from({ length: b.many }, (x, i) => ({ text: b.text, at: b.at + (b.many > 1 ? i * old.p.thick : 0), size: b.many > 1 ? old.p.thick : b.size }))), [])
                    Rectangle { required property var modelData
                        readonly property real len: modelData.text ? modelData.size * old.s * 0.86 : Math.min(modelData.size * old.s, old.thick) * 0.62
                        readonly property real wide: old.thick * (modelData.text ? 0.3 : 0.62)
                        readonly property real mid: (modelData.at - (old.p.floats ? 8 : 0) + (modelData.text ? modelData.size : Math.min(modelData.size, old.p.thick)) / 2) * old.s
                        visible: mid + len / 2 <= old.reach
                        width: old.up ? wide : len; height: old.up ? len : wide; radius: 3; color: "#6a6a6a"
                        x: old.up ? (old.width - width) / 2 : mid - len / 2; y: old.up ? mid - len / 2 : (old.height - height) / 2 } }
                Rectangle { anchors { fill: parent; margins: -3 } radius: old.radius + 3; color: "transparent"; border.width: 2; border.color: app.accent; visible: desk.look === "oldpanel" }
            } }
        // the bar, cut into its parts: what's left of the clock moves left when one goes, and what's right of it moves right
        Item {
            id: bar
            y: app.barLow ? desk.height - height : 0; width: desk.width; height: 35 * desk.kb
            opacity: app.has("bar") ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } }
            Piece { k: desk.kb; span: [420, 480]; width: bar.width }
            Piece { k: desk.kb; x: (desk.w / 2 - 120) * desk.kb; span: [600, 840]; name: app.val.clock === "24" ? "bar24" : "bar" }
            Row { Repeater { model: [[0, 34, ""], [34, 68, "shortcuts"], [68, 219, "meters"], [219, 400, "music"]]; Piece { required property var modelData; k: desk.kb; span: modelData; of: modelData[2] } } }
            Row { anchors.right: parent.right; Repeater { model: [[1110, 1143, ""], [1143, 1177, "timer"], [1177, 1225, "claude"], [1225, 1322, ""], [1322, 1400, "battery"], [1400, 1440, ""]]; Piece { required property var modelData; k: desk.kb; span: modelData; of: modelData[2] } } }
            Rectangle { anchors { fill: parent; margins: -3 } radius: 5; color: "transparent"; border.width: 2; border.color: app.accent; visible: desk.look === "bar" }
        }
        readonly property real gap: (Number(app.val.gap) || 0) * app.big
        readonly property real under: app.has("bar") ? 35 * app.big : 0         // what the bar takes
        readonly property real over: app.barLow ? 0 : under
        Repeater { model: ["files", "notes"]
            Part { required property string modelData; required property int index; k: desk.k
                name: "win-" + modelData + "-" + (desk.light ? "light" : "dark"); there: desk.windows === "two" || (desk.windows === "one" && index === 0)
                at: desk.windows === "two" ? [desk.gap + index * (1440 - desk.gap) / 2, desk.over + desk.gap, (1440 - 3 * desk.gap) / 2, 960 - desk.under - 2 * desk.gap] : [1360 - 560 * app.big, 150 / app.big, 560 * app.big, 640 * app.big] } }
        // the window animations you've ticked, one after another; a new tick goes first
        Item {
            id: show
            anchors.fill: parent; visible: desk.windows === "moving"
            property string now: ""
            property real t: 0          // how much of the window is there, in dots
            property real grow: 1
            property real drop: 0       // on its way to the dock
            property real slide: 0      // to the next workspace
            property var had: app.anims
            readonly property var all: ["dissolve", "minimize", "maximize", "desktops"]
            function next(from) {
                var on = all.filter(a => app.anims.indexOf(a) >= 0); [opens, drops, grows, slides].forEach(a => a.stop()); t = 0; grow = 1; drop = 0; slide = 0
                now = !visible || !on.length ? "" : from ? from : on[(on.indexOf(now) + 1) % on.length]
                if (now) ({ dissolve: opens, minimize: drops, maximize: grows, desktops: slides })[now].start()
            }
            onVisibleChanged: { now = ""; next() }
            Connections { target: app; function onAnimsChanged() { var fresh = app.anims.filter(a => a !== "none" && show.had.indexOf(a) < 0)[0]; show.had = app.anims; show.next(fresh) } }
            SequentialAnimation { id: opens; onFinished: show.next(); PauseAnimation { duration: 250 } Go { target: show; property: "t"; from: 0; to: 1 } PauseAnimation { duration: 900 } Go { target: show; property: "t"; to: 0 } }
            SequentialAnimation { id: drops; onFinished: show.next(); PropertyAction { target: show; property: "t"; value: 1 } PauseAnimation { duration: 700 } ParallelAnimation { Go { target: show; property: "drop"; to: 1; duration: 520 } Go { target: show; property: "t"; to: 0; duration: 520 } } PauseAnimation { duration: 400 }
                ParallelAnimation { Go { target: show; property: "drop"; to: 0; duration: 520 } Go { target: show; property: "t"; to: 1; duration: 520 } } PauseAnimation { duration: 500 } }
            SequentialAnimation { id: grows; onFinished: show.next(); PropertyAction { target: show; property: "t"; value: 1 } PauseAnimation { duration: 600 } ParallelAnimation { Go { target: show; property: "grow"; to: 1.42 } SequentialAnimation { Go { target: show; property: "t"; to: 0.55; duration: 210 } Go { target: show; property: "t"; to: 1; duration: 210 } } } PauseAnimation { duration: 700 }
                ParallelAnimation { Go { target: show; property: "grow"; to: 1 } SequentialAnimation { Go { target: show; property: "t"; to: 0.55; duration: 210 } Go { target: show; property: "t"; to: 1; duration: 210 } } } PauseAnimation { duration: 400 } }
            SequentialAnimation { id: slides; onFinished: show.next(); PropertyAction { target: show; property: "t"; value: 1 } PauseAnimation { duration: 600 } Go { target: show; property: "slide"; to: 1; duration: 600 } PauseAnimation { duration: 700 } Go { target: show; property: "slide"; to: 0; duration: 600 } PauseAnimation { duration: 400 } }
            Repeater { model: ["files", "notes"]
                Item { id: win
                    required property string modelData; required property int index
                    readonly property real part: index ? (show.now === "desktops" ? show.slide : 0) : show.t * (1 - show.slide)
                    readonly property real by: show.grow * (1 - 0.85 * show.drop)
                    visible: part > 0.002
                    width: 560 * desk.k * by; height: 640 * desk.k * by
                    x: (720 + (index - show.slide) * 500) * desk.k - width / 2; y: (480 + 420 * show.drop) * desk.k - height / 2
                    Shot { id: pic; anchors.fill: parent; name: "win-" + win.modelData + "-" + (desk.light ? "light" : "dark"); kind: ".png"; visible: GraphicsInfo.api === GraphicsInfo.Software }
                    ShaderEffectSource { id: tex; sourceItem: pic; textureSize: Qt.size(560, 640); hideSource: false; visible: false }
                    ShaderEffect { anchors.fill: parent; visible: GraphicsInfo.api !== GraphicsInfo.Software; property var source: tex; property real t: win.part; property point cells: Qt.point(70, 80); fragmentShader: "dots.frag.qsb" } } }
            T { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.06; font.family: app.dots; font.pixelSize: 20; opacity: 0.85
                text: show.now ? (app.known.anims.options.find(o => o[0] === show.now) || ["", ""])[1] : "KDE's own animations" }
        }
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
            Desk { id: desk; anchors.fill: parent; look: ({ bar: "bar", barat: "bar", inbar: "bar", dock: "dock", dockapps: "dock", oldpanel: "oldpanel", lyrics: "lyrics", hear: "hear", day: "day", night: "night" })[frame.key] || ""; windows: ({ mode: "one", day: "one", night: "one", gap: "two", anims: "moving" })[frame.key] || ""
                run: app.phase !== "working" && app.phase !== "failed" && app.moves && (["style", "wallpaper"].indexOf(app.now.id) >= 0 || view.pic === "") }
            Pic { name: view.under; opacity: view.over === "" ? 1 - view.mix : 1 }
            Pic { name: view.over; opacity: view.mix }
            // off: the picture steps back
            Rectangle { anchors.fill: parent; color: "#0c0c0c"; opacity: frame.pic !== "" && frame.key !== "glow" && !app.what(frame.key).options && (app.val[frame.key] === "n" || !app.allowed(frame.key)) ? 0.7 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
            // taken off: whatever you had
            Rectangle { anchors.fill: parent; color: "#2b2b2b"; visible: app.phase === "done" && app.removing
                T { anchors.centerIn: parent; text: "your desktop"; font.family: app.dots; font.pixelSize: 26; opacity: 0.4 } }
            Rectangle { anchors.fill: parent; color: "#0c0c0c"; visible: app.phase === "working" || app.phase === "failed"
                Glyph { anchors.centerIn: parent; visible: app.phase === "failed"; rows: app.glyphs.failed } }
        // while it works: a black hole of dots that fills up
        Canvas {
            id: hole
            anchors.fill: parent; visible: app.phase === "working"
            property real turn: 0
            property real fill: app.removing ? 1 - app.percent / 100 : app.percent / 100
            Behavior on fill { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
            NumberAnimation on turn { running: hole.visible; from: 0; to: Math.PI * 2; duration: 9000; loops: Animation.Infinite }
            onTurnChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"), cx = width / 2, cy = height / 2, r0 = Math.min(width, height) * 0.17; c.reset()
                for (var ring = 0; ring < 9; ring++) {
                    var r = r0 + ring * r0 * 0.2, n = Math.floor(r * 2 * Math.PI / 13), a0 = turn * (1.6 - ring * 0.14)
                    for (var i = 0; i < n; i++) {
                        var t = i / n, a = t * 2 * Math.PI - Math.PI / 2, lit = t <= fill, wave = 0.5 + 0.5 * Math.sin(a * 2 - a0 * 2 + ring * 0.7)
                        c.globalAlpha = lit ? 0.35 + 0.65 * wave : 0.14; c.fillStyle = lit ? String(app.accent) : "#888888"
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
                : app.phase === "done" && app.removing ? ["Back to how it was", "Log out and back in to finish. A copy of your settings was kept, just in case."]
                : app.phase === "done" ? ["Your desktop, in dots", "Reopen any apps that are open to see the new look in them."]
                : app.phase === "failed" ? ["Your settings are safe", "They were saved before anything changed."]
                : frame.key ? [app.what(frame.key).name, app.allowed(frame.key) ? app.what(frame.key).about : app.what(frame.key).needsWhat]
                : app.now.id === "shortcuts" ? app.clashes ? [app.clashes === 1 ? "One is taken" : app.clashes + " are taken", "What has it now keeps it. You can change any of them in System Settings, under Shortcuts."] : ["Nothing's in the way", "You can change any of them in System Settings, under Shortcuts. KDE calls Super \"Meta\" there."]
                : app.now.id === "review" ? ["What you'll get", "Your settings are saved first, and one command undoes it all."]
                : app.now.id === "remove" ? ["Your desktop now", "Nothing changes until you press Remove."]
                : app.now.id === "update" ? ["What you have stays", "Your colours, wallpaper and widgets are kept, and so is anything you've changed since installing."]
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
                text: ({ working: app.removing ? "Removing" : app.updating ? "Updating" : "Installing", done: "All done", failed: "It stopped" })[app.phase] || app.now.title }
            T { width: parent.width; opacity: 0.8; visible: text !== ""
                text: app.phase === "working" ? "This takes about a minute." : (app.phase === "done" || app.phase === "failed") && app.pretend ? (app.phase === "done" ? "This is where a real one ends." : "This is what a failed install looks like.") + " It was only a test run, so nothing on your computer changed."
                    : app.phase === "done" ? (app.removing ? "Dotware is off this computer." : app.updating ? "You have the newest version." : "Your desktop is made of dots now.")
                    : app.phase === "failed" ? "Something went wrong partway. The last lines below say what. You can run the installer again, or undo everything with:"
                    : app.now.id === "remove" ? "This is what happens to each part."
                    : app.now.id === "update" ? (app.news[0] === "same" ? "You already have the newest version. Updating again repairs Dotware's own files." : app.news.length ? "Since the version you have:" : "Couldn't get the list of changes from GitHub. Updating still works.")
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
                // the look at this computer: one line if it's all fine, and a line for each thing that isn't
                Repeater {
                    model: app.phase !== "choose" ? [] : app.page === 0 ? app.checks.filter(c => c[0] !== "ok") : []
                    Rectangle {
                        id: chk
                        required property var modelData
                        width: col.width; height: chkc.height + 20; radius: 7; color: "#1f1f1f"; border.width: 1; border.color: modelData[0] === "stop" ? app.accent : "#4a4a4a"
                        Column { id: chkc; x: 12; y: 10; width: parent.width - 24; spacing: 3
                            T { width: parent.width; text: chk.modelData[1]; font.bold: true; font.pixelSize: 13; color: chk.modelData[0] === "stop" ? app.accent : app.ink }
                            T { width: parent.width; text: chk.modelData[2]; font.pixelSize: 12; opacity: 0.75 } }
                    }
                }
                // hello
                Repeater {
                    model: app.phase !== "choose" ? [] : app.now.id === "update" ? app.news.filter(n => n !== "same").map(n => [n, ""]) : app.now.id === "remove" ? [
                        ["What goes", "The bar, dock, widgets, wallpaper, icons, windows and terminal looks."],
                        ["What comes back", (app.info.old === "y" ? "The colours, icons, fonts, pointer and wallpaper you had before" : "KDE's own colours, icons, fonts and pointer (what you had before wasn't saved)") + (app.info.oldpanel ? ", and your " + app.info.oldpanel + "." : ".")],
                        ["What stays", "Anything you've changed yourself since, and apps the extras installed."]] : app.now.id === "hello" ? [
                        ["Your settings are saved first", "One command puts everything back the way it was."],
                        ["You choose what goes in", "The next pages show each part. Nothing changes until you press Install."],
                        ["No need to log out", "It takes about a minute, and your apps stay open."]] : []
                    Row {
                        id: point
                        required property var modelData
                        spacing: 14; bottomPadding: 8
                        Glyph { pitch: 5; y: 5; rows: [".#.", "###", ".#."] }
                        Column { width: col.width - 32; spacing: 3
                            T { width: parent.width; text: point.modelData[0]; font.bold: point.modelData[1] !== ""; font.pixelSize: point.modelData[1] === "" ? 13 : 14 }
                            T { width: parent.width; visible: text !== ""; text: point.modelData[1]; font.pixelSize: 13; opacity: 0.7 } }
                    }
                }
                Row { visible: app.phase === "choose" && app.now.id === "hello" && app.checks.some(c => c[0] === "ok"); spacing: 9
                    Glyph { pitch: 2; anchors.verticalCenter: parent.verticalCenter; rows: app.glyphs.tick }
                    T { width: col.width - 28; font.pixelSize: 12; opacity: 0.7; text: app.checks.filter(c => c[0] === "ok").map(c => c[1]).join(" · ") } }
                // a page of choices
                Repeater { model: app.phase === "choose" && app.now.keys ? app.now.keys : []; Choice { required property string modelData; key: modelData } }
                // the shortcuts, each with a tick, or with what has it already
                Repeater { model: app.phase === "choose" && app.now.id === "shortcuts" ? app.keysHere : []
                    Item { id: sc
                        required property var modelData
                        readonly property bool taken: !!modelData[3]
                        width: col.width; height: scw.height + 14
                        Rectangle { id: cap; width: 124; height: 27; radius: 6; color: "#1f1f1f"; border.width: 1; border.color: sc.taken ? app.accent : "#4a4a4a"; anchors.verticalCenter: parent.verticalCenter
                            T { anchors.centerIn: parent; text: sc.modelData[0]; font.pixelSize: 12; lineHeight: 1 } }
                        Column { id: scw; x: 138; width: parent.width - x - 26; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                            T { width: parent.width; text: sc.modelData[1]; font.pixelSize: 13; opacity: sc.taken ? 0.6 : 1 }
                            T { width: parent.width; visible: sc.taken; text: "Used by " + sc.modelData[3] + ", which keeps it."; font.pixelSize: 12; color: app.accent } }
                        Glyph { visible: !sc.taken; anchors { right: parent.right; verticalCenter: parent.verticalCenter } pitch: 2; rows: app.glyphs.tick } }
                }
                // the summary: a line or two for each page
                Repeater {
                    model: app.phase === "choose" && app.now.id === "review" ? app.pages.filter(p => p.keys).concat([{ title: "Left out" }]) : []
                    Column {
                        id: sum
                        required property var modelData
                        readonly property bool out: !modelData.keys
                        readonly property var some: Object.keys(app.val).filter(k => app.hidden(k) || k === "clock" || (k === "dockapps" && app.val.dock !== "y") || ["temps", "power", "speed", "bright", "barat"].indexOf(k) >= 0 && ["100", "top"].indexOf(app.val[k]) >= 0 || ["temps", "power"].indexOf(k) >= 0 || (k === "size" && app.val.size === "normal") || (k === "own" && app.val.own === "none") || (k === "boards" && !app.boards.length) || (k === "bstyle" && !app.boards.length) || (k === "look" && app.val.look === "none") || (k === "gap" && app.val.gap === "0") || (k === "inbar" && !app.allowed(k)) || (k === "oldpanel" && app.val.oldpanel === "none") || (k === "menu" && !app.allowed(k)) ? false : out ? !app.allowed(k) || app.word(k) === "No" : modelData.keys.indexOf(k) >= 0 && app.allowed(k) && app.word(k) !== "No")
                        width: col.width; spacing: 2; visible: some.length > 0; opacity: out ? 0.55 : 1
                        T { text: sum.modelData.title; font.bold: true; font.pixelSize: 13; color: sum.out ? app.ink : app.accent }
                        T { width: parent.width; font.pixelSize: 12; text: sum.some.map(k => app.what(k).name + (!sum.out && (app.what(k).options || app.what(k).time) || app.what(k).typed ? " (" + (app.what(k).typed || app.what(k).time ? app.word(k) : app.word(k).toLowerCase()) + ")" : "")).join(", ") }
                    }
                }
                // done
                T { visible: app.phase === "done" && !app.pretend && !app.removing; width: parent.width; font.pixelSize: 13; opacity: 0.8; text: "Dot Settings, in the app menu, has all the switches. You can remove Dotware there too, under Updates." + (app.info.others === "1" && app.val.oldpanel === "none" && (app.val.bar === "y" || app.val.dock === "y") ? "\n\nTo remove your old panel: right-click it, choose Show Panel Configuration, then Remove." : "") }
                Rectangle { visible: app.phase === "failed" && !app.pretend; width: parent.width; height: undo.height + 20; radius: 6; color: "#0c0c0c"; border.width: 1; border.color: "#333333"
                    TextEdit { id: undo; x: 12; y: 10; width: parent.width - 24; readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap; color: app.ink; selectionColor: app.accent; font.family: app.mono; font.pixelSize: 12; text: "bash ~/.local/share/framework-dots/uninstall.sh" } }
                // the same setup elsewhere
                Column { visible: app.phase === "done" && !app.removing && app.setup !== ""; width: parent.width; spacing: 8
                    T { width: parent.width; font.pixelSize: 13; opacity: 0.8; text: "Want the same on another computer? This copies one command that installs it with your choices. Your city isn't in it." }
                    Btn { text: app.copied ? "Copied" : "Copy my setup"; onClicked: { clip.text = app.setup; clip.selectAll(); clip.copy(); app.copied = true } }
                    TextEdit { id: clip; visible: false } }
                // what the script says
                T { visible: app.phase !== "choose" && app.log !== ""; width: parent.width; topPadding: app.phase === "working" ? 0 : 8; font.pixelSize: 12; opacity: 0.6; text: app.phase === "failed" ? app.log.split("\n").slice(-8).join("\n") : app.phase === "working" ? app.log.replace(/^FDX.*\n/gm, "") : app.notes() }
            }
        }
        Rectangle { visible: list.contentHeight > list.height; anchors { right: parent.right; rightMargin: 0 } width: 4; radius: 2; color: "#555555"; y: list.y + list.visibleArea.yPosition * list.height; height: list.visibleArea.heightRatio * list.height }
    }

    // a test run (try.sh) says so the whole time
    Rectangle { visible: app.pretend && !app.sure; x: app.phase === "choose" && app.pages.length > 1 ? 48 + app.pages.length * 20 : 24; anchors { bottom: parent.bottom; bottomMargin: 30 } width: pt.implicitWidth + 28; height: 28; radius: 14; color: "transparent"; border.width: 1; border.color: "#666666"
        T { id: pt; anchors.centerIn: parent; text: "Test run: nothing changes"; font.pixelSize: 12 } }

    // ---- the buttons ----
    Item {
        id: foot
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 24; topMargin: 0 }
        height: 40
        // undoing it asks once more, here
        T { visible: app.sure; anchors { left: parent.left; right: btns.left; rightMargin: 16; verticalCenter: parent.verticalCenter } font.pixelSize: 13; text: "Take Dotware off again and put everything back?" }
        Row {
            visible: app.phase === "choose" && app.pages.length > 1; spacing: 9; anchors.verticalCenter: parent.verticalCenter
            Accessible.name: "Page " + (app.page + 1) + " of " + app.pages.length
            Repeater { model: app.pages.length
                Rectangle { required property int index; width: 11; height: 11; radius: 5.5; color: index === app.page ? app.accent : index < app.page ? Qt.darker(app.accent, 1.9) : "#3a3a3a"
                    TapHandler { onTapped: app.page = parent.index } } }
        }
        Row {
            id: btns
            anchors.right: parent.right; spacing: 10
            readonly property bool first: app.phase === "choose" && app.page === 0
            readonly property bool ended: (app.phase === "done" || app.phase === "failed") && !app.sure
            Btn { visible: btns.first && app.now.id === "remove"; text: "Keep it"; onClicked: Qt.quit() }
            Btn { visible: btns.first && app.now.id === "remove"; main: true; text: "Remove"; onClicked: app.go() }
            Btn { visible: btns.first && app.now.id === "update"; text: "Change things"; onClicked: app.turn(1) }
            Btn { visible: btns.first && app.now.id === "update" && !app.blocked; main: true; text: "Update"; onClicked: app.go() }
            Btn { visible: btns.first && app.now.id === "hello" && !app.blocked; text: "Use the suggested setup"; onClicked: app.page = app.pages.length - 1 }
            Btn { visible: btns.ended && app.info.fresh === "y" && !app.removing; text: "Put it all back"; onClicked: app.sure = true }
            Btn { visible: app.sure; text: "Keep it"; onClicked: app.sure = false }
            Btn { visible: app.sure; main: true; text: "Put it back"; onClicked: app.undo() }
            Btn { visible: app.phase === "choose" && app.page > 0; text: "Back"; onClicked: app.turn(-1) }
            Btn { visible: app.phase === "choose" && ["remove", "update"].indexOf(app.now.id) < 0 && !(app.now.id === "review" && app.blocked); main: true; text: app.now.id === "review" ? (app.updating ? "Update" : "Install") : app.page === 0 ? "Choose" : "Next"; onClicked: app.now.id === "review" ? app.go() : app.turn(1) }
            Btn { visible: btns.ended && app.phase === "done" && !app.removing && app.info.fresh !== "y" && !app.pretend; text: "Take the tour"; onClicked: app.leave("tour") }
            Btn { readonly property bool tour: app.phase === "done" && app.info.fresh === "y" && !app.removing; visible: btns.ended; main: true; text: tour ? "Show me round" : "Close"; onClicked: app.leave(tour ? "tour" : "close") }
        }
    }
}
