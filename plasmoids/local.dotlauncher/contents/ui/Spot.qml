import QtQuick
import QtQuick.Window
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
// Wallpapers: "wallpaper" lists your favourites and then the rest from Wallpaper Engine, "wallpaper blue" narrows them by name,
// "next wallpaper" (or "shuffle") goes to another favourite, "wallpaper dots" back to the dots. A favourite is found by name too.
// Quick answers, read from this computer by framework-dots-answer when one of these is typed (Enter copies it): "ip", "uptime",
// "disk", "battery", "memory", "cpu" (or "temp"), "version", "wifi". "quit firefox" (or kill, close) asks a program to close.
// Windows: "win" lists every open window on every desktop, most recent first; "win" and words finds one; Enter goes there.
// Files: any file or folder in your home by name (framework-dots-find looks while you type; nothing runs otherwise). A kind of file
// first shows only those: "pic beach", "pdf invoice", "folder music"; "pic " alone lists the latest. "in: poster" looks inside files.
// Apps: slips ("fierfox") and initials ("ss") find them too, and an app's own actions are listed with it (framework-dots-apps).
// Right on a result: more to do with it (its folder, its path, open it with another app...). Up, with nothing typed: your last searches.
// Time: "yesterday", "pdf last month", "invoice this week" list what changed then, after anything that's called that.
// Pins: Ctrl+P keeps an app, file, folder or bookmark at the start of the first row. Shift+Enter: the preview as big as the screen,
// and the arrows go through the results. Colours: "#f3531a", "rgb(243, 83, 26)" or "hsl(16, 90%, 53%)" in each way of writing it.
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
    // How it comes in (Dot Settings): "gather", the window glow's dots settle round the box; "pop", it only grows a little; "off".
    // It opens just as fast either way. The glow (framework_dots_glow, in KWin) reads where the box is from this window's name.
    readonly property string entrance: Kirigami.Units.longDuration <= 1 ? "off" : owner.cfg.entrance || "gather"
    title: entrance === "gather" && page.width > 0 && page.height > 0 ? "Dot Search " + [page.box.x / page.width, page.box.y / page.height, page.box.width / page.width, page.box.height / page.height].map(v => (v * 100).toFixed(2)).join(" ") + (big ? " under" : "") : "Dot Search"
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
    property var favWalls: []           // favourite wallpapers: [{ kind, title, file, pic }] (read as the search opens)
    property var otherWalls: []         // the rest from Wallpaper Engine (only after "wallpaper" is typed)
    property var wallsOn: []            // the files showing now
    property var wallLists: []          // the names of your playlists
    property bool wallsHere: false      // the moving-dot wallpaper is installed
    property real favWallsAt: 0         // when each was last asked for
    property real otherWallsAt: 0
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
    readonly property var shown: big ? reel[reelAt] : held ? held.row : top                       // what the preview is about
    onShownChanged: { var p = pathOf(shown); if ((owner.cfg.preview || big) && p && (peeks[p] === undefined || (big && !peeks[p].full))) look.restart() }
    // ---- the big preview: Shift+Enter, then the arrows ----
    property var reel: []               // the results it goes through: files, folders and clipboard items
    property int reelAt: -1
    readonly property bool big: reelAt >= 0 && reelAt < reel.length
    function canLook(r) { return !!r && !r.more && (pathOf(r) !== "" || !!r.clip) }
    function lookBig() {
        var r = shown; if (!canLook(r)) return false
        var list = rows.filter(canLook), have = {}
        if (held) list = [held.row]
        else { list.forEach(x => have[pathOf(x)] = true); if (input.text !== "") hits().forEach(x => { if (!have[x.path]) list.push(x) }) }    // the ones there was no room for, too
        reel = list; reelAt = Math.max(0, list.indexOf(r)); onShown()
        return true
    }
    function flip(d) { reelAt = Math.max(0, Math.min(reel.length - 1, reelAt + d)) }
    function lookSmall() { var w = same(reel[reelAt]), k = rows.findIndex(r => same(r) === w); if (k >= 0 && !held) pick = k; reelAt = -1; reel = [] }
    function onShown() { shownChanged() }
    // ---- pins: kept at the start of the first row ----
    property var pins: []               // [{ key, app | path | url, title, icon, folder }] (framework-dots-picks)
    readonly property var pinsHere: pins.filter(p => !p.app || !appList.length || appList.some(a => a.id === p.app)).slice(0, appCount)      // not an app that's gone
    property string note: ""           // said for a moment at the bottom
    function say(t) { note = t; noteEnd.restart() }
    function pinOf(r) {
        if (!r) return null
        if (r.pin) return r.pin
        var p = pathOf(r), k = p ? p.lastIndexOf("/") : 0
        if (p) return { key: "FILE:" + p, path: p, title: p.slice(k + 1) || "/", icon: typeof r.icon === "string" ? r.icon : "text-x-generic", folder: r.label === "FOLDER" }
        if (r.mark) return { key: "MARK:" + r.url, url: r.url, title: r.title, icon: "bookmarks-symbolic" }
        var a = r.label === "APP" || r.label === "SETTING" ? appList.find(x => x.name === r.title && x.page === (r.label === "SETTING")) : null
        return a ? { key: "APP:" + a.id, app: a.id, title: a.name, icon: a.icon, page: a.page } : null
    }
    function pinned(r) { var p = pinOf(r); return !!p && pins.some(x => x.key === p.key) }
    function pinRow(p) {
        var r = p.app ? { app: true, id: p.app, label: p.page ? "SETTING" : "APP" } : p.path ? { file: true, path: p.path, label: p.folder ? "FOLDER" : "FILE" } : { mark: true, url: p.url, label: "BOOKMARK" }
        return Object.assign(r, { pin: p, title: p.title, sub: "", icon: p.icon, verb: "Open" })
    }
    function togglePin(r) {
        var p = pinOf(r); if (!p) return false
        var on = pins.some(x => x.key === p.key); if (!on && pinsHere.length >= appCount) { say("6 PINS IS THE MOST"); return false }
        learn.connectSource("python3 -I -S \"$HOME/.local/bin/framework-dots-picks\" " + (on ? "unpin " + qq(p.key) : "pin " + qq(JSON.stringify(p))) + " >/dev/null 2>&1 # " + Date.now())
        pins = on ? pins.filter(x => x.key !== p.key) : pins.concat([p])
        say(on ? "UNPINNED" : "PINNED TO THE START")
        if (held) letGo(); else rebuild()
        return true
    }
    // ---- colours: "#f3531a", "#f51", "rgb(243, 83, 26)", "hsl(16, 90%, 53%)" ----
    function findColours(q) {
        var t = q.trim().toLowerCase(), m, c = null
        if ((m = /^#([0-9a-f]{3}|[0-9a-f]{6})$/.exec(t))) { var h = m[1].length === 3 ? m[1].replace(/./g, "$&$&") : m[1]; c = [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16)) }
        else if ((m = /^rgb\s*\(?\s*(\d{1,3})[\s,]+(\d{1,3})[\s,]+(\d{1,3})\s*\)?$/.exec(t))) { c = [m[1], m[2], m[3]].map(Number); if (c.some(x => x > 255)) c = null }
        else if ((m = /^hsl\s*\(?\s*(\d{1,3})(?:deg|\u00b0)?[\s,]+(\d{1,3})%?[\s,]+(\d{1,3})%?\s*\)?$/.exec(t)) && m[1] <= 360 && m[2] <= 100 && m[3] <= 100) {
            var s = m[2] / 100, l = m[3] / 100, a = s * Math.min(l, 1 - l)
            c = [0, 8, 4].map(n => { var k = (n + m[1] / 30) % 12; return Math.round(255 * (l - a * Math.max(-1, Math.min(k - 3, 9 - k, 1)))) })
        }
        if (!c) return []
        var r = c[0] / 255, g = c[1] / 255, b = c[2] / 255, hi = Math.max(r, g, b), lo = Math.min(r, g, b), d = hi - lo, li = (hi + lo) / 2
        var hu = !d ? 0 : hi === r ? ((g - b) / d + 6) % 6 : hi === g ? (b - r) / d + 2 : (r - g) / d + 4, sa = d ? d / (1 - Math.abs(2 * li - 1)) : 0
        var hex = "#" + c.map(x => ("0" + x.toString(16)).slice(-2)).join("")
        var out = [hex, "rgb(" + c.join(", ") + ")", "hsl(" + Math.round(hu * 60) % 360 + ", " + Math.round(sa * 100) + "%, " + Math.round(li * 100) + "%)"].map(x => ({ colour: hex, copyText: x, title: x, sub: "Copy", verb: "Copy", label: "COLOUR", say: "" }))
        return out.concat([{ colour: hex, accent: true, title: "Make it the accent colour", sub: "Everywhere", verb: "", label: "COLOUR", say: "" }])
    }
    // ---- time: "yesterday", "pdf last month": { words: what's before it, from, to } in seconds ----
    readonly property var months: ["january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december"]
    readonly property var weekdays: ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
    function whenOf(q, kind) {
        var m = /^(.*?)\s*\b(?:from\s+|in\s+|on\s+)?(today|yesterday|(this|last)\s+(week|month|year)|(last\s+)?(sunday|monday|tuesday|wednesday|thursday|friday|saturday)|(last\s+)?(january|february|march|april|may|june|july|august|september|october|november|december)(?:\s+(\d{4}))?)$/i.exec(q.trim())
        if (!m) return null
        var bare = !m[1].trim() && !kind
        if (bare && (m[6] || m[8]) && !m[5] && !m[7] && !m[9]) return null             // "may" or "friday" on their own are just words
        var n = new Date(), y = n.getFullYear(), mo = n.getMonth(), d = n.getDate(), a, b, w = m[2].toLowerCase(), last = (m[3] || "").toLowerCase() === "last" ? 1 : 0
        if (w === "today") { a = new Date(y, mo, d); b = new Date(y, mo, d + 1) }
        else if (w === "yesterday") { a = new Date(y, mo, d - 1); b = new Date(y, mo, d) }
        else if (m[4]) {
            var u = m[4].toLowerCase()
            if (u === "week") { var s = d - (n.getDay() - Qt.locale().firstDayOfWeek + 7) % 7 - 7 * last; a = new Date(y, mo, s); b = new Date(y, mo, s + 7) }
            else if (u === "month") { a = new Date(y, mo - last, 1); b = new Date(y, mo - last + 1, 1) }
            else { a = new Date(y - last, 0, 1); b = new Date(y - last + 1, 0, 1) }
        } else if (m[6]) { var back = (n.getDay() - weekdays.indexOf(m[6].toLowerCase()) + 7) % 7 || (m[5] ? 7 : 0); a = new Date(y, mo, d - back); b = new Date(y, mo, d - back + 1) }
        else { var k = months.indexOf(m[8].toLowerCase()), yy = m[9] ? Number(m[9]) : k > mo || (k === mo && m[7]) ? y - 1 : y; a = new Date(yy, k, 1); b = new Date(yy, k + 1, 1) }
        return { words: m[1].trim(), from: a.getTime() / 1000, to: b.getTime() / 1000 }
    }
    // ---- finding files (framework-dots-find) ----
    property var found: ({ key: "", rows: [] })          // what it found, and for what
    property bool finding: false
    property bool hurry: false          // Enter came before the files did: open the first when they're in
    function tooSoon() {
        var q = input.text; if (!finding || held || big || pick > 0) return false
        return filterOf(q) !== null || insideOf(q) !== null || (!!top && (!!top.web || (!!top.site && !keyedSite(q))))
    }
    readonly property var filters: ({ pic: "picture", pics: "picture", picture: "picture", pictures: "picture", photo: "picture", photos: "picture", image: "picture", images: "picture", img: "picture",
        video: "video", videos: "video", movie: "video", movies: "video", music: "sound", song: "sound", songs: "sound", audio: "sound", sound: "sound", pdf: "pdf", pdfs: "pdf",
        doc: "document", docs: "document", document: "document", documents: "document", note: "document", notes: "document", sheet: "sheet", sheets: "sheet", spreadsheet: "sheet",
        slides: "slides", presentation: "slides", zip: "archive", archive: "archive", folder: "folder", folders: "folder", dir: "folder", file: "file", files: "file" })
    // "pic beach": { kind, words }; "in: poster": the words to look for inside files
    function filterOf(q) { var m = /^\s*([a-z]+)\s+(.*)$/i.exec(q), k = m ? m[1].toLowerCase() : ""; return owner.cfg.searchFiles && filters.hasOwnProperty(k) && !keyedSite(q) ? { kind: filters[k], words: m[2].trim() } : null }
    function insideOf(q) { var m = /^\s*in\s*:\s*(.*)$/i.exec(q); return m && owner.cfg.searchInside ? m[1].trim() : null }
    function want() {
        var q = input.text, ins = insideOf(q), f = filterOf(q)
        if (ins !== null) return ins.length >= (/[^\x00-\u024f]/.test(ins) ? 1 : 3) ? ["text", ins] : null
        if (!owner.cfg.searchFiles || clipMode(q) !== null || keyedSite(q)) return null
        var w = whenOf(f ? f.words : q, !!f)
        if (w) return ["when", f ? f.kind : "any", f ? f.words : q.trim(), w.words, String(w.from), String(w.to)]
        return f ? ["name", f.kind, f.words] : q.trim().length >= (/[^\x00-\u024f]/.test(q) ? 1 : 3) ? ["name", "any", q.trim()] : null
    }
    // the files for what's typed; until those are in, the ones from a letter ago that still fit
    function hits() {
        var w = want(); if (!w) return []
        var list = found.rows
        if (found.key !== JSON.stringify(w)) {
            var old = found.key ? JSON.parse(found.key) : []
            if (w[0] !== "name" || old[1] !== w[1]) return []
            var ws = w[2].toLowerCase().split(/\s+/)
            list = list.filter(f => { var n = f[0].slice(f[0].lastIndexOf("/") + 1).toLowerCase(); return ws.every(x => n.indexOf(x) >= 0) })
        }
        return list.map(f => ({ file: true, path: f[0], title: f[0].slice(f[0].lastIndexOf("/") + 1), sub: f[2], verb: "Open", label: f[1] ? "FOLDER" : "FILE", icon: f[3], lines: f[4], at: f[5] }))
    }
    // ---- apps: slips, initials and their own actions (framework-dots-apps) ----
    property var appList: []            // [{ id, name, icon, page, acts: [[id, name]] }]
    // how many letters are wrong, missing, extra or swapped
    function slips(a, b) {
        var d = []
        for (var i = 0; i <= a.length; i++) { d.push([i]); for (var j = 1; j <= b.length; j++) {
            if (!i) { d[0].push(j); continue }
            var n = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1))
            if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) n = Math.min(n, d[i - 2][j - 2] + 1)
            d[i].push(n)
        } }
        return d[a.length][b.length]
    }
    function appRow(a) { return { app: true, id: a.id, title: a.name, sub: "", icon: a.icon, verb: "Open", label: a.page ? "SETTING" : "APP", say: " \u2192 " + a.name } }
    function actRow(a, x) { return { act: x[0], id: a.id, title: x[1], sub: a.name, icon: a.icon, verb: "", label: "ACTION", say: " \u2192 " + x[1] } }
    // apps by their initials, or by a name with a slip in it (known: something already has what's typed in its name)
    function findApps(q, known) {
        var t = q.trim().toLowerCase(), out = []; if (t.length < 2 || t.length > 24) return []
        appList.forEach(a => {
            var n = a.name.toLowerCase(), ws = n.split(/[\s\-_.,:;()\/&+]+/).filter(x => x), ini = ws.map(x => x[0]).join("")
            if (!a.page && ws.length > 1 && (ini === t || (t.length > 2 && ini.indexOf(t) === 0))) { out.push({ a: a, d: -1 }); return }
            if (known || t.length < 4) return
            var most = t.length < 8 ? 1 : 2, best = 9
            ws.concat([n]).forEach(w => {
                if (w[0] !== t[0] && t.length < 6) return
                if (Math.abs(w.length - t.length) <= most) best = Math.min(best, slips(t, w))
                if (t.length > 4 && w.length > t.length) best = Math.min(best, slips(t, w.slice(0, t.length)))
            })
            if (best <= most) out.push({ a: a, d: best + (a.page ? 0.5 : 0) })
        })
        return out.sort((x, y) => x.d - y.d).slice(0, 2).map(x => appRow(x.a))
    }
    // "firefox private": an app and one of its actions
    function findActs(q) {
        var ws = q.toLowerCase().split(/\s+/).filter(x => x), out = []; if (ws.length < 2) return []
        appList.forEach(a => a.acts.forEach(x => {
            var n = " " + a.name.toLowerCase(), d = " " + x[1].toLowerCase()
            if (ws.some(w => w.length > 2 && n.indexOf(" " + w) >= 0) && ws.some(w => d.indexOf(" " + w) >= 0) && ws.every(w => n.indexOf(" " + w) >= 0 || d.indexOf(" " + w) >= 0)) out.push(actRow(a, x))
        }))
        return out.slice(0, 3)
    }
    // ---- more to do with a result (Right, or a right click); Left or Esc goes back ----
    property var held: null             // { row, pick }: the result it's about, and where it was in the list
    property var openers: ({})          // { path: [[id, name, icon]] }: the apps that open it, the usual one first
    function addressOf(r) { return r && r.url && (r.mark || r.site) ? r.url : "" }
    function moreOf(r) {
        if (!r) return []
        function row(todo, title, sub, icon, extra) { return Object.assign({ more: todo, title: title, sub: sub || "", icon: icon, verb: "", label: "MORE" }, extra) }
        var p = pathOf(r), url = addressOf(r), out = []
        if (p) {
            var w = openers[p] || []
            out = [row("open", "Open", w.length ? "in " + w[0][1] : "", r.icon), row("folder", "Show in its folder", "Ctrl+Enter", "folder-symbolic"), row("copy", "Copy its path", "Ctrl+C", "edit-copy-symbolic", { text: p })]
            w.slice(1).forEach(a => out.push(row("with", "Open with " + a[1], "", a[2], { id: a[0], path: "", file: false, target: p })))
        } else if (url) out = [row("open", "Open", "", "internet-web-browser-symbolic"), row("copy", "Copy its address", "Ctrl+C", "edit-copy-symbolic", { text: url })]
        else if (r.label === "APP" || r.label === "SETTING") {
            var a = appList.find(x => x.name === r.title && x.page === (r.label === "SETTING"))
            if (a) out = [row("open", "Open", "", r.icon)].concat(a.acts.map(x => row("act", x[1], "", r.icon, { id: a.id, act: x[0] })))
        }
        if (canLook(r)) out.splice(1, 0, row("big", "Look closer", "Shift+Enter", "zoom-in-symbolic"))
        if (out.length && pinOf(r)) { var on = pinned(r), full = !on && pinsHere.length >= appCount; out.splice(p ? 4 : Math.min(2, out.length), 0, row("pin", on ? "Unpin from the start" : "Pin to the start", full ? "6 is the most" : "Ctrl+P", "window-pin-symbolic")) }
        return out.slice(0, most)
    }
    function hold(k) {
        if (held || !moreOf(rows[k]).length) return
        held = { row: rows[k], pick: k }; pick = 0
        var p = pathOf(held.row); if (p && !openers[p]) withApps.connectSource("python3 -I -S \"$HOME/.local/bin/framework-dots-apps\" with " + qq(p) + " 2>/dev/null")
        rebuild()
    }
    function letGo() { var h = held; held = null; build(); var k = rows.findIndex(r => same(r) === same(h.row)); pick = k >= 0 ? k : Math.min(h.pick, Math.max(0, rows.length - 1)) }
    function copy(t) { browser.connectSource("python3 \"$HOME/.local/bin/framework-dots-clipboard\" copy " + qq(t) + " >/dev/null 2>&1 # " + Date.now()); done() }
    function showInFolder(p) {
        var u = "file://" + p.split("/").map(encodeURIComponent).join("/")
        browser.connectSource("busctl --user call org.freedesktop.FileManager1 /org/freedesktop/FileManager1 org.freedesktop.FileManager1 ShowItems ass 1 " + qq(u) + " '' >/dev/null 2>&1 || setsid -f xdg-open " + qq(p.slice(0, p.lastIndexOf("/")) || "/") + " >/dev/null 2>&1 # " + Date.now()); done()
    }
    // ---- your last searches: Up, with nothing typed ----
    property var past: []               // newest first (framework-dots-picks)
    property int back: -1               // the one that's showing, or -1
    function older() {
        if (held || pick >= Math.max(1, tiles) || back + 1 >= past.length || !owner.cfg.searchHistory || !(input.text === "" || (back >= 0 && input.text === past[back]))) return false
        back++; input.text = past[back]; input.cursorPosition = input.text.length
        return true
    }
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
        "QUIET": "notifications-disabled-symbolic", "LOOK": "preferences-desktop-theme-global-symbolic", "WALL": "preferences-desktop-wallpaper-symbolic", "QUIT": "application-exit-symbolic",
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
        readonly property string colour: row && row.colour || ""
        readonly property string pic: row && row.pic || ""      // a wallpaper's own small picture
        Image { id: face; autoTransform: true; anchors.fill: parent; anchors.margins: Math.round(parent.width * 0.08); visible: ri.pic !== ""; asynchronous: true; fillMode: Image.PreserveAspectCrop; clip: true; sourceSize.height: Math.ceil(ri.width * 2)
            source: ri.pic ? "file://" + ri.pic.split("/").map(encodeURIComponent).join("/") : "" }
        Rectangle { anchors.centerIn: parent; visible: ri.colour !== ""; width: Math.round(parent.width * 0.8); height: width; radius: width / 2; color: ri.colour || "transparent"; border.width: 1; border.color: Qt.rgba(page.ink.r, page.ink.g, page.ink.b, 0.25) }
        Kirigami.Icon { anchors.fill: parent; roundToIconSize: false; visible: !ri.glyph && ri.colour === "" && (ri.pic === "" || face.status === Image.Error); source: ri.row && !ri.glyph && !ri.colour ? spot.iconOf(ri.row) : ""; fallback: "text-x-generic" }
        DotIcon { anchors.centerIn: parent; visible: !!ri.glyph; rows: ri.glyph || []; pitch: ri.width / 11; color: page.ink }
    }
    function iconOf(r) { return r.icon || icons[r.label] || "edit-find-symbolic" }
    // what kind it is, or where: the folder for a file, the address for a bookmark...
    readonly property var kinds: ({ "APP": "App", "SETTING": "Setting", "OPEN NOW": "Open window", "TAB": "Browser tab", "MATHS": "Maths", "CONVERT": "Conversion", "COMMAND": "Command", "WEB": "Web", "SEARCH": "Web", "TIMER": "Timer", "QUIET": "Do Not Disturb", "LOOK": "Look" })
    function whereOf(r) {
        if (r.lines && !page.side) return brief(r.lines[0], 60)
        if (r.more || r.colour) return r.sub
        if (r.at) return whenText(r.at)
        if (kinds[r.label]) return kinds[r.label]
        if (r.file) return r.sub.replace(/^~\//, "").replace(/(.)\/(?=.)/g, "$1 / ")
        return r.sub || r.label.charAt(0) + r.label.slice(1).toLowerCase()
    }
    function verbOf(r) { return r.verb && ["Open", "Go to", "Copy", "Search"].indexOf(r.verb) < 0 ? r.verb + " " : "" }
    // the title, with what you typed in the accent colour; opening goes without saying
    function lit(r) {
        var t = String(r.title), f = filterOf(input.text), q = f && r.file ? f.words : input.text.trim()
        return verbOf(r) + (r.more ? esc(t) : paint(t, t.toLowerCase().indexOf(q.toLowerCase()) >= 0 ? [q] : q.split(/\s+/)))
    }
    function paint(t, words) {
        words = words.filter(w => w); if (!words.length) return esc(t)
        var re = new RegExp("(" + words.map(w => w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join("|") + ")", "ig")
        return t.split(re).map((x, k) => k % 2 ? "<font color='" + page.accent + "'>" + esc(x) + "</font>" : esc(x)).join("")
    }
    function pathOf(r) { return !r ? "" : r.file ? r.path : r.path || "" }
    function facts(r, p) {
        if (r.colour) return "Colour"
        if (!p || !p.kind) return r.file ? whereOf(r) : [kinds[r.label] || "", r.sub].filter(x => x).join("  \u00b7  ")
        return [p.kind, p.w ? p.w + " \u00d7 " + p.h : "", p.count !== undefined ? p.count + (p.count === 1 ? " item" : " items") : p.size < 1024 ? p.size + " bytes" : p.size < 1048576 ? Math.round(p.size / 1024) + " KB" : gb(p.size)].filter(x => x).join("  \u00b7  ")
    }
    function whenText(ms) {
        var d = new Date(ms), days = (Date.now() - ms) / 86400000
        return days < 6 ? Qt.locale().dayName(d.getDay(), Locale.ShortFormat) + " " + Qt.formatTime(d, hm) : Qt.formatDate(d, d.getFullYear() === new Date().getFullYear() ? "d MMM" : "d MMM yyyy")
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
    function brief(t, n) { t = String(t).replace(/\s+/g, " ").trim(); return t.length > n ? t.slice(0, n - 1) + "\u2026" : t }
    function findClips(q) {
        var words = q.toLowerCase().split(/\s+/).filter(function (w) { return w !== "" }), out = []
        for (var i = 0; i < clips.length && out.length < spot.most; i++) {
            var t = String(clips[i]), low = t.toLowerCase()
            if (!words.every(function (w) { return low.indexOf(w) >= 0 })) continue
            var lines = t.split("\n").filter(function (l) { return l.trim() !== "" }).length
            out.push({ clip: true, text: t, title: brief(t, 90), sub: lines > 1 ? lines + " lines" : "", verb: "Copy", label: "CLIPBOARD",
                       lead: "", say: " \u2192 \u201c" + brief(t, 30) + "\u201d" })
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
        var ex = /^e[+-]?\d+/i.exec(t.slice(m.index + m[0].length))          // very big or small: "1e+12 bytes"
        if (ex) { n = Number(n + ex[0]); row.copyText = Math.abs(n) >= 1 && Math.abs(n) < 1e15 ? nice(n) : String(n); row.title = t.slice(0, m.index) + row.copyText + t.slice(m.index + m[0].length + ex[0].length); row.sub = sym ? sym[1] : ""; row.say = " = " + row.title; return row }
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
        var n = /^\d+,\d{1,2}$/.test(m[2]) ? m[2].replace(",", ".") : m[2].replace(/,/g, "")          // 12,50 is twelve and a half; 1,250 is a thousand
        return { amount: parseFloat(n), from: from, to: to }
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
            out.push({ win: true, at: i, title: title, sub: (app && app !== title ? app : "") + (app && app !== title && where ? " \u00b7 " : "") + where, verb: "Go to", label: "WINDOW", icon: wins.data(ix, Qt.DecorationRole), lead: "", say: " \u2192 " + brief(title, 30) })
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
        return hits.slice(0, most).map(function (n) { return { look: n, title: n, sub: "", verb: "Switch to", label: "LOOK", lead: "", say: " \u2192 " + brief(n, 30) } })
    }
    // ---- wallpapers: favourites first, then the rest from Wallpaper Engine ----
    // read as needed and kept a while: never on each key
    function readFavWalls() { if (Date.now() - favWallsAt < 20000) return; favWallsAt = Date.now(); wallList.connectSource(wallList.cmd()) }
    function readOtherWalls() { if (Date.now() - otherWallsAt < 300000) return; otherWallsAt = Date.now(); wallRest.connectSource(wallRest.cmd()) }
    // a title is a stranger's text: one line, not too long; the picture only from the wallpaper's own folder
    function wallOf(w, kind) {
        var file = String(w.file), pic = String(w.preview || "")
        if (pic.indexOf(file.slice(0, file.lastIndexOf("/") + 1)) !== 0 || pic.indexOf("/../") >= 0) pic = ""
        return { kind: kind, file: file, title: brief(w.title, 80), pic: pic }
    }
    // the same wallpaper by another way in (a linked Steam folder)
    function wallKey(f) { var k = f.indexOf("/workshop/content/431960/"); return k < 0 ? f : f.slice(k) }
    function wallRow(w) {
        var kind = { video: "Video", web: "Web page", scene: "Scene" }[w.kind]
        if (w.kind === "video" && /\.(gif|webp|png|jpe?g|bmp|avif|jxl)$/i.test(w.file)) kind = "Picture"
        return { wall: w.file, wallKind: w.kind, title: w.title, pic: w.pic, sub: kind + (wallsOn.some(f => wallKey(f) === wallKey(w.file)) ? "  \u00b7  showing now" : ""), verb: "Show", label: "WALL", lead: "", say: " \u2192 " + brief(w.title, 30) }
    }
    function findWalls(q) {
        var next = /^\s*(next\s+wallpaper|wallpapers?\s+next|shuffle(\s+wallpapers?)?)\s*$/i.test(q), m = /^\s*wallpapers?\b\s*(.*)$/i.exec(q)
        var p = /^\s*playlists?\b\s*(.*)$/i.exec(q)
        if (!next && !m && !p) return []
        readFavWalls()
        if (p) {
            var want = p[1].trim().toLowerCase()
            if (!wallsHere || !wallLists.length) return []
            return wallLists.concat(["All"]).filter(n => n.toLowerCase().indexOf(want) === 0).slice(0, most).map(n => ({ playlist: n, title: n === "All" ? "All favourites" : n, sub: "Shuffle from " + (n === "All" ? "them all" : "this playlist"), icon: "media-playlist-shuffle-symbolic", verb: "Play", label: "WALL", lead: "", say: " \u2192 " + brief(n, 30) }))
        }
        if (next && wallsHere && favWalls.length > 1) return [{ next: true, title: "Next wallpaper", sub: "Another favourite", icon: "media-skip-forward-symbolic", verb: "", label: "WALL", lead: "", say: " \u2192 next wallpaper" }]
        if (!m) return []
        readOtherWalls()
        if (!wallsHere) return []
        var t = m[1].trim().toLowerCase(), has = w => w.title.toLowerCase().indexOf(t) >= 0
        var out = favWalls.filter(has).concat(otherWalls.filter(w => has(w) && !favWalls.some(f => wallKey(f.file) === wallKey(w.file)))).slice(0, most).map(wallRow)
        if (t.length > 2 && ("dots".indexOf(t) === 0 || "moving dots".indexOf(t) === 0)) out.unshift({ dots: true, title: "Moving dots", sub: "The usual wallpaper", verb: "Show", label: "WALL", lead: "", say: " \u2192 moving dots" })
        return out.slice(0, most)
    }
    // a favourite by its name alone: each word typed starts a word of it
    function favByName(q) {
        var words = q.toLowerCase().split(/\s+/).filter(w => w !== "")
        if (!wallsHere || q.trim().length < 3) return []
        return favWalls.filter(f => { var ws = f.title.toLowerCase().split(/[^a-z0-9\u00c0-\uffff]+/); return words.every(w => ws.some(x => x.indexOf(w) === 0)) }).slice(0, 2).map(wallRow)
    }
    // Dot Settings changes it; if that fails, what it says shows on screen
    function setWall(args) {
        // screens with wallpapers of their own: only the one the search is on changes
        var here = "--screen at:" + Math.round(page.Screen.virtualX) + "," + Math.round(page.Screen.virtualY) + " "
        args = here + args
        browser.connectSource("setsid -f sh -c 'e=$(\"$HOME/.local/bin/framework-dots-settings\" \"$@\" 2>&1 >/dev/null) || busctl --user call org.kde.plasmashell /org/kde/osdService org.kde.osdService showText ss dialog-error \"$(printf %s \"${e:-That did not work.}\" | tail -n 1)\"' _ " + args + " >/dev/null 2>&1 # " + Date.now())
        favWallsAt = 0                  // another one shows now
    }
    // ---- quiet: Do Not Disturb for a while ----
    function timeText(d) {
        var t = Qt.formatTime(d, hm), now = new Date()
        return d.toDateString() === now.toDateString() ? t : d.getTime() - now.getTime() < 2 * 86400000 ? "tomorrow " + t : Qt.formatDate(d, "ddd") + " " + t
    }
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
        var until = nm.notificationsInhibitedUntil, quietNow = !!until && until.getTime() > Date.now()          // asked each time: it runs out by itself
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
        answerSrc.connectSource("python3 -I -S \"$HOME/.local/bin/framework-dots-answer\" " + key + " 2>/dev/null # " + key + " " + Date.now())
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
        if (r.wall) return "WALL:" + r.wall
        if (r.mark) return "MARK:" + r.url
        if (r.app) return r.label + ":" + r.title
        if (r.act) return "ACT:" + r.id + ":" + r.act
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
    // the rows again, staying on the one you're on when others come in above it
    function same(r) { return r ? ident(r) || r.label + ":" + (r.more || "") + r.title + (r.url || "") : "" }
    function rebuild() {
        var was = pick > 0 ? same(rows[pick]) : ""
        build()
        if (was && same(rows[pick]) !== was) { var k = rows.findIndex(r => same(r) === was); if (k >= 0) pick = k }
    }
    function build() {
        var out = [], q = input.text
        var cfg = owner.cfg
        if (held) { tiles = 0; rows = moreOf(held.row); pick = Math.min(pick, Math.max(0, rows.length - 1)); return }
        if (q.trim() === "") {                                         // nothing typed yet: the latest files and folders
            var had = {}
            pinsHere.forEach(p => { out.push(pinRow(p)); had[p.title] = true })               // yours first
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
        var tints = findColours(q); if (tints.length) { rows = tints; pick = Math.min(pick, tints.length - 1); return }
        if (insideOf(q) !== null) { rows = hits().slice(0, spot.most); pick = Math.min(pick, Math.max(0, rows.length - 1)); return }
        var fl = filterOf(q), extra = hits()
        if (fl && finding && !extra.length) return                    // in a moment
        var only1 = !!fl && extra.length > 0                          // "pic beach": those files, and an app if one fits all of it
        // "win ...", "quiet ...", "timer ...": only those (and when they find nothing, the usual search, e.g. Window settings)
        var only = cfg.searchWindows ? findWindows(q) || [] : []
        if (!only.length) only = (cfg.searchQuiet ? findQuiet(q) : []).concat(cfg.searchTimers ? findTimer(q) : []).concat(cfg.searchQuit ? findQuit(q) : []).concat(cfg.searchLooks ? findLooks(q) : []).concat(cfg.searchWalls ? findWalls(q) : [])
        if (only.length) { rows = labelled(only); pick = Math.min(pick, only.length - 1); return }
        var cash = cfg.searchMoney ? findMoney(q) : []
        var web = browser.search && q.trim() !== ""                 // the last row searches the web in your browser
        var found = only1 ? [] : findMarks(q), files = only1 ? [] : findRecent(q), keyedNow = !!keyedSite(q), slk = only1 ? [] : findSlack(q), ppl = cfg.searchContacts && !only1 ? findContacts(q) : []
        extra = extra.filter(x => !files.some(f => recent[f.i][0] === x.path))
        var mine = cfg.searchWalls && !only1 ? favByName(q) : []         // favourite wallpapers, under the apps
        var room = spot.most - mine.length - (web ? 1 : 0) - found.length - files.length - slk.length - ppl.length - (keyedNow ? 1 : only1 ? 0 : Math.min(extra.length ? 1 : 2, sites.length, siteRows))   // room for site rows
        var most = only1 ? (fl.words ? 2 : 0) : room - Math.min(2, extra.length), known = false
        for (var i = 0; i < groups.count && out.length < most; i++) {
            var g = groups.objectAt(i); if (!g || !g.m) continue
            var w = word(g.m.name), cap = out.length === 0 ? Math.max(3, most - 3) : 3, shown = 0
            if (web && w[1] === "WEB") continue                          // KDE's web search: the browser's own replaces it
            for (var j = 0; j < g.count && out.length < most; j++) {
                var r = g.objectAt(j); if (!r || !r.title) continue
                if (w[1] === "OPEN NOW" && r.title === "plasmashell") continue     // the desktop and panels themselves
                if (only1 && w[1] !== "APP" && w[1] !== "SETTING") continue
                if (r.path && (extra.some(x => x.path === r.path) || files.some(f => recent[f.i][0] === r.path))) continue
                if (r.title.toLowerCase().indexOf(q.trim().toLowerCase()) >= 0) known = true
                var row = { m: g.m, i: j, title: r.title, sub: r.sub, verb: w[0], label: w[1], eq: !!w[2], first: shown === 0, icon: r.icon, path: r.path }
                if (w[1] === "CONVERT") { if (cash.length) continue; row = tidyUnit(row) }      // our money rows replace KRunner's
                if (shown >= cap && learned(row, q) < 0.5) continue                // past a few per engine, only ones opened before
                out.push(row)
                shown++
            }
        }
        if (!only1) {
            var near = findApps(q, known).filter(a => !out.some(r => r.title === a.title))
            out = near.concat(findActs(q).filter(x => !out.some(r => r.title.toLowerCase().indexOf(x.title.toLowerCase()) >= 0))).concat(out)
            // the app you're typing the name of: a couple of its own actions under it
            var one = out[0], t1 = q.trim().toLowerCase(), info = one && one.label === "APP" && t1.length >= Math.min(4, one.title.length) && one.title.toLowerCase().indexOf(t1) === 0 ? appList.find(x => x.name === one.title && !x.page) : null
            if (info) out.splice.apply(out, [1, 0].concat(info.acts.filter(x => !out.some(r => r.title.toLowerCase().indexOf(x[1].toLowerCase()) >= 0)).slice(0, 2).map(x => actRow(info, x))))
            out = out.slice(0, Math.max(1, room))
        }
        var bm = found.map(function (f, k) { return { mark: true, url: f.url, title: f.title, sub: f.host, verb: "Open", label: "BOOKMARK", first: k === 0 } })
        // a bookmark whose title starts with what's typed goes first, unless the best result already does too
        var lead = q.trim().toLowerCase(), topStarts = out.length && String(out[0].title).toLowerCase().indexOf(lead) === 0
        out = found.length && found[0].score === 3 && !topStarts ? bm.concat(out) : out.concat(bm)
        var fr = files.map(function (f) { return fileRow(f.i, f.score) }).concat(extra.slice(0, Math.max(0, (only1 ? spot.most - (web ? 1 : 0) : room) - out.length)))
        out = fr.length && (only1 || (files.length ? files[0].score === 3 : fr[0].title.toLowerCase().indexOf(lead) === 0)) && !topStarts && !(found.length && found[0].score === 3) ? fr.concat(out) : out.concat(fr)
        out = slk.length && slk[0].score === 3 && !topStarts ? slk.concat(out) : out.concat(slk)
        out = ppl.length && (ppl[0].score === 4 || (ppl[0].score === 3 && !topStarts)) ? ppl.concat(out) : out.concat(ppl)
        out = favour(out.concat(mine), q)
        out = (cfg.searchAnswers ? findAnswers(q) : []).concat(cash.concat(out))
        var keyed = keyedSite(q)
        if (keyed) out = [keyed].concat(out)
        out = labelled(out.slice(0, Math.max(1, spot.most - (web ? 1 : 0))))
        if (web) out.push({ web: true, title: q.trim() + " in " + browser.name, sub: "", verb: "Search", label: "WEB", first: true, say: " in " + browser.name })
        // the space that's left: search a few sites for the same words
        if (!keyed && !only1 && q.trim() !== "") for (var k = 0; k < sites.length && k < siteRows && out.length < spot.most; k++) {
            var sr = siteRow(sites[k], q.trim(), false); sr.first = k === 0; out.push(sr)
        }
        rows = out
        pick = Math.min(pick, Math.max(0, out.length - 1))
    }
    function run(k) { var r = rows[k]; if (r && r.more) more(r); else if (r) open(r) }
    function more(r) {
        if (r.more === "open") { open(held.row); return }
        if (r.more === "folder") { showInFolder(pathOf(held.row)); return }
        if (r.more === "big") { lookBig(); return }
        if (r.more === "pin") { togglePin(held.row); return }
        if (r.more === "copy") { copy(r.text); return }
        browser.connectSource("setsid -f python3 -I -S \"$HOME/.local/bin/framework-dots-apps\" " + (r.more === "act" ? "act " + qq(r.id) + " " + qq(r.act) : "open " + qq(r.id) + " " + qq(r.target)) + " >/dev/null 2>&1 # " + Date.now())
        done()
    }
    function open(r) {
        var id = ident(r)
        // your searches, for Up; not what you looked for in the clipboard, or a text to someone
        if (owner.cfg.searchHistory && input.text.trim().length > 1 && !r.clip && !r.contact) learn.connectSource("python3 -I -S \"$HOME/.local/bin/framework-dots-picks\" searched " + qq(input.text.trim()) + " >/dev/null 2>&1 # " + Date.now())
        if (id && input.text.trim()) learn.connectSource("python3 -I -S \"$HOME/.local/bin/framework-dots-picks\" add " + qq(input.text) + " " + qq(id) + " >/dev/null 2>&1 # " + Date.now())
        if (r.quiet) { setQuiet(r.until); done(); return }
        if (r.timer) { sendTimer(r.timer); done(); return }
        if (r.look) { browser.connectSource("setsid -f \"$HOME/.local/bin/framework-dots-settings\" look use " + qq(r.look) + " >/dev/null 2>&1 # " + Date.now()); done(); return }
        if (r.wall) { setWall("set " + { video: "wp.Video", web: "wp.Web", scene: "wp.Scene" }[r.wallKind] + " " + qq(r.wall)); done(); return }
        if (r.next) { setWall("shuffle next"); done(); return }
        if (r.playlist !== undefined) { setWall("playlist play " + qq(r.playlist)); done(); return }
        if (r.dots) { setWall("set wallpaper dots"); done(); return }
        if (r.win) { wins.requestActivate(wins.makeModelIndex(r.at)); done(); return }
        if (r.app || r.act) { browser.connectSource("setsid -f python3 -I -S \"$HOME/.local/bin/framework-dots-apps\" " + (r.act ? "act " + qq(r.id) + " " + qq(r.act) : "open " + qq(r.id)) + " >/dev/null 2>&1 # " + Date.now()); done(); return }
        if (r.quitApp) {
            answerSrc.connectSource("python3 -I -S \"$HOME/.local/bin/framework-dots-answer\" quit " + qq(r.name) + " " + r.pids.join(" ") + " >/dev/null 2>&1 # quitting " + Date.now())
            osd.connectSource("busctl --user call org.kde.plasmashell /org/kde/osdService org.kde.osdService showText ss application-exit " + qq("Closing " + r.title.slice(5)) + " >/dev/null 2>&1 # " + Date.now())
            done(); return
        }
        if (r.accent) { browser.connectSource("setsid -f \"$HOME/.local/bin/framework-dots-settings\" set accent " + qq(r.colour) + " >/dev/null 2>&1 # " + Date.now()); done(); return }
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

    onKeyEscapePressed: big ? lookSmall() : held ? letGo() : input.text !== "" ? input.clear() : done()
    onMostRecentChanged: Qt.callLater(rebuild)
    onVisibleChanged: if (visible) { looks = null; if (owner.cfg.searchWalls) readFavWalls(); reelAt = -1; reel = []; hurry = false; note = ""; pinList.connectSource(pinList.cmd()); held = null; back = -1; found = { key: "", rows: [] }; openers = {}; input.clear(); pick = 0; peeks = {}; appSource.connectSource(appSource.cmd()); if (owner.cfg.searchHistory) pastList.connectSource(pastList.cmd()); else past = []; ripple.still(); Qt.callLater(rebuild); lastMouse = Qt.point(-1, -1); page.opacity = 0; appear.restart(); page.enter(); input.forceActiveFocus(Qt.OtherFocusReason); handoff.connectSource(handoff.cmd); browser.connectSource(browser.find); recents.connectSource(recents.cmd()); siteList.connectSource(siteList.cmd()); slackList.connectSource(slackList.cmd()); people.connectSource(people.cmd()); learn.connectSource(learn.cmd()); clipAsked = false; clips = []; ratesAsked = false; answers = {}; answerAsked = {} } else { page.leave(); runner.query = ""; finder.stop() }

    mainItem: MouseArea {
        id: page
        anchors.fill: parent
        readonly property bool inFront: Window.active        // (the window's own onActiveChanged is newer than Plasma 6.3)
        onInFrontChanged: if (!inFront && spot.visible) spot.done()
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
        }
        Connections { target: runner; ignoreUnknownSignals: true; function onQueryingChanged() { Qt.callLater(spot.rebuild) } }     // (newer than Plasma 6.3)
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
        // files, looked for a moment after the last letter
        Timer { id: seek; interval: spot.insideOf(input.text) !== null ? 300 : 90; onTriggered: finder.go() }
        P5Support.DataSource {
            id: finder
            engine: "executable"
            property string key: ""
            property string now: ""
            function stop() { seek.stop(); if (now) disconnectSource(now); now = ""; spot.finding = false }
            function go() {
                stop(); var w = spot.want(); if (!w || !spot.visible) return
                key = JSON.stringify(w); spot.finding = true
                now = "python3 -I -S \"$HOME/.local/bin/framework-dots-find\" " + w.map(spot.qq).join(" ") + " 2>/dev/null # " + Date.now(); connectSource(now)
            }
            onNewData: function (c, data) {
                disconnectSource(c); if (c !== now) return
                now = ""; var w = spot.want()
                if (JSON.stringify(w) !== key) { spot.finding = !!w; return }          // you've typed on since: the next search is about to start
                spot.finding = false
                try { spot.found = { key: key, rows: JSON.parse(data["stdout"] || "[]") } } catch (e) { spot.found = { key: key, rows: [] } }
                if (spot.hurry) { spot.hurry = false; spot.rebuild(); spot.run(0) } else Qt.callLater(spot.rebuild)
            }
        }
        // your apps and their actions, read each time Dot Search opens
        P5Support.DataSource {
            id: appSource
            engine: "executable"
            function cmd() { return "python3 -I -S \"$HOME/.local/bin/framework-dots-apps\" 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) { disconnectSource(c); try { spot.appList = JSON.parse(data["stdout"] || "[]") } catch (e) {} Qt.callLater(spot.rebuild) }
        }
        // which apps can open the file you asked more about
        P5Support.DataSource {
            id: withApps
            engine: "executable"
            onNewData: function (c, data) {
                disconnectSource(c)
                var p = c.slice(c.indexOf("framework-dots-apps\" with ") + 26, -12).slice(1, -1).replace(/'\\''/g, "'")
                try { var all = Object.assign({}, spot.openers); all[p] = JSON.parse(data["stdout"] || "[]"); spot.openers = all } catch (e) {}
                Qt.callLater(spot.rebuild)
            }
        }
        P5Support.DataSource {
            id: pinList
            engine: "executable"
            function cmd() { return "python3 -I -S \"$HOME/.local/bin/framework-dots-picks\" pins 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) { disconnectSource(c); try { spot.pins = JSON.parse(data["stdout"] || "[]") } catch (e) { spot.pins = [] } Qt.callLater(spot.rebuild) }
        }
        P5Support.DataSource {
            id: pastList
            engine: "executable"
            function cmd() { return "python3 -I -S \"$HOME/.local/bin/framework-dots-picks\" searches 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) { disconnectSource(c); try { spot.past = JSON.parse(data["stdout"] || "[]") } catch (e) { spot.past = [] } }
        }
        // a look into the file or folder you're on, once you've stayed on it a moment
        Timer { id: look; interval: 70; onTriggered: { var p = spot.pathOf(spot.shown); if (p) peeker.ask(p, spot.big) } }
        P5Support.DataSource {
            id: peeker
            engine: "executable"
            property var asked: ({})
            function ask(p, full) { var c = "python3 -I -S \"$HOME/.local/bin/framework-dots-peek\" " + (full ? "full " : "") + spot.qq(p) + " 2>/dev/null"; asked[c] = [p, full]; connectSource(c) }
            onNewData: function (c, data) {
                disconnectSource(c)
                var a = asked[c]; delete asked[c]; if (!a) return
                try { var all = Object.assign({}, spot.peeks), got = JSON.parse(data["stdout"] || "{}"); got.full = a[1]; if (a[1] || !all[a[0]]) all[a[0]] = got; spot.peeks = all } catch (e) {}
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
            function cmd() { return "python3 -I -S \"$HOME/.local/bin/framework-dots-slack\" 2>/dev/null # " + Date.now() }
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
            function cmd() { return "python3 -I -S \"$HOME/.local/bin/framework-dots-contacts\" 2>/dev/null # " + Date.now() }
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
            function cmd() { return "python3 -I -S \"$HOME/.local/bin/framework-dots-picks\" 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) {
                disconnectSource(c)
                if (/ (add|searched|pin|unpin) /.test(c)) return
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
            function cmd() { return "python3 -I -S \"$HOME/.local/bin/framework-dots-rates\" 2>/dev/null # " + Date.now() }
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
            id: wallList
            engine: "executable"
            // nothing without the moving-dot wallpaper; then the favourites, and the files its screens show now
            function cmd() { return "[ -d \"${XDG_DATA_HOME:-$HOME/.local/share}/plasma/wallpapers/framework.dots.wallpaper\" ] || exit 0; \"$HOME/.local/bin/framework-dots-settings\" fav list 2>/dev/null || echo '[]'; \"$HOME/.local/bin/framework-dots-settings\" playlist list 2>/dev/null || echo '[]'; busctl --user --json=short call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s " + spot.qq("desktops().forEach(function (d) { if (d.wallpaperPlugin != 'framework.dots.wallpaper') return; d.currentConfigGroup = ['Wallpaper', d.wallpaperPlugin, 'General']; ['Video', 'Web', 'Scene'].forEach(function (k) { if (String(d.readConfig('Show' + k)) == 'true') print(d.readConfig(k) + '\\n') }) })") + " 2>/dev/null # " + Date.now() }
            onNewData: function (c, data) {
                disconnectSource(c)
                var l = (data["stdout"] || "").split("\n")
                spot.wallsHere = l[0] !== ""
                try { spot.favWalls = JSON.parse(l[0]).filter(f => f.there).map(f => spot.wallOf(f, f.kind)) } catch (e) { spot.favWalls = [] }
                try { spot.wallLists = JSON.parse(l[1]).map(p => String(p.name)) } catch (e) { spot.wallLists = [] }
                try { spot.wallsOn = String(JSON.parse(l[2]).data[0]).split("\n").filter(x => x) } catch (e) { spot.wallsOn = [] }
                Qt.callLater(spot.rebuild)
            }
        }
        P5Support.DataSource {
            id: wallRest
            engine: "executable"
            function cmd() { return "F=\"$HOME/.local/bin/framework-dots-settings\"; for k in videos webpages scenes; do \"$F\" $k 2>/dev/null || echo '[]'; done # " + Date.now() }
            onNewData: function (c, data) {
                disconnectSource(c)
                var l = (data["stdout"] || "").split("\n"), all = []
                for (var i = 0; i < 3; i++) try { all = all.concat(JSON.parse(l[i]).map(w => spot.wallOf(w, ["video", "web", "scene"][i]))) } catch (e) {}
                spot.otherWalls = all
                Qt.callLater(spot.rebuild)
            }
        }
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
            function cmd() { return "python3 -I -S \"$HOME/.local/bin/framework-dots-recent\" 2>/dev/null # " + Date.now() }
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
            function cmd() { return "python3 -I -S \"$HOME/.local/bin/framework-dots-bookmarks\" '" + browser.exec.replace(/'/g, "") + "' 2>/dev/null # " + Date.now() }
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

        // The entrance: everything but the background grows a little, out from the box (the line you type on)
        readonly property rect box: Qt.rect(head.x, head.y - rowH * 0.12, head.width, head.height + rowH * 0.24)
        property real grown: 1
        transform: Scale { origin.x: page.box.x + page.box.width / 2; origin.y: page.box.y + page.box.height / 2; xScale: page.grown; yScale: page.grown }
        NumberAnimation { id: swell; target: page; property: "grown"; to: 1; duration: Math.min(240, Kirigami.Units.longDuration * 1.2); easing.type: Easing.OutBack; easing.overshoot: 0.5 }
        // and one soft ripple in the wallpaper's dots, once the box is there, or once the glow has landed round it. The faint dots here go along
        property bool glowing: false                // the window glow is on
        readonly property bool gathers: spot.entrance === "gather" && glowing
        function enter() {
            swell.stop(); grown = 1; if (spot.entrance === "off") return
            swell.from = gathers ? 0.985 : 0.91; swell.restart(); if (spot.entrance === "gather") stir.restart()
            glowOn.connectSource(glowOn.cmd); ringSoon.late = false; ringSoon.interval = 120; ringSoon.restart()
        }
        function leave() { stir.stop(); ringSoon.stop(); swell.stop(); opening.stop(); ripple.since = -1; if (wall.item) wall.item.shut() }
        // On a screen with adaptive sync, a full-screen window like this one decides when the screen is drawn: while it draws nothing new, KWin
        // puts off what's above it, over and over, and the glow's flight freezes the whole screen. So it keeps drawing until they've landed
        Rectangle { id: speck; width: 1; height: 1; color: page.dark ? "#000000" : "#f4f4f4"; opacity: 0.02 }
        NumberAnimation { id: stir; target: speck; property: "opacity"; from: 0.02; to: 1; duration: 1400 }
        Timer {
            id: ringSoon
            property bool late: false
            onTriggered: {
                if (page.gathers && !late) { late = true; interval = 500; restart(); return }
                // (page.Screen: a timer isn't on any screen, so a plain Screen says the first one)
                wall.active = true; if (wall.item && wall.item.open(page.Screen.virtualX, page.Screen.virtualY, page.box)) opening.restart()
            }
        }
        // the wallpaper's own file: it knows the wallpapers on every screen (they live in the same Plasma). Without that wallpaper there's no ripple
        Loader { id: wall; active: false; source: "../../../../wallpapers/framework.dots.wallpaper/contents/ui/shared/Ring.qml" }
        P5Support.DataSource {
            id: glowOn
            engine: "executable"
            readonly property string cmd: "kreadconfig6 --file kwinrc --group Plugins --key framework_dots_glowEnabled"
            onNewData: function (c, data) { disconnectSource(c); page.glowing = (data["stdout"] || "").trim() === "true" }
        }

        // the desktop shows through, evenly dimmed (wider than the screen, for while it grows)
        Rectangle { anchors { fill: parent; margins: -0.1 * Math.max(page.width, page.height) } color: page.dark ? "#000000" : "#f4f4f4"; opacity: page.dark ? 0.7 : 0.8 }
        // a faint grid of dots, with a ring running out from the caret at each letter (sources/search/ripple.frag)
        ShaderEffect {
            id: ripple
            anchors.fill: parent
            transform: Scale { origin.x: page.box.x + page.box.width / 2; origin.y: page.box.y + page.box.height / 2; xScale: 1 / page.grown; yScale: xScale }      // (its dots stay put)
            readonly property vector2d size: Qt.vector2d(width, height)
            property vector2d at: Qt.vector2d(0, 0)
            property vector4d ages: Qt.vector4d(-1, -1, -1, -1)
            readonly property color ink: page.ink
            readonly property color accent: page.accent
            readonly property real cell: 14
            property real since: -1                 // the ripple as it opens
            readonly property vector4d box: Qt.vector4d(page.box.x, page.box.y, page.box.width, page.box.height)
            SequentialAnimation {
                id: opening
                NumberAnimation { target: ripple; property: "since"; from: 0; to: 2.6; duration: 2600 }
                ScriptAction { script: ripple.since = -1 }
            }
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
            onTextChanged: { spot.hurry = false; spot.reelAt = -1; spot.held = null; if (spot.back >= 0 && text !== spot.past[spot.back]) spot.back = -1; runner.query = spot.insideOf(text) !== null ? "" : text; spot.pick = 0; spot.finding = !!spot.want(); seek.restart(); if (text !== "") ripple.drop(); Qt.callLater(spot.rebuild) }
            Keys.onUpPressed: if (spot.big) spot.flip(-1); else if (!spot.older()) spot.step(0, -1)
            Keys.onDownPressed: spot.big ? spot.flip(1) : spot.step(0, 1)
            Keys.onLeftPressed: spot.big ? spot.flip(-1) : spot.held ? spot.letGo() : spot.step(-1, 0)
            Keys.onRightPressed: spot.big ? spot.flip(1) : spot.pick < spot.tiles ? spot.step(1, 0) : spot.hold(spot.pick)
            Keys.onTabPressed: if (head.ghost && !spot.big) { text = text + head.ghost; cursorPosition = text.length }
            Keys.onReturnPressed: event => enter(event)
            Keys.onEnterPressed: event => enter(event)
            function enter(event) { var p = spot.pathOf(spot.shown); if (p && event.modifiers & Qt.ControlModifier) spot.showInFolder(p); else if (event.modifiers & Qt.ShiftModifier && (spot.big || spot.canLook(spot.shown))) { if (spot.big) spot.lookSmall(); else spot.lookBig() } else if (spot.big) spot.open(spot.reel[spot.reelAt]); else if (spot.tooSoon()) spot.hurry = true; else spot.run(spot.pick) }
            // what you type always goes at the end, where the caret is
            onCursorPositionChanged: if (cursorPosition !== text.length && selectedText === "") cursorPosition = text.length
            Keys.onPressed: event => {
                if (spot.big && event.key === Qt.Key_Space) { event.accepted = true; spot.lookSmall(); return }
                if (spot.big && (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp)) { event.accepted = true; large.scroll(event.key === Qt.Key_PageDown ? 1 : -1); return }
                if (event.key === Qt.Key_P && event.modifiers === Qt.ControlModifier && !spot.big) { event.accepted = true; spot.togglePin(spot.shown); return }
                var t = event.key === Qt.Key_C && event.modifiers === Qt.ControlModifier ? spot.pathOf(spot.shown) || spot.addressOf(spot.shown) : ""
                if (t) { event.accepted = true; spot.copy(t) }
            }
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
            readonly property string q: spot.held ? spot.held.row.title : input.text
            readonly property var r: spot.held ? null : spot.top
            readonly property bool prefix: !!r && !r.say && q !== "" && r.title.toLowerCase().indexOf(q.toLowerCase()) === 0
            readonly property string ghost: prefix ? r.title.slice(q.length) : ""
            Kirigami.Icon { id: glass; x: page.pad; width: page.pt * 2.9; height: width; anchors.verticalCenter: parent.verticalCenter; source: "edit-find-symbolic"; isMask: true; color: page.ink }
            Text {
                id: typed
                x: glass.x + glass.width + page.dotW * 1.3; width: Math.min(implicitWidth, head.width - x - page.dotW)
                elide: Text.ElideLeft; textFormat: Text.PlainText
                font.family: Kirigami.Theme.defaultFont.family; font.pointSize: page.pt * 2.7; font.italic: head.q === ""
                color: page.ink; opacity: head.q === "" ? 0.42 : 1
                text: input.preeditText && !spot.held ? head.q + input.preeditText : head.q === "" ? "Find something" : head.q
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
                text: { var r = head.r; return head.q === "" ? "" : spot.held ? "" : !r ? (spot.insideOf(input.text) !== null && !spot.want() ? "  a word to look for" : spot.finding ? "  looking\u2026" : runner.querying ? "" : "  nothing found") : head.prefix ? head.ghost : r.say || (r.eq ? " = " + r.title : "") }
            }
        }

        // ---- before you type: the apps you use most ----
        readonly property real start: head.y + head.height + rowH * 0.6
        readonly property real tileH: rowH * 2.5
        Label { id: appsLabel; visible: spot.tiles > 0; x: page.edge + page.pad; y: page.start; text: spot.pinsHere.length ? "PINNED" : "APPS" }
        Label { visible: spot.tiles > spot.pinsHere.length && spot.pinsHere.length > 0; x: tileRow.x + spot.pinsHere.length * (tileRow.tileW + tileRow.spacing) + page.pad; y: page.start; text: "APPS" }
        Row {
            id: tileRow
            x: page.edge; y: appsLabel.y + appsLabel.height + page.rowH * 0.25
            spacing: page.dotW * 1.4
            readonly property real tileW: (page.wide - (spot.appCount - 1) * spacing) / spot.appCount
            Repeater {
                model: spot.rows.slice(0, spot.tiles)
                MouseArea {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool on: index === spot.pick
                    width: tileRow.tileW; height: page.tileH; acceptedButtons: Qt.LeftButton | Qt.RightButton
                    hoverEnabled: true
                    onPositionChanged: mouse => spot.hover(tile, mouse, index)
                    onClicked: mouse => mouse.button === Qt.RightButton ? spot.hold(index) : spot.run(index)
                    Accessible.role: Accessible.Button; Accessible.name: modelData.title; Accessible.onPressAction: spot.run(index)
                    Rectangle {
                        anchors.fill: parent; radius: 8; color: Qt.rgba(page.ink.r, page.ink.g, page.ink.b, tile.on ? 0.12 : 0.05)
                        border.width: 1; border.color: tile.on ? page.accent : Qt.rgba(page.ink.r, page.ink.g, page.ink.b, 0.12)
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on border.color { ColorAnimation { duration: 120 } }
                    }
                    Kirigami.Icon { width: page.rowH * 1.05; height: width; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.17; source: spot.iconOf(tile.modelData); fallback: "application-x-executable" }
                    Words { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.7; width: Math.min(implicitWidth, parent.width - page.dotW * 1.6); text: tile.modelData.title; opacity: tile.on ? 1 : 0.75 }
                }
            }
        }
        Label { id: recentLabel; visible: !spot.held && input.text === "" && spot.rows.length > spot.tiles; x: page.edge + page.pad; y: spot.tiles ? tileRow.y + page.tileH + page.rowH * 0.6 : page.start; text: "RECENT" }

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
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => mouse.button === Qt.RightButton ? spot.hold(at) : spot.run(at)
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
            readonly property var r: spot.shown
            readonly property var p: r && spot.pathOf(r) ? spot.peeks[spot.pathOf(r)] || null : null       // what framework-dots-peek said about it
            readonly property var hit: r && r.lines || null                    // what was found inside it
            readonly property string colour: r && r.colour || ""
            readonly property string words: hit ? hit.slice(1).join("\n") : r && r.clip ? r.text.split("\n").slice(0, 40).join("\n") : (p && p.text || "").split("\n").slice(0, 40).join("\n")
            readonly property string shot: p && p.image ? "file://" + String(p.image).split("/").map(encodeURIComponent).join("/") : ""
            readonly property var items: (p && p.items || []).slice(0, 9)
            readonly property bool plain: (shot === "" || snap.status === Image.Error) && words === "" && !items.length
            visible: page.side && !!r && (!!spot.held || spot.pick >= spot.tiles)
            x: page.edge + page.listW + page.dotW * 3; width: page.wide - page.listW - page.dotW * 3
            y: list.y; height: Math.min(width * 0.9, hints.y - y - page.rowH * 0.5)
            radius: 10; color: page.dark ? "#d9141414" : "#e6ffffff"; border.width: 1; border.color: Qt.rgba(page.ink.r, page.ink.g, page.ink.b, 0.16)
            Item {
                id: view
                anchors { fill: parent; margins: page.dotW * 1.2; bottomMargin: about.height + page.dotW * 2.2 }
                clip: true
                Image {
                    id: snap
                    anchors.fill: parent; visible: card.shot !== ""; source: visible ? card.shot : ""
                    asynchronous: true; mipmap: true; fillMode: Image.PreserveAspectFit; sourceSize: Qt.size(1000, 1000); autoTransform: true
                }
                Text {
                    anchors.fill: parent; visible: card.words !== "" && card.shot === ""
                    text: !visible ? "" : card.hit ? card.hit.slice(1).map(l => spot.paint(l, (spot.insideOf(input.text) || "").split(/\s+/))).join("<br>") : card.words
                    textFormat: card.hit ? Text.StyledText : Text.PlainText; wrapMode: card.r && (card.r.clip || card.hit) ? Text.Wrap : Text.NoWrap; clip: true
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
                    anchors.centerIn: parent; width: Math.round(Math.min(200, parent.height * 0.62, parent.width * 0.62))
                    visible: card.plain && !!card.r && !card.r.eq && card.colour === ""; row: visible ? card.r : null
                }
            }
            // a colour, as a disc of dots
            Canvas {
                id: disc
                anchors.centerIn: view; visible: card.colour !== ""; width: Math.round(Math.min(view.width, view.height) * 0.8); height: width
                property string tint: card.colour
                onTintChanged: requestPaint(); onWidthChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d"), n = 21, s = width / n; c.reset(); if (!tint) return
                    c.fillStyle = tint
                    for (var y = 0; y < n; y++) for (var x = 0; x < n; x++) if (Math.hypot(x - 10, y - 10) <= 10.3) { c.beginPath(); c.arc((x + 0.5) * s, (y + 0.5) * s, s * 0.44, 0, 6.2832); c.fill() }
                }
            }
            MouseArea { anchors.fill: parent; cursorShape: spot.canLook(spot.shown) ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: spot.lookBig() }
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
        Timer { id: noteEnd; interval: 1800; onTriggered: spot.note = "" }
        Label {
            id: hints
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: page.rowH }
            text: spot.note ? spot.note : spot.held ? "ENTER CHOOSE    LEFT GO BACK" : input.text === "" ? "ARROWS CHOOSE    ENTER OPEN" + (spot.pick < spot.tiles && spot.pinOf(spot.top) ? "    CTRL+P " + (spot.pinned(spot.top) ? "UNPIN" : "PIN") : "") + (spot.past.length ? "    UP LAST SEARCH" : "") + "    ESC CLOSE"
                : (spot.top && spot.top.verb === "Copy" ? "ENTER COPY" : "ENTER OPEN") + (spot.canLook(spot.top) ? "    SHIFT+ENTER BIGGER" : "") + (spot.moreOf(spot.top).length ? "    RIGHT MORE" : "") + (head.ghost ? "    TAB FINISH THE WORD" : "") + "    ESC CLOSE"
            opacity: spot.note ? 0.8 : 0.35
        }

        // ---- the big preview ----
        MouseArea {
            id: large
            anchors.fill: parent; z: 5; visible: opacity > 0; opacity: spot.big ? 1 : 0; hoverEnabled: visible
            Behavior on opacity { NumberAnimation { duration: Math.min(140, Kirigami.Units.longDuration) } }
            property var r: null                                    // stays while it fades away
            readonly property var now: spot.big ? spot.reel[spot.reelAt] : null
            onNowChanged: if (now) { r = now; flick.contentY = 0 }
            readonly property var p: r && spot.pathOf(r) ? spot.peeks[spot.pathOf(r)] || null : null
            readonly property string shot: p && p.image ? "file://" + String(p.image).split("/").map(encodeURIComponent).join("/") : ""
            readonly property string words: r && r.clip ? r.text : p && p.text || ""
            readonly property var items: p && p.items || []
            function scroll(d) { flick.contentY = Math.max(0, Math.min(Math.max(0, flick.contentHeight - flick.height), flick.contentY + d * flick.height * 0.85)) }
            onClicked: spot.lookSmall()
            onWheel: wheel => { flick.contentY = Math.max(0, Math.min(Math.max(0, flick.contentHeight - flick.height), flick.contentY - wheel.angleDelta.y)) }
            Rectangle { anchors.fill: parent; color: page.dark ? "#0b0b0b" : "#f4f4f4" }
            Item {
                id: stage
                anchors { fill: parent; margins: page.rowH; bottomMargin: caption.height + page.rowH * 1.6 }
                Image {
                    id: poster
                    anchors.fill: parent; visible: large.shot !== ""; source: visible && large.visible ? large.shot : ""
                    asynchronous: true; mipmap: true; autoTransform: true; sourceSize: Qt.size(4096, 4096)
                    fillMode: large.p && large.p.w && large.p.w <= width && large.p.h <= height ? Image.Pad : Image.PreserveAspectFit      // small ones stay their own size
                }
                Flickable {
                    id: flick
                    anchors { top: parent.top; bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                    width: Math.min(parent.width, page.dotW * 110); visible: large.shot === "" && large.words !== ""
                    clip: true; interactive: false; contentHeight: story.implicitHeight
                    Behavior on contentY { NumberAnimation { duration: Math.min(120, Kirigami.Units.longDuration); easing.type: Easing.OutCubic } }
                    Text { id: story; width: flick.width; text: flick.visible ? large.words : ""; textFormat: Text.PlainText; wrapMode: Text.Wrap; font.family: "Space Mono"; font.pointSize: page.pt * 1.2; lineHeight: 1.15; color: page.ink; opacity: 0.85 }
                }
                Grid {
                    id: shelf
                    anchors.horizontalCenter: parent.horizontalCenter; visible: large.shot === "" && large.items.length > 0
                    readonly property int fits: Math.max(1, Math.floor(stage.height / (page.rowH * 0.9)))
                    flow: Grid.TopToBottom; rows: Math.min(fits, 20); columnSpacing: page.dotW * 3
                    Repeater {
                        model: shelf.visible ? large.items.slice(0, shelf.rows * 3) : []
                        Item {
                            required property var modelData
                            width: Math.min(stage.width / 3 - page.dotW * 3, page.dotW * 36); height: page.rowH * 0.9
                            Kirigami.Icon { id: si; width: 22; height: 22; anchors.verticalCenter: parent.verticalCenter; source: parent.modelData[1] ? "folder-symbolic" : "text-x-generic"; opacity: 0.8 }
                            Words { x: si.width + page.dotW * 1.2; width: parent.width - x; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[0]; font.pointSize: page.pt * 1.25 }
                        }
                    }
                }
                RowIcon { anchors.centerIn: parent; width: Math.min(220, parent.height * 0.5); visible: !!large.p && (large.shot === "" || poster.status === Image.Error) && large.words === "" && !large.items.length; row: visible ? large.r : null }
            }
            Column {
                id: caption
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: page.rowH }
                Words { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, parent.width); text: large.r ? large.r.title : ""; font.bold: true; font.pointSize: page.pt * 1.4; elide: Text.ElideMiddle }
                Words { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, parent.width); text: large.r ? [spot.facts(large.r, large.p), spot.reel.length > 1 ? spot.reelAt + 1 + " of " + spot.reel.length : ""].filter(x => x).join("  \u00b7  ") : ""; opacity: 0.6 }
                Item { width: 1; height: page.rowH * 0.3 }
                Label { anchors.horizontalCenter: parent.horizontalCenter; opacity: 0.35; text: (spot.reel.length > 1 ? "ARROWS NEXT    " : "") + (flick.visible && flick.contentHeight > flick.height ? "PAGE DOWN SCROLL    " : "") + "ENTER OPEN    ESC GO BACK" }
            }
        }
    }
}
