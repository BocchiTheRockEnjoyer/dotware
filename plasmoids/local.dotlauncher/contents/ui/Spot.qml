import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.plasma5support as P5Support
import org.kde.notificationmanager as NM
import org.kde.taskmanager as TaskManager

// Dot Search: floats over the dimmed desktop. It opens with the apps you use most and your latest files; once you type, it
// lists the matches, each with an icon and where it came from, and a preview of the one you're on beside them
// (framework-dots-peek looks into files and folders). It uses the same search engines as KRunner (apps, windows, settings, the
// calculator, files...). The best match finishes your word, faintly (Tab takes it). Open browser tabs come from KDE's Plasma Integration add-on (when the browser has
// it), and bookmarks are read from the default browser's profile (Firefox-based ones) by framework-dots-bookmarks.
// Recent files and folders come from KDE's activity history (framework-dots-recent); before anything is typed, the
// latest few are listed under the apps. Under the web search, rows search sites directly (YouTube, Amazon...); each site has a keyword
// ("yt lofi") that puts it first. The sites are in ~/.config/framework-dots/search-sites, one per line:
// keyword  Name  https://address-with-%s-where-the-words-go
// Slack: workspaces, plus the channels and people listed in ~/.config/framework-dots/slack-links (framework-dots-slack)
// open straight in the Slack app.
// Clipboard: "clip" lists what you've copied lately (Plasma's own clipboard history, read only when asked), "clip"
// and a few words finds one; Enter copies it again.
// Money: "10 usd in eur", "€25 to gbp" or "50 chf" converts with the European Central Bank's daily rates
// (framework-dots-rates fetches them only when money is typed, and keeps them for the day); unit conversions are KRunner's,
// rounded to read well. Quiet: "quiet 1h", "quiet until 3pm", "quiet tomorrow" or "quiet off" for Do Not Disturb.
// Timers: "timer 10m tea", "focus 50", "focus break", "stopwatch" (and "... stop") run the Dot Focus Timer widget.
// Looks: "look" lists the looks saved in Dot Settings (and the ready-made ones), "look night" switches to one.
// Quick answers, read from this computer by framework-dots-answer when one of these is typed (Enter copies it): "ip", "uptime",
// "disk", "battery", "memory", "cpu" (or "temp"), "version", "wifi". "quit firefox" (or kill, close) asks a program to close.
// Windows: "win" lists every open window on every desktop, most recent first; "win" and words finds one; Enter goes there.
// It learns: what you open after typing something moves up the next time you type the same start (framework-dots-picks
// keeps the list on this computer; picks fade over a few weeks, and Dot Settings can forget them all).
// Contacts come from a phone paired with KDE Connect (framework-dots-contacts): "Call Sam" opens the phone's dialer with
// the number, "text sam running late" sends that text through the phone (only on Enter, and the top line shows it). Opened by the widget's shortcut (Alt+Space), and, if chosen at install, by
// typing on the desktop: whatever was typed is waiting in ~/.cache/framework-dots/search when it opens.
Kicker.DashboardWindow {
    id: spot
    readonly property string hm: ({ "12": "h:mm AP", "24": "HH:mm" })[owner.cfg.hours] || Qt.locale().timeFormat(Locale.ShortFormat)      // 12 or 24 hours (Dot Settings), or as KDE has it
    required property var owner
    signal done()
    backgroundColor: "transparent"
    keyEventProxy: input
    property var rows: []               // [{ m, i, title, sub, group, verb, label, first }], or { mark, url } for bookmarks
    property var marks: []              // the browser's bookmarks: [[title, url]], most used first
    property var recent: []             // recently used files and folders: [[path, is folder, where]], newest first
    // sites to search directly; ~/.config/framework-dots/search-sites replaces this list when it exists
    readonly property var siteDefaults: [
        ["yt", "YouTube", "https://www.youtube.com/results?search_query=%s"],
        ["am", "Amazon", "https://www.amazon.com/s?k=%s"],
        ["gh", "GitHub", "https://github.com/search?q=%s&type=repositories"],
        ["r", "Reddit", "https://www.reddit.com/search/?q=%s"],
        ["sp", "Spotify", "https://open.spotify.com/search/%s"],
        ["eb", "eBay", "https://www.ebay.com/sch/i.html?_nkw=%s"],
        ["w", "Wikipedia", "https://en.wikipedia.org/w/index.php?search=%s"],
        ["aw", "Arch Wiki", "https://wiki.archlinux.org/index.php?search=%s"]]
    property var sites: siteDefaults
    property var slack: []              // Slack shortcuts: [[name, slack:// link, where]]
    property var contacts: []           // the phone's contacts: [[name, [[number, kind]], device, reachable]]
    property var picks: []              // what was opened before: [[typed, id, score]] (framework-dots-picks)
    property var clips: []              // the clipboard history, newest first (only after "clip" is typed)
    property bool clipAsked: false
    property var looks: null            // the names of the looks in Dot Settings (only after "look" is typed)
    property var rates: null            // exchange rates against the euro: { date, rates: { USD: 1.07, ... } }
    property bool ratesAsked: false
    property int pick: 0
    // The mouse picks a row only once it really moves: not when the popup opens under it, or the list changes beneath it
    property point lastMouse: Qt.point(-1, -1)
    readonly property var top: rows.length ? rows[pick] : null
    property int most: 8                // as many rows as fit above the key hints
    property int mostRecent: 5          // and recent files, before anything is typed
    readonly property int appCount: 6
    property int tiles: 0               // how many of the rows, from the first, are app tiles (only before anything is typed)
    property var peeks: ({})            // what's in the files looked at so far: { path: what framework-dots-peek said }
    onTopChanged: { var p = pathOf(top); if (owner.cfg.preview && p && peeks[p] === undefined) look.restart() }
    // arrows: along the apps, and down into the list
    function step(dx, dy) {
        if (pick < tiles) { if (dy > 0) pick = Math.min(tiles, rows.length - 1); else pick = Math.max(0, Math.min(tiles - 1, pick + dx)) }
        else if (dy) pick = pick + dy < tiles ? (tiles ? 0 : pick) : Math.max(0, Math.min(rows.length - 1, pick + dy))
    }
    function hover(item, mouse, k) {
        var g = item.mapToGlobal(mouse.x, mouse.y)
        if (lastMouse.x >= 0 && (Math.abs(g.x - lastMouse.x) > 1 || Math.abs(g.y - lastMouse.y) > 1)) pick = k
        lastMouse = g
    }
    // ---- how a row looks ----
    readonly property var icons: ({ "TAB": "internet-web-browser-symbolic", "BOOKMARK": "bookmarks-symbolic", "SEARCH": "edit-find-symbolic", "WEB": "internet-web-browser-symbolic", "CLIPBOARD": "edit-paste-symbolic",
        "QUIET": "notifications-disabled-symbolic", "LOOK": "preferences-desktop-theme-global-symbolic", "QUIT": "application-exit-symbolic", 
        "SYSTEM": "dialog-information-symbolic", "COMMAND": "utilities-terminal-symbolic" })
    // and the ones the icon theme has no dots for
    readonly property var calc: ["..#######..", ".#.......#.", ".#.#####.#.", ".#.......#.", ".#.#.#.#.#.", ".#.......#.", ".#.#.#.#.#.", ".#.......#.", ".#.#.#.#.#.", ".#.......#.", "..#######.."]
    readonly property var glyphs: ({ "MATHS": calc, "CONVERT": calc, "MONEY": calc,
        "TIMER": ["....###....", ".....#.....", "...#####...", "..#.....#..", ".#...#...#.", ".#...#...#.", ".#...###.#.", ".#.......#.", "..#.....#..", "...#####...", "..........."],
        "CONTACT": ["....###....", "...#...#...", "...#...#...", "...#...#...", "....###....", "...........", "..#######..", ".#.......#.", "#.........#", "#.........#", "###########"],
        "SLACK": ["...#...#...", "...#...#...", "...#...#...", "###########", "...#...#...", "...#...#...", "...#...#...", "###########", "...#...#...", "...#...#...", "...#...#..."] })
    component RowIcon: Item {
        id: ri
        property var row: null
        readonly property var glyph: row && spot.glyphs[row.label] || null
        height: width
        Kirigami.Icon { anchors.fill: parent; visible: !ri.glyph; source: ri.row && !ri.glyph ? spot.iconOf(ri.row) : ""; fallback: "text-x-generic" }
        DotIcon { anchors.centerIn: parent; visible: !!ri.glyph; rows: ri.glyph || []; pitch: ri.width / 11; color: page.ink }
    }
    function iconOf(r) { return r.icon || icons[r.label] || "edit-find-symbolic" }
    // what kind it is, or where: the folder for a file, the address for a bookmark...
    readonly property var kinds: ({ "APP": "App", "SETTING": "Setting", "OPEN NOW": "Open window", "TAB": "Browser tab", "MATHS": "Maths", "CONVERT": "Conversion", "COMMAND": "Command", "WEB": "Web", "SEARCH": "Web", "TIMER": "Timer", "QUIET": "Do Not Disturb", "LOOK": "Look" })
    function whereOf(r) {
        if (kinds[r.label]) return kinds[r.label]
        if (r.file) return r.sub.replace(/^~\//, "").replace(/(.)\/(?=.)/g, "$1 / ")
        return r.sub || r.label.charAt(0) + r.label.slice(1).toLowerCase()
    }
    function verbOf(r) { return r.verb && ["Open", "Go to", "Copy", "Search"].indexOf(r.verb) < 0 ? r.verb + " " : "" }
    // the title, with what you typed in the accent colour; opening goes without saying
    function lit(r) {
        var t = String(r.title), q = input.text.trim(), k = q ? t.toLowerCase().indexOf(q.toLowerCase()) : -1
        var verb = verbOf(r)
        if (k < 0 || t.toLowerCase().length !== t.length) return verb + esc(t)
        return verb + esc(t.slice(0, k)) + "<font color='" + page.accent + "'>" + esc(t.slice(k, k + q.length)) + "</font>" + esc(t.slice(k + q.length))
    }
    function pathOf(r) { return !r ? "" : r.file ? r.path : r.path || "" }
    function facts(r, p) {
        if (!p || !p.kind) return r.file ? whereOf(r) : [kinds[r.label] || "", r.sub].filter(x => x).join("  \u00b7  ")
        return [p.kind, p.w ? p.w + " \u00d7 " + p.h : "", p.count !== undefined ? p.count + (p.count === 1 ? " item" : " items") : p.size < 1024 ? p.size + " bytes" : p.size < 1048576 ? Math.round(p.size / 1024) + " KB" : gb(p.size)].filter(x => x).join("  \u00b7  ")
    }
    function changed(ms) {
        var d = new Date(ms), day = new Date(); day.setHours(0, 0, 0, 0)
        var ago = Math.ceil((day.getTime() - ms) / 86400000)
        return "Changed " + (ago <= 0 ? "today at " + Qt.formatTime(d, hm) : ago === 1 ? "yesterday" : ago < 7 ? "on " + Qt.locale().dayName(d.getDay()) : d.toLocaleDateString(Qt.locale(), Locale.ShortFormat))
    }
    readonly property int siteRows: Math.max(0, Math.min(3, owner.cfg.siteRows))      // site searches under the results (Dot Settings)

    function word(name) {
        var n = (name || "").toLowerCase()
        if (n.indexOf("tab") >= 0) return ["Go to", "TAB"]
        if (n.indexOf("window") >= 0) return ["Go to", "OPEN NOW"]
        if (n.indexOf("application") >= 0) return ["Open", "APP"]
        if (n.indexOf("setting") >= 0 || n === "kcms") return ["Open", "SETTING"]
        if (n.indexOf("calc") >= 0) return ["Copy", "MATHS", "="]
        if (n.indexOf("unit") >= 0) return ["Copy", "CONVERT", "="]
        if (n.indexOf("power") >= 0 || n.indexOf("session") >= 0) return ["", "SYSTEM"]
        if (n.indexOf("command") >= 0 || n.indexOf("shell") >= 0) return ["Run", "COMMAND"]
        if (n.indexOf("recent") >= 0) return ["Open", "RECENT"]
        if (n.indexOf("search") >= 0 && n.indexOf("web") < 0) return ["Open", "FILE"]
        if (n.indexOf("place") >= 0 || n.indexOf("location") >= 0) return ["Open", "PLACE"]
        if (n.indexOf("dictionary") >= 0) return ["Define", "WORD"]
        if (n.indexOf("web") >= 0) return ["", "WEB"]
        return ["", (name || "").toUpperCase()]
    }
    // bookmarks whose title or address has every word typed; a title starting with the words comes first
    function findMarks(q) {
        var words = q.toLowerCase().split(/\s+/).filter(function (w) { return w !== "" })
        if (!words.length || q.trim().length < 2) return []
        var found = []
        for (var i = 0; i < marks.length && found.length < 40; i++) {
            var t = String(marks[i][0]).toLowerCase(), u = String(marks[i][1]).toLowerCase().replace(/^[a-z]+:\/\/(www\.)?/, "")
            if (!words.every(function (w) { return t.indexOf(w) >= 0 || u.indexOf(w) >= 0 })) continue
            var lead = q.trim().toLowerCase()
            var score = t.indexOf(lead) === 0 ? 3 : (" " + t).indexOf(" " + words[0]) >= 0 ? 2 : t.indexOf(words[0]) >= 0 ? 1 : 0
            found.push({ score: score, i: i, title: marks[i][0], url: marks[i][1], host: u.split("/")[0] })
        }
        found.sort(function (a, b) { return b.score - a.score || a.i - b.i })
        return found.slice(0, 3)
    }
    // recent files and folders whose name (or folder) has every word typed; names starting with the words come first
    function findRecent(q) {
        var words = q.toLowerCase().split(/\s+/).filter(function (w) { return w !== "" }), lead = q.trim().toLowerCase()
        if (!words.length) return []
        var found = []
        for (var i = 0; i < recent.length; i++) {
            var path = String(recent[i][0]), cut = path.lastIndexOf("/"), name = path.slice(cut + 1).toLowerCase(), dir = path.slice(0, cut).toLowerCase()
            if (!words.every(function (w) { return name.indexOf(w) >= 0 || dir.indexOf(w) >= 0 })) continue
            var score = name.indexOf(lead) === 0 ? 3 : /[^a-z0-9]/.test(name) && (" " + name.replace(/[^a-z0-9]+/g, " ")).indexOf(" " + words[0]) >= 0 ? 2 : name.indexOf(words[0]) >= 0 ? 1 : 0
            found.push({ score: score, i: i })
        }
        found.sort(function (a, b) { return b.score - a.score || a.i - b.i })
        return found.slice(0, 4)
    }
    // Slack channels, people and workspaces whose name has every word typed
    function findSlack(q) {
        var words = q.toLowerCase().split(/\s+/).filter(function (w) { return w !== "" }), lead = q.trim().toLowerCase()
        if (!words.length || q.trim().length < 2) return []
        var found = []
        for (var i = 0; i < slack.length; i++) {
            var name = String(slack[i][0]).toLowerCase(), where = String(slack[i][2]).toLowerCase()
            if (!words.every(function (w) { return name.indexOf(w) >= 0 || (w.length > 2 && w === "slack") })) continue
            var score = name.indexOf(lead) === 0 ? 3 : (" " + name).indexOf(" " + words[0]) >= 0 ? 2 : 1
            found.push({ score: score, i: i })
        }
        found.sort(function (a, b) { return b.score - a.score || a.i - b.i })
        return found.slice(0, 3).map(function (f) {
            var e = slack[f.i], ws = String(e[1]).indexOf("slack://open") === 0
            return { slackLink: e[1], title: e[0], sub: ws ? "in Slack" : e[2], verb: ws ? "Open" : "Go to", label: "SLACK", score: f.score }
        })
    }
    // contacts: "sam" (call or text), "call sam", "text sam running late" (send that text)
    function findContacts(q) {
        if (!contacts.length || q.trim().length < 2) return []
        var words = q.trim().split(/\s+/), lower = words.map(function (w) { return w.toLowerCase() }), mode = ""
        if (["call", "ring", "phone"].indexOf(lower[0]) >= 0) mode = "call"
        else if (["text", "sms", "message", "msg"].indexOf(lower[0]) >= 0) mode = "text"
        var rest = mode ? words.slice(1) : words
        if (!rest.length) return []
        function matches(c, ws) {
            var parts = String(c[0]).toLowerCase().split(/[\s.,'-]+/)
            return ws.every(function (w) { w = w.toLowerCase(); return parts.some(function (p) { return p.indexOf(w) === 0 }) })
        }
        // the longest run of words that names someone; after "text", whatever follows is the message
        var people = [], used = 0
        for (var n = mode === "text" ? rest.length : Math.min(rest.length, 3); n >= 1 && !people.length; n--) {
            var ws = rest.slice(0, n)
            people = contacts.filter(function (c) { return matches(c, ws) }); used = n
        }
        if (!people.length || (!mode && used < rest.length)) return []
        var message = mode === "text" ? rest.slice(used).join(" ") : ""
        var out = []
        people.slice(0, 2).forEach(function (c, k) {
            var num = c[1][0][0], sub = c[2] && !c[3] ? "phone not connected" : (c[1][0][1] ? c[1][0][1] + " " : "") + num
            var base = { contact: true, title: c[0], sub: sub, num: num, dev: c[2], label: "CONTACT" }
            if (mode) base.lead = ""
            function row(extra) { var r = {}; for (var x in base) r[x] = base[x]; for (var y in extra) r[y] = extra[y]; return r }
            if (mode !== "text") out.push(row({ act: "call", verb: "Call", say: mode ? " \u2192 " + c[0] : "" }))
            if (mode === "text" && message) out.push(row({ act: "send", message: message, verb: "Send", title: "\u201c" + message + "\u201d to " + c[0], say: " \u2192 " + c[0] }))
            else if (mode === "text" || (!mode && k === 0)) out.push(row({ act: "sms", verb: "Text", say: mode ? " \u2192 " + c[0] : "" }))
        })
        return out.slice(0, 3).map(function (r) { r.score = mode ? 4 : String(r.title).toLowerCase().indexOf(q.trim().toLowerCase()) === 0 ? 3 : 1; return r })
    }
    function fileRow(i, score) {
        var path = String(recent[i][0]), cut = path.lastIndexOf("/")
        return { file: true, path: path, title: path.slice(cut + 1), sub: String(recent[i][2] || path.slice(0, cut) || "/"), verb: "Open", label: recent[i][1] ? "FOLDER" : "RECENT", score: score, icon: recent[i][3] || (recent[i][1] ? "folder" : "text-x-generic") }
    }
    function labelled(list) { for (var k = 0; k < list.length; k++) list[k].first = k === 0 || list[k - 1].label !== list[k].label; return list }
    function siteRow(site, words, keyed) {
        return { site: true, url: site[2].replace(/%s/g, encodeURIComponent(words)), title: words + " on " + site[1], sub: "", verb: "Search",
                 label: "SEARCH", say: keyed ? " on " + site[1] : "" }
    }
    // "yt lofi": a site's keyword, then the words to search for
    function keyedSite(q) {
        var m = /^\s*(\S+)\s+(\S.*)$/.exec(q); if (!m) return null
        for (var i = 0; i < sites.length; i++) if (sites[i][0].toLowerCase() === m[1].toLowerCase()) return siteRow(sites[i], m[2].trim(), true)
        return null
    }
    // "clip", "clipboard" or "paste", then words to look for: the clipboard
    function clipMode(q) { var m = /^\s*(clip|clipboard|paste)(\s+(.*))?$/i.exec(q); return m ? (m[3] || "").trim() : null }
    function short(t, n) { t = String(t).replace(/\s+/g, " ").trim(); return t.length > n ? t.slice(0, n - 1) + "\u2026" : t }
    function findClips(q) {
        var words = q.toLowerCase().split(/\s+/).filter(function (w) { return w !== "" }), out = []
        for (var i = 0; i < clips.length && out.length < spot.most; i++) {
            var t = String(clips[i]), low = t.toLowerCase()
            if (!words.every(function (w) { return low.indexOf(w) >= 0 })) continue
            var lines = t.split("\n").filter(function (l) { return l.trim() !== "" }).length
            out.push({ clip: true, text: t, title: short(t, 90), sub: lines > 1 ? lines + " lines" : "", verb: "Copy", label: "CLIPBOARD",
                       lead: "", say: " \u2192 \u201c" + short(t, 30) + "\u201d" })
        }
        return out
    }
    // ---- numbers that read well: 3.10686 → 3.107, 1234.5678 → 1,234.57 ----
    function nice(x) {
        var a = Math.abs(x), v = a >= 1000 ? Math.round(x * 100) / 100 : a >= 1 ? Number(x.toPrecision(4)) : a > 0 ? Number(x.toPrecision(3)) : 0
        var dec = (String(v).split(".")[1] || "").length
        return v.toLocaleString(Qt.locale(), "f", Math.min(dec, 6))
    }
    // KRunner's "3.10686 miles (mi)": rounded, with the unit's symbol kept for the list
    function tidyUnit(row) {
        var t = String(row.title), sym = /\s+\(([^)]*)\)$/.exec(t)
        if (sym) t = t.slice(0, sym.index)
        var m = /-?\d[\d.,\u00a0\u202f]*/.exec(t); if (!m) return row             // the number: first ("3.1 miles") or after the name ("Mach 0.13")
        var n = Number.fromLocaleString(Qt.locale(), m[0].replace(/[\u00a0\u202f]/g, Qt.locale().groupSeparator || ",")); if (isNaN(n)) return row
        row.copyText = nice(n); row.title = t.slice(0, m.index) + nice(n) + t.slice(m.index + m[0].length); row.sub = sym ? sym[1] : ""
        row.say = " = " + row.title                                       // the sentence keeps to the answer
        return row
    }
    // ---- money ----
    readonly property var ecb: ["EUR", "USD", "JPY", "BGN", "CZK", "DKK", "GBP", "HUF", "PLN", "RON", "SEK", "CHF", "ISK", "NOK", "TRY", "AUD", "BRL",
                                "CAD", "CNY", "HKD", "IDR", "ILS", "INR", "KRW", "MXN", "MYR", "NZD", "PHP", "SGD", "THB", "ZAR"]
    readonly property var signs: ({ "$": "USD", "\u20ac": "EUR", "\u00a3": "GBP", "\u00a5": "JPY", "\u20b9": "INR" })
    function code(c) { if (!c) return ""; return signs[c] || c.toUpperCase() }
    // "10 usd in eur", "$10", "€25 to gbp", "50 chf": { amount, from, to } or null
    function money(q) {
        var m = /^\s*([$\u20ac\u00a3\u00a5\u20b9])?\s*(\d[\d,]*(?:\.\d+)?)\s*([a-z]{3}|[$\u20ac\u00a3\u00a5\u20b9])?\s*(?:(?:in|to|as|into|=)\s*([a-z]{3}|[$\u20ac\u00a3\u00a5\u20b9]))?\s*$/i.exec(q)
        if (!m || (m[1] && m[3])) return null
        var from = code(m[1] || m[3]), to = code(m[4])
        if (ecb.indexOf(from) < 0 || (to && ecb.indexOf(to) < 0)) return null
        return { amount: parseFloat(m[2].replace(/,/g, "")), from: from, to: to }
    }
    function findMoney(q) {
        var mo = money(q); if (!mo) return []
        if (!ratesAsked) { ratesAsked = true; rateList.connectSource(rateList.cmd()) }
        var r = rates && rates.rates; if (!r || !r[mo.from]) return []
        var home = Qt.locale().currencySymbol(Locale.CurrencyIsoCode)
        var to = mo.to ? [mo.to] : [home, "EUR", "USD", "GBP"].filter(function (c, k, a) { return c && c !== mo.from && a.indexOf(c) === k && r[c] }).slice(0, 3)
        var day = new Date(rates.date + "T12:00:00")
        return to.filter(function (c) { return r[c] }).map(function (c) {
            var v = mo.amount / r[mo.from] * r[c], txt = v >= 0.01 ? v.toLocaleString(Qt.locale(), "f", 2) : nice(v)
            return { conv: true, copyText: txt, title: txt + " " + c, say: " = " + txt + " " + c, sub: "ECB rate of " + Qt.formatDate(day, "d MMM"), verb: "Copy", label: "MONEY", eq: true }
        })
    }
    // ---- timers, run by the Dot Focus Timer widget ----
    // "1h30", "1.5h", "90", "25m", "30s" at the start: { min, rest } (rest: what's left, "tea"); null if there's no length.
    // The letters only count as a unit on their own: "10 ham" is 10 minutes for ham, not 10 hours.
    function duration(t) {
        var m = /^(?:(\d+(?:\.\d+)?)\s*h(?:rs?|ours?)?(?![a-z]))?\s*(?:(\d+(?:\.\d+)?)(?:\s*m(?:ins?|inutes?)?(?![a-z])|(?!\s*s(?:ecs?|econds?)?(?![a-z]))(?![a-z\d.])))?\s*(?:(\d+)\s*s(?:ecs?|econds?)?(?![a-z]))?\s*(.*)$/i.exec(t)
        if (!m || (!m[1] && !m[2] && !m[3])) return null
        var sec = Math.round(parseFloat(m[1] || 0) * 3600 + parseFloat(m[2] || 0) * 60 + parseFloat(m[3] || 0))
        return sec >= 1 && sec <= 36000 ? { min: sec / 60, rest: m[4].trim() } : null
    }
    function findTimer(q) {
        var m = /^\s*(timer|focus|pomodoro|stopwatch)\b\s*(.*)$/i.exec(q); if (!m) return []
        var kind = m[1].toLowerCase() === "pomodoro" ? "focus" : m[1].toLowerCase(), rest = m[2].trim(), stop = /^(stop|off|cancel|reset|end)$/i.test(rest)
        function row(cmd, title) {
            var say = stop ? "stop" : cmd.min ? minText(cmd.min) + (cmd.label ? " for " + cmd.label : cmd.brk ? " break" : "") : "start"
            return { timer: cmd, title: title, sub: "", verb: stop ? "" : "Start", label: "TIMER", lead: "", say: " \u2192 " + say }
        }
        if (stop) return [row({ do: "stop", what: kind }, kind === "focus" ? "Stop the focus round" : kind === "timer" ? "Stop the timer" : "Stop the stopwatch")]
        if (kind === "stopwatch") return [row({ do: "stopwatch" }, "the stopwatch")]
        var d = duration(rest)
        if (kind === "focus") {
            if (/^break$/i.test(rest)) return [row({ do: "focus", min: 5, brk: true }, "a 5 min break")]
            if (d) { var fm = Math.max(1, Math.round(d.min)); return [row({ do: "focus", min: fm }, "a " + minText(fm) + " focus round")] }
            return [25, 50, 15].map(function (n) { return row({ do: "focus", min: n }, "a " + n + " min focus round") })
        }
        var label = d ? d.rest : rest
        var lens = d ? [d.min] : [5, 10, 25]
        return lens.map(function (n) { return row({ do: "timer", min: n, label: label }, "a " + minText(n) + " timer" + (label ? " for " + label : "")) })
    }
    function minText(n) {
        var s = Math.round(n * 60), h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60
        return [h ? h + " h" : "", m ? m + " min" : "", s % 60 ? s % 60 + " s" : ""].filter(x => x).join(" ")
    }
    function sendTimer(cmd) {
        var c = {}; for (var k in cmd) c[k] = cmd[k]; c.at = Date.now()
        var js = 'var n = 0; panels().concat(desktops()).forEach(function (c) { c.widgets("local.dottimer").forEach(function (w) { w.currentConfigGroup = ["General"]; w.writeConfig("remote", ' + JSON.stringify(JSON.stringify(c)) + '); n++ }) }); print(n)'
        osd.connectSource("r=$(busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s " + qq(js) + " 2>/dev/null); case \"$r\" in *'\"0\"'*|'') busctl --user call org.kde.plasmashell /org/kde/osdService org.kde.osdService showText ss clock 'Add the Dot Focus Timer widget for timers' ;; esac >/dev/null 2>&1 # " + Date.now())
    }
    // ---- open windows, on every desktop ----
    function findWindows(q) {
        var m = /^\s*(win|window|windows)\b\s*(.*)$/i.exec(q); if (!m) return null
        var words = m[2].toLowerCase().split(/\s+/).filter(function (w) { return w !== "" }), out = [], cur = desktops.currentDesktop
        for (var i = 0; i < wins.count && out.length < spot.most; i++) {
            var ix = wins.makeModelIndex(i)
            if (!wins.data(ix, TaskManager.AbstractTasksModel.IsWindow)) continue
            var title = String(wins.data(ix, Qt.DisplayRole) || ""), app = String(wins.data(ix, TaskManager.AbstractTasksModel.AppName) || "")
            if (!title || /plasmashell/i.test(String(wins.data(ix, TaskManager.AbstractTasksModel.AppId) || ""))) continue
            var hay = (title + " " + app).toLowerCase()
            if (!words.every(function (w) { return hay.indexOf(w) >= 0 })) continue
            var on = wins.data(ix, TaskManager.AbstractTasksModel.VirtualDesktops) || [], where = ""
            if (on.length === 1 && on[0] !== cur) { var k = desktops.desktopIds.indexOf(on[0]); if (k >= 0) where = desktops.desktopNames[k] }
            if (wins.data(ix, TaskManager.AbstractTasksModel.IsMinimized)) where = where ? where + ", minimised" : "minimised"
            out.push({ win: true, at: i, title: title, sub: (app && app !== title ? app : "") + (app && app !== title && where ? " \u00b7 " : "") + where, verb: "Go to", label: "WINDOW", icon: wins.data(ix, Qt.DecorationRole), lead: "", say: " \u2192 " + short(title, 30) })
        }
        return out
    }
    // ---- looks: a whole setup under one name (Dot Settings) ----
    function findLooks(q) {
        var m = /^\s*looks?\b\s*(.*)$/i.exec(q); if (!m) return []
        if (!looks) { looks = []; lookList.connectSource(lookList.cmd()) }
        var t = m[1].trim().toLowerCase(), hits = looks.filter(function (n) { return n.toLowerCase().indexOf(t) >= 0 })
        function first(n) { return n.toLowerCase().indexOf(t) === 0 }      // names that start with it, then the rest, each in Dot Settings' order
        hits = hits.filter(first).concat(hits.filter(function (n) { return !first(n) }))
        return hits.slice(0, most).map(function (n) { return { look: n, title: n, sub: "", verb: "Switch to", label: "LOOK", lead: "", say: " \u2192 " + short(n, 30) } })
    }
    // ---- quiet: Do Not Disturb for a while ----
    function timeText(d) {
        var t = Qt.formatTime(d, hm), now = new Date()
        return d.toDateString() === now.toDateString() ? t : d.getTime() - now.getTime() < 2 * 86400000 ? "tomorrow " + t : Qt.formatDate(d, "ddd") + " " + t
    }
    readonly property bool quietNow: { var t = nm.notificationsInhibitedUntil; return !!t && !isNaN(t.getTime()) && t.getTime() > Date.now() }
    function findQuiet(q) {
        var m = /^\s*(quiet|dnd|do not disturb)\b\s*(.*)$/i.exec(q); if (!m) return []
        var rest = m[2].trim().toLowerCase(), now = new Date(), out = []
        function row(until, title) { return { quiet: true, until: until, title: title, sub: "", verb: until ? "Turn on" : "Turn", label: "QUIET", lead: "", say: " \u2192 " + (until ? "until " + timeText(until) : "off") } }
        function morning() { var d = new Date(now); d.setDate(d.getDate() + 1); d.setHours(8, 0, 0, 0); return d }
        var dur = /^(?:for\s+)?(\d+(?:\.\d+)?)\s*(m|mins?|minutes?|h|hrs?|hours?)$/.exec(rest)
        var at = /^(?:until|till|til|to)?\s*(\d{1,2})(?::(\d\d))?\s*(am|pm)?$/.exec(rest)
        if (rest === "") {
            out.push(row(new Date(now.getTime() + 3600000), "Do Not Disturb for an hour, until " + timeText(new Date(now.getTime() + 3600000))))
            out.push(row(morning(), "Do Not Disturb until " + timeText(morning())))
        } else if (/^(off|stop|end|no)$/.test(rest)) {
        } else if (/^(tomorrow|morning|tonight|night)$/.test(rest)) {
            out.push(row(morning(), "Do Not Disturb until " + timeText(morning())))
        } else if (dur) {
            var mins = parseFloat(dur[1]) * (dur[2][0] === "h" ? 60 : 1)
            if (mins > 0 && mins <= 7 * 1440) { var d = new Date(now.getTime() + mins * 60000); out.push(row(d, "Do Not Disturb for " + (mins >= 60 ? nice(mins / 60) + (mins === 60 ? " hour" : " hours") : Math.round(mins) + " min") + ", until " + timeText(d))) }
        } else if (at && rest !== "") {
            var h = Number(at[1]), mi = Number(at[2] || 0), ap = at[3]
            if (h <= 23 && mi <= 59 && (!ap || (h >= 1 && h <= 12))) {
                if (ap === "pm" && h < 12) h += 12
                if (ap === "am" && h === 12) h = 0
                var t = new Date(now); t.setHours(h, mi, 0, 0)
                if (!ap && h <= 12) { var t2 = new Date(now); t2.setHours(h === 12 ? 12 : h + 12, mi, 0, 0); if (t <= now && t2 > now) t = t2 }    // "3" after 3 am means 3 pm
                if (t <= now) t.setDate(t.getDate() + 1)
                out.push(row(t, "Do Not Disturb until " + timeText(t)))
            }
        }
        if (quietNow || /^(off|stop|end|no)$/.test(rest)) out.push(row(0, "Do Not Disturb off" + (quietNow ? " (on until " + timeText(nm.notificationsInhibitedUntil) + ")" : "")))
        return out
    }
    // ---- quick answers ----
    property var answers: ({})          // what framework-dots-answer said since Dot Search opened: { ip: {...}, apps: {...} }
    property var answerAsked: ({})
    readonly property var askWords: [
        [/^(my\s+)?ip(\s+address)?$|^ip\s*addr$/, "ip"], [/^(uptime|up\s*time)$/, "uptime"],
        [/^(disks?|disk\s+space|storage|free\s+space|df)$/, "disk"], [/^(battery|battery\s+health)$/, "battery"],
        [/^(memory|mem|ram)$/, "memory"], [/^(cpu|load|temps?|temperature|cpu\s+temp)$/, "cpu"],
        [/^(version|kernel|uname|plasma\s+version)$/, "version"], [/^(wifi|wi-fi|ssid)$/, "wifi"]]
    function ask(key) {
        if (answerAsked[key]) return
        answerAsked[key] = true
        answerSrc.connectSource("python3 \"$HOME/.local/bin/framework-dots-answer\" " + key + " 2>/dev/null # " + key + " " + Date.now())
    }
    function gb(b) { var g = b / 1073741824; return g >= 1000 ? (g / 1024).toFixed(1) + " TB" : g >= 10 ? Math.round(g) + " GB" : g >= 1 ? g.toFixed(1) + " GB" : Math.round(b / 1048576) + " MB" }
    function span(sec) {
        var m = Math.floor(sec / 60), d = Math.floor(m / 1440), h = Math.floor(m % 1440 / 60)
        return d ? d + (d === 1 ? " day " : " days ") + h + " h" : h ? h + " h " + m % 60 + " min" : m + " min"
    }
    function findAnswers(q) {
        var t = q.trim().toLowerCase(), key = ""
        for (var i = 0; i < askWords.length; i++) if (askWords[i][0].test(t)) { key = askWords[i][1]; break }
        if (!key) return []
        ask(key)
        var a = answers[key]; if (!a) return []
        function row(title, sub, say, copy) { return { answer: true, title: title, sub: sub || "", say: " \u2192 " + say, copyText: copy === undefined ? title : copy, verb: "Copy", label: "SYSTEM", lead: "", eq: true } }
        if (key === "ip") return (a.addrs || []).length ? a.addrs.map(x => row(x[1], (x[2] ? x[2] + " \u00b7 " : "") + x[0], x[1])) : [row("Not connected", "", "not connected", "")]
        if (key === "uptime") { var since = new Date(Date.now() - a.up * 1000); return [row("Up " + span(a.up), "since " + since.toLocaleDateString(Qt.locale(), Locale.ShortFormat) + " " + Qt.formatTime(since, hm), "up " + span(a.up))] }
        if (key === "disk") return (a.disks || []).map(x => row(gb(x[2] - x[1]) + " free of " + gb(x[2]), x[0] + " \u00b7 " + Math.round(x[1] / x[2] * 100) + "% used", gb(x[2] - x[1]) + " free" + (a.disks.length > 1 ? " on " + x[0] : "")))
        if (key === "battery") {
            if (a.pct === undefined) return [row("No battery", "", "no battery", "")]
            var ch = a.state === "charging" || a.state === "fully-charged", lm = /([\d.]+)\s*(\w+)/.exec(a.left || ""), mins = lm ? parseFloat(lm[1]) * (/^h/.test(lm[2]) ? 60 : /^d/.test(lm[2]) ? 1440 : /^s/.test(lm[2]) ? 1 / 60 : 1) : 0
            var left = mins >= 1 ? span(mins * 60) : ""
            return [row(a.pct + "%" + (ch ? ", charging" : ""), (left ? left + (ch ? " to full" : " left") + " \u00b7 " : "") + (a.watts ? parseFloat(a.watts).toFixed(1) + " W" : "") + (a.health ? " \u00b7 health " + a.health + "%" : ""),
                        a.pct + "%" + (left ? ", " + left + (ch ? " to full" : " left") : ""), a.pct + "%")]
        }
        if (key === "memory") return [row(gb(a.used) + " of " + gb(a.total) + " used", a.swaptotal ? "swap " + gb(a.swap) + " of " + gb(a.swaptotal) : "", gb(a.used) + " of " + gb(a.total) + " used")]
        if (key === "cpu") { var c = a.use + "% busy" + (a.temp !== null ? ", " + a.temp + "\u00b0C" : ""); return [row(c, a.ghz ? a.ghz + " GHz" : "", c)] }
        if (key === "version") { var v = a.os + ", Plasma " + a.plasma; return [row(v, "Linux " + a.kernel + (a.dotware ? " \u00b7 Dotware " + a.dotware : ""), v, v + ", Linux " + a.kernel + (a.dotware ? ", Dotware " + a.dotware : ""))] }
        if (key === "wifi") return a.name ? [row(a.name + ", signal " + a.signal + "%", a.rate, a.name + ", " + a.signal + "%", a.name)] : [row("Not on Wi-Fi", "", "not on Wi-Fi", "")]
        return []
    }
    // "quit firefox", "kill steam", "close spectacle": your programs with that name, each asked to close
    function findQuit(q) {
        var m = /^\s*(quit|kill|close|force\s+quit)\s+(.+)$/i.exec(q); if (!m) return []
        ask("apps")
        var list = answers.apps && answers.apps.apps; if (!list) return []
        var words = m[2].toLowerCase().split(/\s+/).filter(w => w !== "")
        return list.filter(x => words.every(w => (x[0] + " " + x[3]).toLowerCase().indexOf(w) >= 0)).slice(0, 5).map(x => ({
            quitApp: true, name: x[3], pids: x[1], title: "Quit " + x[0], sub: x[1].length + (x[1].length === 1 ? " process" : " processes") + " \u00b7 " + gb(x[2]),
            verb: "", label: "QUIT", lead: "", say: " \u2192 quit " + x[0] }))
    }
    function setQuiet(until) {
        nm.notificationsInhibitedUntil = until ? new Date(until) : undefined
        nm.save()
        osd.connectSource("busctl --user call org.kde.plasmashell /org/kde/osdService org.kde.osdService showText ss " + (until ? "notifications-disabled " + qq("Quiet until " + timeText(new Date(until))) : "notifications " + qq("Notifications back on")) + " >/dev/null 2>&1 # " + Date.now())
    }
    function qq(t) { return "'" + String(t).replace(/'/g, "'\\''") + "'" }
    // what a row opens, the same each time it shows up; nothing for rows that change (maths, windows, a text to send)
    function ident(r) {
        if (!r) return ""
        if (r.file) return "FILE:" + r.path
        if (r.mark) return "MARK:" + r.url
        if (r.slackLink) return "SLACK:" + r.slackLink
        if (r.contact) return r.act === "send" ? "" : "CONTACT:" + r.act + ":" + r.title
        if (r.m && !r.eq && r.label !== "OPEN NOW") return r.label + ":" + r.title
        return ""
    }
    // how often this was opened after typing the same start (either one starting the other); the exact words count double
    function learned(r, q) {
        var id = ident(r), t = q.trim().toLowerCase(), n = 0
        if (!id || !t) return 0
        for (var i = 0; i < picks.length; i++) {
            var p = picks[i]; if (p[1] !== id) continue
            if (p[0] === t) n += 2 * p[2]
            else if (p[0].indexOf(t) === 0 || t.indexOf(p[0]) === 0) n += p[2]
        }
        return n
    }
    // the rows opened before go first, most opened first; the rest keep their order
    function favour(list, q) {
        if (!picks.length || (list.length && list[0].score === 4)) return list     // "call sam": the contact stays first
        var keyed = list.map(function (r, k) { return { r: r, k: k, n: learned(r, q) } })
        keyed.sort(function (a, b) { return (b.n >= 0.5 ? b.n : 0) - (a.n >= 0.5 ? a.n : 0) || a.k - b.k })
        return keyed.map(function (x) { return x.r })
    }
    function rebuild() {
        var out = [], q = input.text
        var cfg = owner.cfg
        if (q.trim() === "") {                                         // nothing typed yet: the latest files and folders
            var had = {}
            for (var a = 0; a < 2 && cfg.appsEmpty; a++) {              // the apps used most, then the launcher's favourites until the row is full
                var from = a ? favourites : popular
                for (var b = 0; b < from.count && out.length < appCount; b++) {
                    var ap = from.objectAt(b); if (!ap || !ap.title || had[ap.title]) continue
                    had[ap.title] = true; out.push({ m: from.model, i: b, title: ap.title, sub: ap.sub, icon: ap.icon, verb: "Open", label: "APP" })
                }
            }
            tiles = out.length
            for (var n = 0; n < recent.length && n < mostRecent && cfg.recentEmpty; n++) { var fr0 = fileRow(n, 0); fr0.label = "RECENT"; out.push(fr0) }
            rows = labelled(out)
            pick = Math.min(pick, Math.max(0, out.length - 1))
            return
        }
        tiles = 0
        var cm = cfg.searchClip ? clipMode(q) : null
        if (cm !== null) {                                            // only the clipboard
            if (!clipAsked) { clipAsked = true; clipList.connectSource(clipList.cmd()) }
            out = findClips(cm)
            rows = labelled(out)
            pick = Math.min(pick, Math.max(0, out.length - 1))
            return
        }
        // "win ...", "quiet ...", "timer ...": only those (and when they find nothing, the usual search, e.g. Window settings)
        var only = cfg.searchWindows ? findWindows(q) || [] : []
        if (!only.length) only = (cfg.searchQuiet ? findQuiet(q) : []).concat(cfg.searchTimers ? findTimer(q) : []).concat(cfg.searchQuit ? findQuit(q) : []).concat(cfg.searchLooks ? findLooks(q) : [])
        if (only.length) { rows = labelled(only); pick = Math.min(pick, only.length - 1); return }
        var cash = cfg.searchMoney ? findMoney(q) : []
        var web = browser.search && q.trim() !== ""                 // the last row searches the web in your browser
        var found = findMarks(q), files = findRecent(q), keyedNow = !!keyedSite(q), slk = findSlack(q), ppl = cfg.searchContacts ? findContacts(q) : []
        var most = spot.most - (web ? 1 : 0) - found.length - files.length - slk.length - ppl.length - (keyedNow ? 1 : Math.min(2, sites.length, siteRows))   // room for site rows
        for (var i = 0; i < groups.count && out.length < most; i++) {
            var g = groups.objectAt(i); if (!g || !g.m) continue
            var w = word(g.m.name), cap = out.length === 0 ? Math.max(3, most - 3) : 3, shown = 0
            if (web && w[1] === "WEB") continue                          // KDE's web search: the browser's own replaces it
            for (var j = 0; j < g.count && out.length < most; j++) {
                var r = g.objectAt(j); if (!r || !r.title) continue
                if (w[1] === "OPEN NOW" && r.title === "plasmashell") continue     // the desktop and panels themselves
                var row = { m: g.m, i: j, title: r.title, sub: r.sub, verb: w[0], label: w[1], eq: !!w[2], first: shown === 0, icon: r.icon, path: r.path }
                if (w[1] === "CONVERT") { if (cash.length) continue; row = tidyUnit(row) }      // our money rows replace KRunner's
                if (shown >= cap && learned(row, q) < 0.5) continue                // past a few per engine, only ones opened before
                out.push(row)
                shown++
            }
        }
        var bm = found.map(function (f, k) { return { mark: true, url: f.url, title: f.title, sub: f.host, verb: "Open", label: "BOOKMARK", first: k === 0 } })
        // a bookmark whose title starts with what's typed goes first, unless the best result already does too
        var lead = q.trim().toLowerCase(), topStarts = out.length && String(out[0].title).toLowerCase().indexOf(lead) === 0
        out = found.length && found[0].score === 3 && !topStarts ? bm.concat(out) : out.concat(bm)
        var fr = files.map(function (f) { return fileRow(f.i, f.score) })
        out = files.length && files[0].score === 3 && !topStarts && !(found.length && found[0].score === 3) ? fr.concat(out) : out.concat(fr)
        out = slk.length && slk[0].score === 3 && !topStarts ? slk.concat(out) : out.concat(slk)
        out = ppl.length && (ppl[0].score === 4 || (ppl[0].score === 3 && !topStarts)) ? ppl.concat(out) : out.concat(ppl)
        out = favour(out, q)
        out = (cfg.searchAnswers ? findAnswers(q) : []).concat(cash.concat(out))
        var keyed = keyedSite(q)
        if (keyed) out = [keyed].concat(out)
        out = labelled(out)
        if (web) out.push({ web: true, title: q.trim() + " in " + browser.name, sub: "", verb: "Search", label: "WEB", first: true, say: " in " + browser.name })
        // the space that's left: search a few sites for the same words
        if (!keyed && q.trim() !== "") for (var k = 0; k < sites.length && k < siteRows && out.length < spot.most; k++) {
            var sr = siteRow(sites[k], q.trim(), false); sr.first = k === 0; out.push(sr)
        }
        rows = out
        pick = Math.min(pick, Math.max(0, out.length - 1))
    }
    function run(k) {
        var r = rows[k]; if (!r) return
        var id = ident(r)
        if (id && input.text.trim()) learn.connectSource("python3 \"$HOME/.local/bin/framework-dots-picks\" add " + qq(input.text) + " " + qq(id) + " >/dev/null 2>&1 # " + Date.now())
        if (r.quiet) { setQuiet(r.until); done(); return }
        if (r.timer) { sendTimer(r.timer); done(); return }
        if (r.look) { browser.connectSource("setsid -f \"$HOME/.local/bin/framework-dots-settings\" look use " + qq(r.look) + " >/dev/null 2>&1 # " + Date.now()); done(); return }
        if (r.win) { wins.requestActivate(wins.makeModelIndex(r.at)); done(); return }
        if (r.quitApp) {
            answerSrc.connectSource("python3 \"$HOME/.local/bin/framework-dots-answer\" quit " + qq(r.name) + " " + r.pids.join(" ") + " >/dev/null 2>&1 # quitting " + Date.now())
            osd.connectSource("busctl --user call org.kde.plasmashell /org/kde/osdService org.kde.osdService showText ss application-exit " + qq("Closing " + r.title.slice(5)) + " >/dev/null 2>&1 # " + Date.now())
            done(); return
        }
        if (r.copyText !== undefined) {
            if (r.copyText === "") { done(); return }
            browser.connectSource("python3 \"$HOME/.local/bin/framework-dots-clipboard\" copy " + qq(r.copyText) + " >/dev/null 2>&1 # " + Date.now())
            done(); return
        }
        if (r.clip) {
            // a clipboard item goes by its fingerprint, so its text never shows in a command line
            browser.connectSource("python3 \"$HOME/.local/bin/framework-dots-clipboard\" " + "again " + Qt.md5(r.text) + " >/dev/null 2>&1 # " + Date.now())
            done(); return
        }
        if (r.contact) {
            var cmd = r.act === "call" ? "kdeconnect-cli -d " + qq(r.dev) + " --share " + qq("tel:" + String(r.num).replace(/[^0-9+*#]/g, ""))
                    : r.act === "send" ? "kdeconnect-cli -d " + qq(r.dev) + " --send-sms " + qq(r.message) + " --destination " + qq(r.num)
                    : "setsid -f kdeconnect-sms --device " + qq(r.dev)
            browser.connectSource(cmd + " >/dev/null 2>&1 # " + Date.now())
        }
        else if (r.slackLink) browser.connectSource("setsid -f xdg-open '" + String(r.slackLink).replace(/'/g, "") + "' >/dev/null 2>&1 # " + Date.now())
        else if (r.site) browser.connectSource("setsid -f " + (browser.exec || "xdg-open") + " '" + String(r.url).replace(/'/g, "'\\''") + "' >/dev/null 2>&1 # " + Date.now())
        else if (r.file) browser.connectSource("setsid -f xdg-open '" + String(r.path).replace(/'/g, "'\\''") + "' >/dev/null 2>&1 # " + Date.now())
        else if (r.mark) browser.connectSource("setsid -f " + browser.exec + " '" + String(r.url).replace(/'/g, "'\\''") + "' >/dev/null 2>&1 # " + Date.now())
        else if (r.web) browser.connectSource("setsid -f " + browser.exec + " --search '" + input.text.trim().replace(/'/g, "'\\''") + "' >/dev/null 2>&1 # " + Date.now())
        else r.m.trigger(r.i, "", null)
        done()
    }
    // the shortcut again while open: from typing on the desktop (text is waiting) add it; from Alt+Space, close
    function poke() { handoff.closeIfNone = true; handoff.connectSource(handoff.cmd) }
    function take(t) {
        if (t.indexOf(input.text) === 0) input.text = t                  // the helper sends everything typed so far
        else input.text += t
        input.cursorPosition = input.text.length
    }
    function esc(s) { return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }

    onKeyEscapePressed: input.text !== "" ? input.clear() : done()
    onActiveChanged: if (!active && visible) done()
    onMostRecentChanged: Qt.callLater(rebuild)
    onVisibleChanged: if (visible) { input.clear(); pick = 0; peeks = {}; ripple.still(); Qt.callLater(rebuild); lastMouse = Qt.point(-1, -1); page.opacity = 0; appear.restart(); input.forceActiveFocus(Qt.OtherFocusReason); handoff.connectSource(handoff.cmd); browser.connectSource(browser.find); recents.connectSource(recents.cmd()); siteList.connectSource(siteList.cmd()); slackList.connectSource(slackList.cmd()); people.connectSource(people.cmd()); learn.connectSource(learn.cmd()); clipAsked = false; clips = []; ratesAsked = false; answers = {}; answerAsked = {} } else runner.query = ""

    mainItem: MouseArea {
        id: page
        anchors.fill: parent
        LayoutMirroring.enabled: false; LayoutMirroring.childrenInherit: true      // the same way round in every language: only some of it would flip
        Kirigami.Theme.colorSet: Kirigami.Theme.Window
        Kirigami.Theme.inherit: false
        readonly property color ink: Kirigami.Theme.textColor
        readonly property color accent: Kirigami.Theme.highlightColor
        readonly property bool dark: { var b = Kirigami.Theme.backgroundColor; return 0.299 * b.r + 0.587 * b.g + 0.114 * b.b < 0.5 }
        // sizes follow the system font (Space Mono 9 pt), like the rest of the theme
        readonly property real pt: Kirigami.Theme.defaultFont.pointSize > 0 ? Kirigami.Theme.defaultFont.pointSize : 9
        FontMetrics { id: listMetrics; font.family: Kirigami.Theme.defaultFont.family; font.pointSize: page.pt * 1.45 }
        readonly property real rowH: listMetrics.height * 1.85
        readonly property real dotW: listMetrics.averageCharacterWidth
        onClicked: spot.done()
        Kicker.RunnerModel {
            id: runner
            appletInterface: spot.owner
            mergeResults: false             // one model per search engine, so each result knows where it came from
            // KRunner's own engines (an empty list would mean none)
            runners: ["krunner_services", "windows", "browsertabs", "krunner_systemsettings", "krunner_sessions", "krunner_powerdevil", "calculator", "unitconverter", "krunner_placesrunner", "baloosearch", "locations", "krunner_webshortcuts"]
            onCountChanged: Qt.callLater(spot.rebuild)
            onQueryingChanged: Qt.callLater(spot.rebuild)
        }
        // the results of every search engine, read through delegates (the models' roles aren't reachable from script)
        Instantiator {
            id: groups
            model: runner.count
            delegate: Instantiator {
                id: g
                required property int index
                readonly property var m: runner.modelForRow(index)
                model: m
                delegate: QtObject { required property int index; required property var model; readonly property string title: model.display || ""; readonly property string sub: model.description || ""; readonly property var icon: model.decoration; readonly property string path: /^file:\/\//.test(String(model.url || "")) && !/\.desktop$/.test(String(model.url)) ? decodeURIComponent(String(model.url).slice(7)) : "" }
                onObjectAdded: Qt.callLater(spot.rebuild)
                onObjectRemoved: Qt.callLater(spot.rebuild)
            }
            onObjectAdded: Qt.callLater(spot.rebuild)
            onObjectRemoved: Qt.callLater(spot.rebuild)
        }
        // the apps for the start: the ones used most (KDE's own count), and the launcher's favourites
        component Apps: Instantiator {
            delegate: QtObject { required property var model; readonly property string title: model.display || ""; readonly property string sub: model.description || ""; readonly property var icon: model.decoration }
            onObjectAdded: Qt.callLater(spot.rebuild)
            onObjectRemoved: Qt.callLater(spot.rebuild)
        }
        Apps { id: popular; model: Kicker.RecentUsageModel { shownItems: Kicker.RecentUsageModel.OnlyApps; ordering: 1 } }
        Apps { id: favourites; model: spot.owner.favourites }
        // a look into the file or folder you're on, once you've stayed on it a moment
        Timer { id: look; interval: 70; onTriggered: { var p = spot.pathOf(spot.top); if (p) peeker.connectSource("python3 \"$HOME/.local/bin/framework-dots-peek\" " + spot.qq(p) + " 2>/dev/null") } }
        P5Support.DataSource {
            id: peeker
            engine: "executable"
            onNewData: function (c, data) {
                disconnectSource(c)
                var p = c.slice(c.indexOf("framework-dots-peek\" ") + 21, -12).slice(1, -1).replace(/'\\''/g, "'")
                try { var all = Object.assign({}, spot.peeks); all[p] = JSON.parse(data["stdout"] || "{}"); spot.peeks = all } catch (e) {}
            }
        }
        // the default browser: Firefox-based ones (Floorp, Firefox, LibreWolf, Zen...) search with their own engine
        P5Support.DataSource {
            id: browser
            engine: "executable"
            property string name: ""
            property string exec: ""
            readonly property bool search: exec !== "" && /(floorp|firefox|librewolf|zen|waterfox|mullvad)/i.test(exec)
            readonly property string find: "d=$(xdg-settings get default-web-browser 2>/dev/null); for a in \"${XDG_DATA_HOME:-$HOME/.local/share}/applications\" \"$HOME/.local/share/flatpak/exports/share/applications\" /usr/local/share/applications /usr/share/applications /var/lib/flatpak/exports/share/applications; do if [ -n \"$d\" ] && [ -f \"$a/$d\" ]; then grep -m1 '^Name=' \"$a/$d\" | cut -d= -f2-; grep -m1 '^Exec=' \"$a/$d\" | cut -d= -f2- | sed 's/ *%[a-zA-Z]//g'; break; fi; done"
            onNewData: function (c, data) {
                disconnectSource(c)
                if (c !== find) return
                var l = (data["stdout"] || "").split("\n")
                if (l.length >= 2 && l[1]) { name = l[0] || "the browser"; exec = l[1]; bookmarks.connectSource(bookmarks.cmd()) }
            }
        }
        // the sites to search directly, if you've written your own list
        P5Support.DataSource {
            id: siteList
            engine: "executable"
            function cmd() { return "f=\"${XDG_CONFIG_HOME:-$HOME/.config}/framework-dots/search-sites\"; [ -f \"$f\" ] && echo FDSITES && cat \"$f\" # " + Date.now() }
            onNewData: function (c, data) {
                disconnectSource(c)
                var out = data["stdout"] || ""
                if (out.indexOf("FDSITES\n") !== 0) { spot.sites = spot.siteDefaults; return }
                var list = []
                out.slice(8).split("\n").forEach(function (l) {
                    l = l.trim(); if (!l || l[0] === "#") return
                    var m = /^(\S+)\s+(.+?)\s+(\S*%s\S*)$/.exec(l); if (m) list.push([m[1], m[2], m[3]])
                })
                spot.sites = list.length ? list : spot.siteDefaults
            }
        }
        // Slack workspaces and the channels you've added, read again each time Dot Search opens
        P5Support.DataSource {
            id: slackList
            engine: "executable"
            function cmd() { return "python3 \"$HOME/.local/bin/framework-dots-slack\" 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) {
                disconnectSource(c)
                try { var l = JSON.parse(data["stdout"] || "[]"); spot.slack = Array.isArray(l) ? l : [] } catch (e) { spot.slack = [] }
                Qt.callLater(spot.rebuild)
            }
        }
        // the paired phone's contacts, read again each time Dot Search opens
        P5Support.DataSource {
            id: people
            engine: "executable"
            function cmd() { return "python3 \"$HOME/.local/bin/framework-dots-contacts\" 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) {
                disconnectSource(c)
                try { var l = JSON.parse(data["stdout"] || "[]"); spot.contacts = Array.isArray(l) ? l : [] } catch (e) { spot.contacts = [] }
                Qt.callLater(spot.rebuild)
            }
        }
        // what was opened before (read each time Dot Search opens), and remembering a new pick
        P5Support.DataSource {
            id: learn
            engine: "executable"
            function cmd() { return "python3 \"$HOME/.local/bin/framework-dots-picks\" 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) {
                disconnectSource(c)
                if (c.indexOf(" add ") >= 0) return
                try { var l = JSON.parse(data["stdout"] || "[]"); spot.picks = Array.isArray(l) ? l : [] } catch (e) { spot.picks = [] }
                Qt.callLater(spot.rebuild)
            }
        }
        NM.Settings { id: nm; live: true }
        TaskManager.TasksModel {
            id: wins
            groupMode: TaskManager.TasksModel.GroupDisabled
            sortMode: TaskManager.TasksModel.SortLastActivated
            filterByVirtualDesktop: false; filterByScreen: false; filterByActivity: false
        }
        TaskManager.VirtualDesktopInfo { id: desktops }
        P5Support.DataSource { id: osd; engine: "executable"; onNewData: function (c) { disconnectSource(c) } }
        // quick answers (framework-dots-answer), asked for when one of their words is typed
        P5Support.DataSource {
            id: answerSrc
            engine: "executable"
            onNewData: function (c, data) {
                disconnectSource(c)
                var key = String(c).split("# ").pop().split(" ")[0]
                if (key === "quitting") return
                try { var a = spot.answers; a[key] = JSON.parse(data["stdout"] || "{}"); spot.answers = a; spot.answersChanged() } catch (e) {}
                Qt.callLater(spot.rebuild)
            }
        }
        // exchange rates, asked for when money is typed
        P5Support.DataSource {
            id: rateList
            engine: "executable"
            function cmd() { return "python3 \"$HOME/.local/bin/framework-dots-rates\" 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) {
                disconnectSource(c)
                try { var d = JSON.parse(data["stdout"] || "{}"); if (d && d.rates) spot.rates = d } catch (e) {}
                Qt.callLater(spot.rebuild)
            }
        }
        // the clipboard history, read when "clip" is typed
        P5Support.DataSource {
            id: clipList
            engine: "executable"
            function cmd() { return "python3 \"$HOME/.local/bin/framework-dots-clipboard\" 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) {
                disconnectSource(c)
                try { var l = JSON.parse(data["stdout"] || "[]"); spot.clips = Array.isArray(l) ? l : [] } catch (e) { spot.clips = [] }
                Qt.callLater(spot.rebuild)
            }
        }
        // the looks' names, read when "look" is typed
        P5Support.DataSource {
            id: lookList
            engine: "executable"
            function cmd() { return "\"$HOME/.local/bin/framework-dots-settings\" look json 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) {
                disconnectSource(c)
                try { spot.looks = JSON.parse(data["stdout"] || "[]").map(function (l) { return l.name }) } catch (e) { spot.looks = [] }
                Qt.callLater(spot.rebuild)
            }
        }
        // recent files and folders, read again each time Dot Search opens
        P5Support.DataSource {
            id: recents
            engine: "executable"
            function cmd() { return "python3 \"$HOME/.local/bin/framework-dots-recent\" 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) {
                disconnectSource(c)
                try { var l = JSON.parse(data["stdout"] || "[]"); spot.recent = Array.isArray(l) ? l : [] } catch (e) { spot.recent = [] }
                Qt.callLater(spot.rebuild)
            }
        }
        // the default browser's bookmarks, read again each time Dot Search opens (cached until they change)
        P5Support.DataSource {
            id: bookmarks
            engine: "executable"
            function cmd() { return "python3 \"$HOME/.local/bin/framework-dots-bookmarks\" '" + browser.exec.replace(/'/g, "") + "' 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) {
                disconnectSource(c)
                try { var l = JSON.parse(data["stdout"] || "[]"); spot.marks = Array.isArray(l) ? l : [] } catch (e) { spot.marks = [] }
                Qt.callLater(spot.rebuild)
            }
        }
        P5Support.DataSource {
            id: handoff
            engine: "executable"
            property bool closeIfNone: false
            readonly property string cmd: "f=\"${XDG_CACHE_HOME:-$HOME/.cache}/framework-dots/search\"; if [ -e \"$f\" ]; then echo FDHAND; cat \"$f\"; rm -f \"$f\"; fi"
            onNewData: function (c, data) {
                disconnectSource(c)
                var out = data["stdout"] || "", close = closeIfNone; closeIfNone = false
                if (out.indexOf("FDHAND\n") === 0) { var t = out.slice(7).replace(/\n+$/, ""); if (t) spot.take(t) }
                else if (close) spot.done()
            }
        }

        NumberAnimation { id: appear; target: page; property: "opacity"; from: 0; to: 1; duration: 160; easing.type: Easing.OutCubic }

        // the desktop shows through, evenly dimmed
        Rectangle { anchors.fill: parent; color: page.dark ? "#000000" : "#f4f4f4"; opacity: page.dark ? 0.7 : 0.8 }
        // a faint grid of dots, with a ring running out from the caret at each letter (sources/search/ripple.frag)
        ShaderEffect {
            id: ripple
            anchors.fill: parent
            readonly property vector2d size: Qt.vector2d(width, height)
            property vector2d at: Qt.vector2d(0, 0)
            property vector4d ages: Qt.vector4d(-1, -1, -1, -1)
            readonly property color ink: page.ink
            readonly property color accent: page.accent
            readonly property real cell: 14
            function drop() {
                if (Kirigami.Units.longDuration <= 1) return             // animations are off
                at = Qt.vector2d(head.x + caret.x, head.y + head.height / 2)
                ages = Qt.vector4d(0, ages.x, ages.y, ages.z)
            }
            function still() { ages = Qt.vector4d(-1, -1, -1, -1) }
            FrameAnimation {
                running: spot.visible && (ripple.ages.x >= 0 || ripple.ages.y >= 0 || ripple.ages.z >= 0 || ripple.ages.w >= 0)
                onTriggered: { var a = ripple.ages, f = v => v < 0 || v > 1.8 ? -1 : v + Math.min(0.05, frameTime); ripple.ages = Qt.vector4d(f(a.x), f(a.y), f(a.z), f(a.w)) }
            }
            fragmentShader: Qt.resolvedUrl("../shaders/ripple.frag.qsb")
        }

        // the keyboard goes here; it's never seen, the line at the top shows what's typed
        TextInput {
            id: input
            width: 1; height: 1; opacity: 0
            focus: true
            onTextChanged: { runner.query = text; spot.pick = 0; if (text !== "") ripple.drop(); Qt.callLater(spot.rebuild) }
            Keys.onUpPressed: spot.step(0, -1)
            Keys.onDownPressed: spot.step(0, 1)
            Keys.onLeftPressed: spot.step(-1, 0)
            Keys.onRightPressed: spot.step(1, 0)
            Keys.onTabPressed: if (head.ghost) { text = text + head.ghost; cursorPosition = text.length }
            Keys.onReturnPressed: spot.run(spot.pick)
            Keys.onEnterPressed: spot.run(spot.pick)
        }

        // One block, in the same place before and after you type: what's typed, then the apps and recent files, or the matches
        // with a preview beside them (where there's room for one)
        readonly property real wide: Math.min(width * 0.86, dotW * 116)
        readonly property bool side: spot.owner.cfg.preview && wide > dotW * 84
        readonly property real listW: side ? Math.round(wide * 0.56) : wide
        readonly property real edge: Math.round((width - wide) / 2)
        readonly property real pad: dotW * 1.4                     // from a row's edge to what's in it
        component Label: Text { font.family: "FD Dots"; font.pointSize: page.pt * 1.1; font.letterSpacing: 1; color: page.ink; opacity: 0.5 }
        component Words: Text { font.family: Kirigami.Theme.defaultFont.family; font.pointSize: page.pt * 1.1; color: page.ink; textFormat: Text.PlainText; elide: Text.ElideRight }

        Item {
            id: head
            x: page.edge; width: page.wide; height: typed.implicitHeight
            y: Math.round(parent.height * 0.15)
            readonly property string q: input.text
            readonly property var r: spot.top
            readonly property bool prefix: !!r && !r.say && q !== "" && r.title.toLowerCase().indexOf(q.toLowerCase()) === 0
            readonly property string ghost: prefix ? r.title.slice(q.length) : ""
            Kirigami.Icon { id: glass; x: page.pad; width: page.pt * 2.9; height: width; anchors.verticalCenter: parent.verticalCenter; source: "edit-find-symbolic"; isMask: true; color: page.ink }
            Text {
                id: typed
                x: glass.x + glass.width + page.dotW * 1.3; width: Math.min(implicitWidth, head.width - x - page.dotW)
                elide: Text.ElideLeft; textFormat: Text.PlainText
                font.family: Kirigami.Theme.defaultFont.family; font.pointSize: page.pt * 2.7; font.italic: head.q === ""
                color: page.ink; opacity: head.q === "" ? 0.42 : 1
                text: head.q === "" ? "Find something" : head.q
            }
            Rectangle {
                id: caret
                property bool blink: true
                Timer { interval: 530; running: spot.visible; repeat: true; onTriggered: caret.blink = !caret.blink }
                x: typed.x + typed.width + 2; anchors.verticalCenter: parent.verticalCenter
                width: 3; height: typed.implicitHeight * 0.78; color: page.accent; opacity: blink ? 1 : 0.3
            }
            // the rest of the best match's name (Tab takes it), or what Enter does
            Text {
                x: caret.x + caret.width + 2; width: Math.max(0, head.width - x)
                elide: Text.ElideRight; textFormat: Text.PlainText
                font: typed.font; color: page.ink; opacity: 0.35
                text: { var r = head.r; return head.q === "" ? "" : !r ? (runner.querying ? "" : "  nothing found") : head.prefix ? head.ghost : r.say || (r.eq ? " = " + r.title : "") }
            }
        }

        // ---- before you type: the apps you use most ----
        readonly property real start: head.y + head.height + rowH * 0.6
        readonly property real tileH: rowH * 2.5
        Label { id: appsLabel; visible: spot.tiles > 0; x: page.edge + page.pad; y: page.start; text: "APPS" }
        Row {
            id: tileRow
            x: page.edge; y: appsLabel.y + appsLabel.height + page.rowH * 0.25
            spacing: page.dotW * 1.4
            Repeater {
                model: spot.rows.slice(0, spot.tiles)
                MouseArea {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool on: index === spot.pick
                    width: (page.wide - (spot.appCount - 1) * tileRow.spacing) / spot.appCount; height: page.tileH
                    hoverEnabled: true
                    onPositionChanged: mouse => spot.hover(tile, mouse, index)
                    onClicked: spot.run(index)
                    Accessible.role: Accessible.Button; Accessible.name: modelData.title; Accessible.onPressAction: spot.run(index)
                    Rectangle {
                        anchors.fill: parent; radius: 8; color: Qt.rgba(page.ink.r, page.ink.g, page.ink.b, tile.on ? 0.12 : 0.05)
                        border.width: 1; border.color: tile.on ? page.accent : Qt.rgba(page.ink.r, page.ink.g, page.ink.b, 0.12)
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on border.color { ColorAnimation { duration: 120 } }
                    }
                    Kirigami.Icon { width: page.rowH * 1.05; height: width; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.17; source: tile.modelData.icon; fallback: "application-x-executable" }
                    Words { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.7; width: Math.min(implicitWidth, parent.width - page.dotW * 1.6); text: tile.modelData.title; opacity: tile.on ? 1 : 0.75 }
                }
            }
        }
        Label { id: recentLabel; visible: input.text === "" && spot.rows.length > spot.tiles; x: page.edge + page.pad; y: spot.tiles ? tileRow.y + page.tileH + page.rowH * 0.6 : page.start; text: "RECENT" }

        // ---- the matches, or the recent files ----
        Item {
            id: list
            x: page.edge; width: page.listW
            y: recentLabel.visible ? recentLabel.y + recentLabel.height + page.rowH * 0.2 : page.start
            height: (spot.rows.length - spot.tiles) * page.rowH
            // the band glides to the row you're on, and its dot stretches on the way: one end leads, the other follows
            Item {
                id: band
                readonly property int at: spot.pick - spot.tiles
                readonly property real to: Math.max(0, at) * page.rowH
                property real fast: to
                property real slow: to
                Behavior on fast { enabled: band.opacity > 0; NumberAnimation { duration: Math.min(90, Kirigami.Units.longDuration); easing.type: Easing.OutCubic } }
                Behavior on slow { enabled: band.opacity > 0; NumberAnimation { duration: Math.min(210, Kirigami.Units.longDuration); easing.type: Easing.OutCubic } }
                width: parent.width; opacity: at >= 0 && spot.rows.length > spot.tiles ? 1 : 0
                Rectangle { y: band.fast; width: parent.width; height: page.rowH; radius: 6; color: page.ink; opacity: 0.1 }
                Rectangle {
                    x: page.dotW * 0.7; width: page.dotW * 0.55; radius: width / 2; color: page.accent
                    height: page.rowH * 0.42 + Math.abs(band.fast - band.slow); y: Math.min(band.fast, band.slow) + page.rowH * 0.29
                }
            }
            Column {
                width: parent.width
                Repeater {
                    model: spot.rows.slice(spot.tiles)
                    MouseArea {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property int at: index + spot.tiles
                        readonly property bool on: at === spot.pick
                        width: parent.width; height: page.rowH
                        hoverEnabled: true
                        onPositionChanged: mouse => spot.hover(row, mouse, at)
                        onClicked: spot.run(at)
                        Accessible.role: Accessible.Button; Accessible.name: modelData.title; Accessible.onPressAction: spot.run(at)
                        RowIcon {
                            id: icon
                            x: page.dotW * 2.4; anchors.verticalCenter: parent.verticalCenter
                            width: 22; row: row.modelData; opacity: row.on ? 1 : 0.75
                        }
                        Text {
                            x: icon.x + icon.width + page.dotW * 1.4; width: where.x - x - page.dotW * 1.5
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight; textFormat: Text.StyledText
                            font.family: Kirigami.Theme.defaultFont.family; font.pointSize: page.pt * 1.4
                            color: page.ink; opacity: row.on ? 1 : 0.8
                            text: spot.lit(row.modelData)
                        }
                        Words {
                            id: where
                            anchors { right: parent.right; rightMargin: page.pad; verticalCenter: parent.verticalCenter }
                            width: Math.min(implicitWidth, parent.width * 0.42); elide: row.modelData.file ? Text.ElideLeft : Text.ElideRight
                            text: spot.whereOf(row.modelData); opacity: row.on ? 0.65 : 0.42
                        }
                    }
                }
            }
        }

        // ---- the preview ----
        Rectangle {
            id: card
            readonly property var r: spot.top
            readonly property var p: r && spot.pathOf(r) ? spot.peeks[spot.pathOf(r)] || null : null       // what framework-dots-peek said about it
            readonly property string words: r && r.clip ? r.text.split("\n").slice(0, 40).join("\n") : p && p.text || ""
            readonly property string shot: p && p.image ? "file://" + String(p.image).split("/").map(encodeURIComponent).join("/") : ""
            readonly property var items: p && p.items || []
            readonly property bool plain: shot === "" && words === "" && !items.length
            visible: page.side && !!r && spot.pick >= spot.tiles
            x: page.edge + page.listW + page.dotW * 3; width: page.wide - page.listW - page.dotW * 3
            y: list.y; height: Math.min(width * 0.9, hints.y - y - page.rowH * 0.5)
            radius: 10; color: page.dark ? "#d9141414" : "#e6ffffff"; border.width: 1; border.color: Qt.rgba(page.ink.r, page.ink.g, page.ink.b, 0.16)
            Item {
                id: view
                anchors { fill: parent; margins: page.dotW * 1.2; bottomMargin: about.height + page.dotW * 2.2 }
                clip: true
                Image {
                    anchors.fill: parent; visible: card.shot !== ""; source: visible ? card.shot : ""
                    asynchronous: true; mipmap: true; fillMode: Image.PreserveAspectFit; sourceSize: Qt.size(1000, 1000); autoTransform: true
                }
                Text {
                    anchors.fill: parent; visible: card.words !== "" && card.shot === ""
                    text: visible ? card.words : ""; textFormat: Text.PlainText; wrapMode: card.r && card.r.clip ? Text.Wrap : Text.NoWrap; clip: true
                    font.family: "Space Mono"; font.pointSize: page.pt * 0.92; lineHeight: 1.1; color: page.ink; opacity: 0.75
                }
                Column {
                    visible: card.items.length > 0; width: parent.width; spacing: page.rowH * 0.12
                    Repeater {
                        model: card.items
                        Row {
                            required property var modelData
                            spacing: page.dotW
                            Kirigami.Icon { width: 16; height: 16; anchors.verticalCenter: parent.verticalCenter; source: parent.modelData[1] ? "folder-symbolic" : "text-x-generic"; opacity: 0.7 }
                            Words { width: Math.min(implicitWidth, view.width - 16 - page.dotW); text: parent.modelData[0]; opacity: 0.8 }
                        }
                    }
                }
                // nothing to look into: an answer in big dots, or the icon
                Text {
                    anchors.fill: parent; visible: card.plain && !!card.r && !!card.r.eq
                    text: visible ? card.r.copyText || card.r.title : ""; textFormat: Text.PlainText
                    font.family: "FD Dots"; font.pointSize: page.pt * 7; fontSizeMode: Text.Fit; minimumPointSize: page.pt; wrapMode: Text.Wrap; elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: page.ink
                }
                RowIcon {
                    anchors.centerIn: parent; width: Math.min(96, parent.height * 0.6)
                    visible: card.plain && !!card.r && !card.r.eq; row: visible ? card.r : null
                }
            }
            Column {
                id: about
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: page.dotW * 1.4 }
                Words { width: parent.width; text: card.r ? spot.verbOf(card.r) + card.r.title : ""; font.bold: true; font.pointSize: page.pt * 1.25; elide: Text.ElideMiddle }
                Words { width: parent.width; text: card.r ? spot.facts(card.r, card.p) : ""; opacity: 0.6; visible: text !== "" }
                Words { width: parent.width; text: card.p && card.p.time ? spot.changed(card.p.time) : ""; opacity: 0.45; visible: text !== "" }
            }
        }

        Binding { target: spot; property: "most"; value: Math.max(3, Math.min(8, Math.floor((hints.y - page.rowH * 0.5 - page.start) / page.rowH))) }
        Binding { target: spot; property: "mostRecent"; value: Math.max(0, Math.min(5, Math.floor((hints.y - page.rowH * 0.5 - (page.start + (spot.tiles ? page.tileH + page.rowH * 1.4 : 0) + page.rowH * 0.7)) / page.rowH))) }
        Label {
            id: hints
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: page.rowH }
            text: input.text === "" ? "ARROWS CHOOSE    ENTER OPEN    ESC CLOSE" : "ENTER OPEN    TAB FINISH THE WORD    ESC CLOSE"
            opacity: 0.35
        }
    }
}
