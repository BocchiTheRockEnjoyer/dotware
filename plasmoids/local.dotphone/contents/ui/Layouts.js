.pragma library
.import "DotFont.js" as DotFont
// The phone board's other layouts, 128 x 68 dots each. draw() writes the dots with put(x, y, s) and says where the button
// is and what the charging wave runs through:  { button: [x, y, w, h] or null, wave: [[x, y, w, h, how far along 0..1], ...] }
// s: 1 lit, 2 accent, 3 dim, 4 red, 5 faint, 6 dark (on the button), 7 soft green, 8 green
var W = 128
var bell = ["....#....", "...###...", "..#####..", "..#####..", "..#####..", ".#######.", "#########", ".........", "....#...."]

// d: { name, bars (-1: unknown), known, charge, low, charging, label, near, ring ("": no button, or the word on it) }
function draw(layout, put, d) {
    var wave = [], button = null, s = d.low ? 4 : 1, mark = d.low ? 4 : 2, full = d.charging ? 7 : s, tip = d.charging ? 7 : mark
    var said = d.known ? d.label : d.near ? "NO INFO" : "OUT OF REACH", tone = d.low ? 4 : d.charging ? 8 : 3

    function box(x, y, w, h, c) { for (var a = 0; a < w; a++) for (var b = 0; b < h; b++) put(x + a, y + b, c) }
    // in the small letters if it's too long for the room, and then cut
    function fit(str, x, y, room, c) {
        var f = DotFont.fine
        if (DotFont.width(f, str) > room) { f = DotFont.small; y++; str = str.slice(0, Math.floor((room + 1) / 4)).trim() }
        DotFont.write(put, f, str, x, y, c)
    }
    function right(str, x, y, c) { DotFont.write(put, DotFont.fine, str, x - DotFont.width(DotFont.fine, str), y, c) }
    function signal(x, y) { if (d.bars >= 0) for (var i = 0; i < 4; i++) box(x + i * 6, y + 2 * (3 - i), 4, 2 * i + 2, i < d.bars ? 1 : 3) }
    // the charge in the clock's digits; returns where it ends
    function number(x, y, k) {
        String(d.charge).split("").forEach(function (n) {
            var g = DotFont.big[Number(n)]
            for (var r = 0; r < 7; r++) for (var c = 0; c < 5; c++) if (g[r][c] === "#") box(x + c * k, y + r * k, k, k, s)
            x += 6 * k
        })
        return x - k
    }
    function rounded(x, y, w, h, cut, c) { for (var a = 0; a < w; a++) for (var b = 0; b < h; b++) if (Math.min(a, w - 1 - a) + Math.min(b, h - 1 - b) >= cut) put(x + a, y + b, c) }
    function press(x, y, w, h) {
        if (!d.ring) return
        button = [x, y, w, h]; rounded(x, y, w, h, 3, 2)
        var l = Math.round(x + (w - DotFont.width(DotFont.fine, d.ring) - 13) / 2), t = y + (h - 9) / 2
        for (var r = 0; r < 9; r++) for (var c = 0; c < 9; c++) if (bell[r][c] === "#") put(l + c, t + r, 6)
        DotFont.write(put, DotFont.fine, d.ring, l + 13, t + 1, 6)
    }
    function bar(x, y, w, h) {
        box(x, y, w, h, 5)
        if (!d.known) return
        var lit = Math.max(2, Math.round(w * d.charge / 100))
        box(x, y, lit, h, full); box(x + lit - 2, y, 2, h, tip)
        if (d.charging) for (var i = 0; i < lit; i++) wave.push([x + i, y, 1, h, i / lit])
    }

    if (layout === "phone") {               // a phone that fills up like a glass
        for (var a = 0; a < 34; a++) for (var b = 0; b < 60; b++) {
            var edge = Math.min(a, 33 - a, b, 59 - b), corner = Math.min(a, 33 - a) + Math.min(b, 59 - b)
            if (corner >= 4 && (edge < 2 || corner < 5)) put(5 + a, 4 + b, 1)
        }
        box(17, 8, 10, 2, 3)
        var lit = d.known ? Math.max(2, Math.round(48 * d.charge / 100)) : 0
        for (var i = 0; i < 48; i++) {
            if (i < lit) { box(9, 59 - i, 26, 1, i === lit - 1 ? tip : full); if (d.charging) wave.push([9, 59 - i, 26, 1, i / lit]) }
            else if (i % 2 === 0) for (a = 0; a < 26; a += 2) put(9 + a, 59 - i, 5)
        }
        fit(d.name, 48, 5, d.bars >= 0 ? 50 : 76, 1); signal(102, 4)
        if (d.known) { var x = number(48, 18, 4); if (d.charge < 100) DotFont.write(put, DotFont.fine, "%", x + 3, 18, mark) }
        fit(said, 48, 55, d.ring ? 50 : 76, tone)
        if (d.ring) { right(d.ring, 125, 55, 2); button = [95, 51, 32, 15] }
    } else if (layout === "dial") {         // the charge as a ring
        for (a = 0; a < 60; a++) for (b = 0; b < 60; b++) {
            var far = Math.sqrt((a - 29.5) * (a - 29.5) + (b - 29.5) * (b - 29.5))
            if (far < 25 || far >= 29.5) continue
            var part = (Math.atan2(a - 29.5, 29.5 - b) / (2 * Math.PI) + 1) % 1, on = d.known && part < d.charge / 100
            put(4 + a, 4 + b, on ? full : 5)
            if (on && d.charging) wave.push([4 + a, 4 + b, 1, 1, part * 100 / d.charge])
        }
        var n = String(d.charge).length, k = n > 2 ? 2 : 3
        if (d.known) number(34 - Math.floor((n * 6 - 1) * k / 2), Math.round(34 - 3.5 * k), k)
        fit(d.name, 72, 8, 52, 1); signal(72, 20); fit(said, 72, d.ring ? 34 : 40, 53, tone)
        press(72, 46, 52, 17)
    } else if (layout === "list") {         // a line each
        var top = d.known ? (d.label === "BATTERY" ? "" : d.label) : said
        fit(d.name, 4, 4, 118 - (top ? DotFont.width(DotFont.fine, top) + 6 : 0), 1)
        if (top) right(top, 124, 4, tone)
        box(4, 14, 120, 1, 3)
        var y = d.ring ? 21 : 26, gap = d.ring ? 16 : 19
        DotFont.write(put, DotFont.fine, "BATT", 4, y, 3); DotFont.write(put, DotFont.fine, "NET", 4, y + gap, 3)
        var cells = d.known ? Math.max(1, Math.round(d.charge / 10)) : 0
        for (i = 0; i < 10; i++) {
            box(34 + i * 6, y - 1, 4, 9, i >= cells ? 5 : i === cells - 1 ? tip : full)
            if (i < cells && d.charging) wave.push([34 + i * 6, y - 1, 4, 9, i / cells])
        }
        for (i = 0; i < 4; i++) box(34 + i * 15, y + gap - 1, 13, 9, i < d.bars ? 1 : 5)
        right(d.known ? d.charge + "%" : "-", 124, y, s)
        right(["-", "NONE", "WEAK", "FAIR", "GOOD", "FULL"][Math.max(-1, Math.min(4, d.bars)) + 1], 124, y + gap, 1)
        if (d.ring) { DotFont.write(put, DotFont.fine, "FIND", 4, 53, 3); press(34, 49, 90, 15) }
    } else {                                // "split": the battery, and one big button
        var room = d.ring ? 76 : 120
        fit(d.name, 4, 5, room - (d.bars >= 0 ? 26 : 0), 1); signal(4 + room - 22, 4)
        if (d.known) { x = number(4, 19, 4); if (d.charge < 100) DotFont.write(put, DotFont.fine, "%", x + 3, 19, mark) }
        else fit(said, 4, 28, room, 3)
        bar(4, 54, room, 8)
        if (d.ring) {
            button = [84, 4, 40, 60]; rounded(84, 4, 40, 60, 4, 2)
            for (var r = 0; r < 9; r++) for (var c = 0; c < 9; c++) if (bell[r][c] === "#") box(91 + c * 3, 13 + r * 3, 3, 3, 6)
            DotFont.write(put, DotFont.fine, d.ring, Math.round(104 - DotFont.width(DotFont.fine, d.ring) / 2), 48, 6)
        }
    }
    return { button: button, wave: wave }
}
