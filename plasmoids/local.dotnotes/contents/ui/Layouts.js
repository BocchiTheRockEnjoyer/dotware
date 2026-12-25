.pragma library
.import "DotFont.js" as DotFont
// The notes board's layouts, 128 dots across: draw() writes one with put(x, y, s) and returns the places to click,
// { x, y, w, h } with one of: note (its number, to tick it), edit (write), to (the note to show first)
// s: 1 lit, 2 accent, 3 dim, 5 faint, 8 green, 9 soft
// d: { notes: [{ text, done }], first (the note at the top of a long list), over (the note under the pointer, or -1), date }
var W = 128
var heights = { list: 80, receipt: 98, sticky: 84, garden: 84 }

// What people put in notes that the boards' font hasn't got
var more = {
    ",": [".....", ".....", ".....", ".....", ".....", "..#..", ".#..."], "!": ["..#..", "..#..", "..#..", "..#..", "..#..", ".....", "..#.."],
    "?": [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."], "+": [".....", "..#..", "..#..", "#####", "..#..", "..#..", "....."],
    "&": [".##..", "#..#.", "#.#..", ".#...", "#.#.#", "#..#.", ".##.#"], "(": ["...#.", "..#..", ".#...", ".#...", ".#...", "..#..", "...#."],
    ")": [".#...", "..#..", "...#.", "...#.", "...#.", "..#..", ".#..."], "=": [".....", ".....", "#####", ".....", "#####", ".....", "....."],
    "\"": [".#.#.", ".#.#.", ".....", ".....", ".....", ".....", "....."], ";": [".....", "..#..", "..#..", ".....", "..#..", "..#..", ".#..."],
    "#": [".#.#.", ".#.#.", "#####", ".#.#.", "#####", ".#.#.", ".#.#."], "_": [".....", ".....", ".....", ".....", ".....", ".....", "#####"],
    "*": [".....", "#.#.#", ".###.", "#####", ".###.", "#.#.#", "....."], "@": [".###.", "#...#", "#.###", "#.#.#", "#.###", "#....", ".###."],
    "$": ["..#..", ".####", "#.#..", ".###.", "..#.#", "####.", "..#.."], "£": ["..##.", ".#..#", ".#...", "###..", ".#...", ".#...", "#####"],
    "€": ["..###", ".#...", "####.", ".#...", "####.", ".#...", "..###"] }
var small = {
    ",": ["...", "...", "...", ".#.", "#.."], "!": [".#.", ".#.", ".#.", "...", ".#."], "?": ["##.", "..#", ".#.", "...", ".#."], "+": ["...", ".#.", "###", ".#.", "..."],
    "&": [".#.", "#.#", ".#.", "#.#", ".##"], "(": [".#.", "#..", "#..", "#..", ".#."], ")": [".#.", "..#", "..#", "..#", ".#."] }
var fine = Object.assign({}, DotFont.fine, more), tiny = Object.assign({}, DotFont.small, small)

// The text as the board can write it: capitals without accents, no emoji, and ? for letters it doesn't have
function plain(s) {
    s = String(s).replace(/[‘’`]/g, "'").replace(/[“”]/g, "\"").replace(/[–—]/g, "-").replace(/…/g, "...").replace(/ß/g, "ss").replace(/\t/g, " ")
    s = s.replace(/[\ud800-\udfff\u2600-\u27bf\ufe0f\u200d]/g, "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toUpperCase()
    return s.split("").map(function (c) { return fine[c] ? c : "?" }).join("").trim()
}

// In lines of at most n letters, at most `most` of them, the last ending in .. if there was more
function wrap(s, n, most) {
    var lines = [], line = ""
    s.split(/ +/).forEach(function (w) {
        while (w.length > n) { if (line) { lines.push(line); line = "" } lines.push(w.slice(0, n)); w = w.slice(n) }
        if (!w) return
        if (line && line.length + 1 + w.length > n) { lines.push(line); line = w } else line += (line ? " " : "") + w
    })
    if (line) lines.push(line)
    if (lines.length > most) { lines = lines.slice(0, most); lines[most - 1] = lines[most - 1].slice(0, n - 2) + ".." }
    return lines
}

function draw(layout, put, d) {
    var hits = [], notes = d.notes, count = notes.length, done = notes.filter(function (n) { return n.done }).length, H = heights[layout]
    function box(x, y, w, h, s) { for (var a = 0; a < w; a++) for (var b = 0; b < h; b++) put(x + a, y + b, s) }
    function wide(t) { return DotFont.width(fine, t) }
    function text(t, x, y, s) { DotFont.write(put, fine, t, x, y, s) }
    function right(t, x, y, s) { text(t, x - wide(t), y, s) }
    function middle(t, y, s) { text(t, Math.round((W - wide(t)) / 2), y, s) }
    function dots(list, x, y, s) { list.forEach(function (q) { put(x + q[0], y + q[1], s) }) }
    function hit(x, y, w, h, what) { hits.push(Object.assign({ x: x, y: y, w: w, h: h }, what)) }
    function pencil(x, y) {
        [".....#.", "....###", "...###.", "..###..", ".###...", "##.....", "#......"].forEach(function (r, j) { for (var i = 0; i < 7; i++) if (r[i] === "#") put(x + i, y + j, 3) })
        hit(x - 4, y - 5, 15, 15, { edit: true })
    }
    function tick(x, y) { dots([[0, 3], [1, 4], [2, 5], [3, 4], [4, 3], [5, 2], [6, 1], [0, 2], [1, 3], [2, 4], [3, 3], [4, 2], [5, 1], [6, 0]], x, y, 2) }

    if (!count) { middle("CLICK TO WRITE", Math.floor(H / 2) - 10, 3); middle("A NOTE", Math.floor(H / 2) + 2, 3); hit(0, 0, W, H, { edit: true }); return hits }

    // the notes from d.first in `lines` lines of n letters: calls one(note number, its lines, y) for each. If they don't all
    // fit, the last line says how many are left, and clicking it goes on (or back to the top)
    function flow(x, y, n, lines, step, one) {
        function place(room) {
            var i = d.first, used = 0, out = []
            while (i < count) { var l = wrap(notes[i].text, n, Math.min(3, room)); if (used + l.length > room) break; out.push([i, l, y + used * step]); used += l.length; i++ }
            return { out: out, next: i }
        }
        var p = place(lines), paged = d.first > 0 || p.next < count
        if (paged) p = place(lines - 1)
        p.out.forEach(function (o) { one(o[0], o[1], o[2]); hit(x - 14, o[2] - 2, n * 6 + 20, o[1].length * step, { note: o[0] }) })
        if (paged) {
            var left = count - p.next, at = y + (lines - 1) * step
            text(left ? "+" + left + " MORE" : "TO THE TOP", x, at, 3); hit(x - 14, at - 2, n * 6 + 20, step, { to: left ? p.next : 0, more: left > 0 })
        }
    }

    if (layout === "list") {                    // boxes to tick, and a line that fills up
        text("NOTES", 6, 6, 3); right(done + "/" + count, 122, 6, 2); pencil(122 - wide(done + "/" + count) - 14, 6)
        box(6, 16, 116, 1, 5); box(6, 16, Math.round(116 * done / count), 1, 2)
        flow(20, 22, 17, 5, 11, function (i, l, y) {
            var on = notes[i].done, s = on ? 9 : 1
            box(6, y - 1, 9, 1, s); box(6, y + 7, 9, 1, s); box(6, y - 1, 1, 9, s); box(14, y - 1, 1, 9, s); if (on) tick(8, y)
            l.forEach(function (t, j) { text(t, 20, y + j * 11, s); if (on) box(19, y + j * 11 + 3, wide(t) + 2, 1, 3) })
        })
    } else if (layout === "receipt") {          // a till receipt, paid once everything is done
        var x, i
        for (x = 0; x < 112; x++) { var z = x % 6 < 3 ? x % 6 : 6 - x % 6; put(8 + x, 4 + z, 3); put(8 + x, 93 - z, 3) }
        box(8, 4, 1, 90, 3); box(119, 4, 1, 90, 3)
        text(d.date, 14, 12, 3); pencil(106, 12)
        for (x = 14; x < 114; x += 3) { put(x, 22, 3); put(x, 77, 3) }
        flow(14, 26, 15, 5, 10, function (i, l, y) { l.forEach(function (t, j) { text(t, 14, y + j * 10, notes[i].done ? 9 : 1) }); if (notes[i].done) tick(106, y) })
        if (done === count) text("PAID IN FULL", 14, 81, 2); else { text("STILL DUE", 14, 81, 1); right(count - done + "", 113, 81, 1) }
    } else if (layout === "sticky") {           // a card for each note, five to a page, and one to write more
        var from = Math.floor(d.first / 5) * 5
        for (i = 0; i < 6; i++) {
            var cx = 4 + i % 3 * 41, cy = 4 + Math.floor(i / 3) * 39, n = from + i, a, b
            if (i === 5) {
                for (a = 0; a < 38; a += 3) { put(cx + a, cy, 9); put(cx + a, cy + 36, 9); put(cx, cy + a, 9); put(cx + 37, cy + a, 9) }
                var paged = count > 5, up = paged ? 9 : 18, left = count - from - 5
                box(cx + 15, cy + up, 9, 1, 3); box(cx + 19, cy + up - 4, 1, 9, 3); hit(cx, cy, 38, paged ? 18 : 37, { edit: true })
                if (paged) {
                    var t = left > 0 ? left + "" : "TOP", tx = Math.round(cx + 19 - (wide(t) + (left > 0 ? 7 : 0)) / 2)
                    text(t, tx, cy + 23, 1); if (left > 0) dots([[0, 0], [1, 1], [2, 2], [3, 3], [2, 4], [1, 5], [0, 6]], tx + wide(t) + 3, cy + 23, 2)
                    hit(cx, cy + 18, 38, 19, { to: left > 0 ? from + 5 : 0, more: left > 0 })
                }
            } else if (n < count) {
                var on = notes[n].done, s = on ? 9 : 1
                for (b = 0; b < 37; b++) for (a = 0; a < 38; a++) if ((a - b < 30 || b > 7) && (a === 0 || b === 0 || b === 36 || a === 37 || a - b === 29)) put(cx + a, cy + b, s)
                for (b = 0; b < 8; b++) for (a = 0; a <= b; a++) put(cx + 29 + a, cy + b, on ? 9 : 2)
                // the fine letters if the note fits in three lines of five, or the tiny ones
                var words = wrap(notes[n].text, 5, 9), big = words.length <= 3 && notes[n].text.split(/ +/).every(function (w) { return w.length <= 5 })
                if (!big) words = wrap(notes[n].text, 8, 4)
                words.forEach(function (t, j) { if (big) text(t, cx + 4, cy + 10 + j * 9 - (words.length > 2 ? 1 : 0), s); else DotFont.write(put, tiny, t, cx + 4, cy + 10 + j * 6, s) })
                if (on) for (a = 0; a < 30; a++) { put(cx + 4 + a, Math.round(cy + 31 - a * 0.7), 2); put(cx + 4 + a, Math.round(cy + 32 - a * 0.7), 2) }
                hit(cx, cy, 38, 37, { note: n })
            }
        }
    } else {                                    // a flower for each note, in bloom once it's done; the next note on top
        var next = 0; while (next < count && notes[next].done) next++
        var all = next === count, name = d.over >= 0 && d.over < count ? d.over : all ? -1 : next
        text(name < 0 ? "ALL DONE" : notes[name].done ? "DONE" : name === next ? "NEXT" : "LATER", 6, 6, 3)
        right(done + "/" + count, 122, 6, 3); pencil(122 - wide(done + "/" + count) - 14, 6)
        wrap(name < 0 ? "IN FULL BLOOM" : notes[name].text, 19, 2).forEach(function (t, j) { text(t, 6, 17 + j * 10, 1) })
        var shown = Math.min(12, count), start = Math.max(0, Math.min(count - shown, next - 6)), gap = 120 / Math.max(shown, 5), size = gap >= 20 ? 1 : gap >= 14 ? 0.75 : 0.55
        var x0 = 4 + (120 - gap * shown) / 2
        for (i = 0; i < shown; i++) {
            var k = start + i, mx = Math.round(x0 + gap * (i + 0.5)), high = [23, 30, 20, 27, 22, 32, 25][k % 7], top = notes[k].done ? 76 - high : 66
            box(mx, top, 1, 76 - top, 8)
            if (notes[k].done) {
                dots([[1, 0], [2, -1], [3, -2], [1, -1], [2, -2], [-1, -4], [-2, -5], [-3, -6], [-1, -5], [-2, -6]], mx, 71, 8)
                for (b = -7; b <= 7; b++) for (a = -7; a <= 7; a++) { var r = Math.sqrt(a * a + b * b); if (r <= (5 + 2.2 * Math.cos(Math.atan2(b, a) * (k % 2 ? 5 : 6) + k)) * size) put(mx + a, top + b, r < 2.3 * size ? 1 : 2) }
            } else dots([[1, 1], [2, 0], [3, -1], [-1, 1], [-2, 0], [-3, -1], [2, 1], [3, 0], [-2, 1], [-3, 0]], mx, top, 8)
            if (k === name) box(mx - 2, 80, 5, 1, 2)
            hit(Math.round(x0 + gap * i), 37, Math.ceil(gap), 47, { note: k })
        }
        box(4, 76, 120, 1, 3)
    }
    return hits
}
