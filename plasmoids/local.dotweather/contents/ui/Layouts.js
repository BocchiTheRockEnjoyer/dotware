.pragma library
.import "DotFont.js" as DotFont
// The weather board's other layouts, 128 x 62 dots each: draw() writes one with put(x, y, s).
// s: 1 lit, 2 accent, 3 dim, 5 faint, 6 quiet, 7 soft
// d: { name, words, kind, t, unit ("" or the letter to show), day (today), days (after today), hours ([{ t, c, h, day }] from this
//    one on), kindOf(code, day), wet(code), stamp(hour), frame }; pic(name, x, y, size, still) draws a picture, 11 dots x size
var W = 128, H = 62

function draw(layout, put, pic, d) {
    var fine = DotFont.fine, small = DotFont.small
    function wide(str, f) { return DotFont.width(f || fine, str) }
    function box(x, y, w, h, c) { for (var a = 0; a < w; a++) for (var b = 0; b < h; b++) put(x + a, y + b, c) }
    function text(str, x, y, c, f) { DotFont.write(put, f || fine, str, x, y, c) }
    // in the small letters if it's too long for the room, and then cut
    function fit(str, x, y, room, c, right) {
        var f = fine
        if (wide(str) > room) { f = small; y++; str = str.slice(0, Math.max(0, Math.floor((room + 1) / 4))).trim() }
        text(str, right ? x - wide(str, f) : x, y, c, f)
    }
    function middle(str, x, y, c, f) { text(str, Math.round(x - wide(str, f) / 2), y, c, f) }
    // the temperature in the clock's digits, k dots to a pixel or smaller to fit the room; returns its width
    function size(k) { var w = 0; String(d.t).split("").forEach(function (c) { w += (c === "-" ? 4 : 6) * k }); return w + Math.max(k, d.unit ? 3 : 0) }
    function number(x, y, k, room, right) {
        while (k > 1 && size(k) > room) { k--; y += 3 }
        var w = size(k); if (right) x -= w
        String(d.t).split("").forEach(function (c) {
            if (c === "-") { box(x, y + 3 * k, 3 * k, k, 1); x += 4 * k; return }
            var g = DotFont.big[Number(c)]
            for (var r = 0; r < 7; r++) for (var o = 0; o < 5; o++) if (g[r][o] === "#") box(x + o * k, y + r * k, k, k, 1)
            x += 6 * k
        })
        box(x, y, k, k, 2); if (d.unit) text(d.unit, x, y + k + 2, 2, small)
        return w
    }
    var deg = function (v) { return v + "°" }, rain = d.day.p + "%", wetDay = d.day.p >= 50, both = d.day.hi + "/" + d.day.lo

    if (layout === "strip" || layout === "hours") { if (d.hours.length < 10) layout = "tiles" }       // no hours came

    if (layout === "hours") {               // labels, and the next twelve hours as a graph
        pic(d.kind, 4, 5, 2); number(31, 6, 3, 48)
        ;[["HIGH", deg(d.day.hi), 1], ["LOW", deg(d.day.lo), 1], ["RAIN", rain, wetDay ? 2 : 1]].forEach(function (l, i) {
            text(l[0], 84, 6 + i * 10, 3, small); fit(l[1], 125, 5 + i * 10, 23, l[2], true) })
        var v = d.hours.map(function (h) { return h.t }), lo = Math.min.apply(null, v), span = Math.max(4, Math.max.apply(null, v) - lo), n = v.length - 1
        for (var x = 0; x < 120; x++) {
            var at = x / 119 * n, k = Math.min(n - 1, Math.floor(at)), f = at - k; f = f * f * (3 - 2 * f)
            var high = 2 + Math.round((v[k] + (v[k + 1] - v[k]) * f - lo) / span * 13)
            box(4 + x, 53 - high, 1, high, 6); put(4 + x, 53 - high, 2)
        }
        text("NOW", 4, 55, 3, small)
        for (var i = 3; i < n; i += 3) middle(d.stamp(d.hours[i].h), 4 + i / n * 119, 55, 3, small)
    } else if (layout === "strip") {        // now and three later times
        var top = deg(d.day.hi) + "/" + deg(d.day.lo)
        fit(d.name, 4, 4, 114 - wide(top), 1); text(top, 124 - wide(top), 4, 3); box(4, 14, 120, 1, 3)
        for (i = 0; i < 4; i++) {
            var h = d.hours[i * 3], c = 16 + i * 32
            middle(i ? d.stamp(h.h) : "NOW", c, 18, i ? 3 : 2)
            pic(i ? d.kindOf(h.c, h.day) : d.kind, c - 11, 27, 2, i > 0); middle(deg(i ? h.t : d.t), c + 1, 52, 1)
        }
    } else if (layout === "range") {        // between today's low and high
        pic(d.kind, 4, 5, 3); var w = number(43, 9, 3, 45), room = 77 - w
        fit(d.words, 125, 5, room, 2, true); text("RAIN", 110, 18, 3, small); text(rain, 125 - wide(rain), 25, wetDay ? 2 : 1)
        var from = deg(d.day.lo), to = deg(d.day.hi), x0 = 9 + wide(from), reach = 115 - wide(to) - wide(from)
        text(from, 4, 49, 3); text(to, 125 - wide(to), 49, 1)
        var mark = Math.round((reach - 5) * (d.day.hi > d.day.lo ? Math.max(0, Math.min(1, (d.t - d.day.lo) / (d.day.hi - d.day.lo))) : 0.5))
        box(x0, 51, reach, 3, 5); box(x0, 51, mark, 3, 1); box(x0 + mark, 49, 5, 7, 2)
    } else if (layout === "week") {         // today, and the next four days
        pic(d.kind, 8, 5, 2); var wn = size(3) > 38 ? 2 : 3
        number(Math.round(21 - Math.min(38, size(wn)) / 2), 30, 3, 38); middle(both, 21, 55, 3, small)
        for (var y = 4; y < 58; y += 2) put(43, y, 3)
        var least = Math.min.apply(null, d.days.map(function (q) { return q.lo })), most = Math.max.apply(null, d.days.map(function (q) { return q.hi }))
        d.days.slice(0, 4).forEach(function (q, i) {
            var y = 4 + i * 14, scale = 21 / Math.max(1, most - least), a = Math.round((q.lo - least) * scale), b = Math.max(a + 2, Math.round((q.hi - least) * scale))
            text(q.name, 48, y + 3, 1); pic(d.kindOf(q.c, 1), 62, y, 1, true)
            text(String(q.lo), 88 - wide(String(q.lo), small), y + 4, 3, small); text(String(q.hi), 125 - wide(String(q.hi), small), y + 4, 1, small)
            box(91, y + 5, 21, 2, 5); box(91 + a, y + 5, b - a, 2, 1); box(91 + b - 2, y + 5, 2, 2, 2)
        })
    } else if (layout === "words") {        // what's coming
        pic(d.kind, 5, 5, 2); number(33, 6, 3, 48); fit(both, 125, 6, 41, 3, true); text(rain, 125 - wide(rain), 18, wetDay ? 2 : 1)
        box(4, 34, 120, 1, 3)
        var said = say(d); fit(said[0], 4, 39, 120, 1); fit(said[1], 4, 50, 120, 3)
    } else if (layout === "scene") {        // a landscape, and the weather in its sky
        var kind = d.kind, fr = d.frame, ground = []
        for (x = 0; x < W; x++) {
            ground.push(Math.round(7 + Math.pow(x / 127, 2) * 9 + 2 * Math.sin(x / 9)))
            for (y = 0; y < ground[x]; y++) if (Math.min(x, W - 1 - x) + y >= 4 && x > 0 && x < W - 1 && y > 0) put(x, H - 1 - y, y < ground[x] - 1 ? 6 : kind === "snow" ? 1 : 3)
        }
        var disc = function (cx, cy, r, c) { for (var a = -r; a <= r; a++) for (var b = -r; b <= r; b++) if (Math.sqrt(a * a + b * b) < r - 0.4 && cy + b > 1) put(cx + a, cy + b, c) }
        var cloud = function (x, y) { disc(x, y, 7, 7); disc(x + 11, y - 4, 9, 7); disc(x + 23, y, 7, 7); box(x - 4, y, 32, 8, 7); for (var a = -8; a < 33; a++) for (var b = 8; b < 12; b++) if (y + b < 40) put(x + a, y + b, 0) }
        if (kind === "sun" || kind === "partly") {
            var sx = kind === "sun" ? 102 : 108, sy = kind === "sun" ? 19 : 15
            disc(sx, sy, 9, 2)
            for (i = 0; i < 12; i++) for (var r = 11; r < ((i + (fr >> 2)) % 2 ? 13 : 15); r++) put(sx + Math.round(Math.cos(i * Math.PI / 6) * r), sy + Math.round(Math.sin(i * Math.PI / 6) * r), 2)
            if (kind === "partly") cloud(85, 25)
        } else if (kind === "moon") {
            pic("moon", 91, 7, 2, true)
            ;[[82, 9], [120, 13], [86, 30], [117, 34], [101, 37], [79, 20]].forEach(function (p, i) { put(p[0], p[1], ((fr >> 2) + i) % 5 === 0 ? 3 : 1) })
        } else if (kind === "fog") {
            for (i = 0; i < 6; i++) for (x = 0; x < 34 + (i * 13) % 12; x++) put(78 + (i * 7) % 9 + x, 9 + i * 6, i % 2 ? 3 : 7)
        } else {
            // what falls stops at the hills; the drops are spread so that no two columns move together
            var spots = [3, 0, 5, 2, 7, 4, 1, 6]
            if (kind !== "cloud") for (i = 0; i < 16; i++) {
                x = 80 + i * 2.6; var sky = H - ground[Math.round(x)] - 20, step = kind === "snow" ? fr >> 1 : fr * 3
                for (var j = 0; j < (kind === "snow" ? 3 : 2); j++) {
                    y = (step + spots[i % 8] * 5 + i * 3 + j * Math.floor(sky / (kind === "snow" ? 3 : 2))) % sky
                    if (kind === "snow") put(Math.round(x) + ((y >> 2) + i) % 2, 20 + y, i % 3 ? 1 : 3)
                    else for (r = 0; r < 3 && y + r < sky; r++) put(Math.round(x), 20 + y + r, i % 4 ? 3 : 2)
                }
            }
            cloud(87, 12); if (kind === "cloud") cloud(78, 27)
            if (kind === "storm" && fr % 14 < 3) ["...##", "..##.", ".##..", "#####", "..##.", ".##..", "##..."].forEach(function (l, r) { for (var c = 0; c < 5; c++) if (l[c] === "#") box(94 + c * 2, 20 + r * 2, 2, 2, 2) })
        }
        number(5, 6, 4, 66); text(d.words, 5, 40, 2, wide(d.words) > 40 ? small : fine)
        var after = 11 + wide(d.words, wide(d.words) > 40 ? small : fine); fit(both, after, wide(d.words) > 40 ? 39 : 40, 76 - after, 3)
    } else {                                // "tiles"
        w = number(98, 5, 4, 54, true); room = 90 - w
        fit(d.name, 4, 5, room, 1); fit(d.words, 4, 17, room, 2); pic(d.kind, 101, 8, 2)
        ;[["HIGH", deg(d.day.hi), 1], ["LOW", deg(d.day.lo), 1], ["RAIN", rain, wetDay ? 2 : 1]].forEach(function (l, i) {
            var x = 4 + i * 41
            for (var a = 0; a < 38; a++) for (var b = 0; b < 20; b++) if (Math.min(a, 37 - a) + Math.min(b, 19 - b) >= 2) put(x + a, 38 + b, 5)
            for (a = 0; a < 34; a++) for (b = 0; b < 15; b++) put(x + 2 + a, 41 + b, 5)
            middle(l[0], x + 19, 41, 3, small); middle(l[1], x + 19, 48, l[2])
        })
    }
}

// Two lines about the next twelve hours: when it starts or stops raining, and where the temperature is going
function say(d) {
    var h = d.hours, n = h.length, i
    if (n < 6) return [d.words, "HIGH " + d.day.hi + "° LOW " + d.day.lo + "°"]
    var fall = { rain: "RAIN", snow: "SNOW", storm: "STORMS" }, now = fall[d.kind], first
    if (now) {
        for (i = 1; i < n && d.wet(h[i].c); i++) ;
        first = i < n ? now + " UNTIL " + d.stamp(h[i].h) : now + " FOR " + (n - 1) + " HOURS"
    } else {
        for (i = 1; i < n && !d.wet(h[i].c); i++) ;
        first = i < n ? fall[d.kindOf(h[i].c, 1)] + " FROM " + d.stamp(h[i].h) : "DRY FOR " + (n - 1) + " HOURS"
    }
    var up = 0, down = 0
    for (i = 1; i < n; i++) { if (h[i].t > h[up].t) up = i; if (h[i].t < h[down].t) down = i }
    var rises = h[up].t - d.t >= 2, falls = d.t - h[down].t >= 2
    var second = rises && (!falls || up < down) ? "UP TO " + h[up].t + "° AT " + d.stamp(h[up].h) : falls ? "DOWN TO " + h[down].t + "° AT " + d.stamp(h[down].h) : "STAYING AROUND " + d.t + "°"
    return [first, second]
}
